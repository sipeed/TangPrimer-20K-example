// RMII 100M MAC + RTL8201F SMI init + register/FIFO interface (rv32_tcp).
// Based on the RMII/MDIO approach of LAKKA/JA_P_S verilog_UDP (Apache-2.0),
// rewritten as a clean MAC with packet FIFOs for the RV32+lwIP project.
`timescale 1ns/1ps
module rmii_mac #(
    parameter [47:0] MAC_ADDR = 48'h0600AABB0CDD
)(
    input  wire        clk50,
    input  wire        rst_n,

    // RMII to RTL8201F
    input  wire [1:0]  rxd,
    input  wire        rx_crs,
    output reg  [1:0]  txd,
    output reg         txen,
    output reg         mdc,
    inout  wire        mdio,
    input  wire        phyrst_in,

    // Wishbone slave (word address; base selected in top)
    input  wire        wb_cyc,
    input  wire        wb_stb,
    input  wire        wb_we,
    input  wire [29:0] wb_adr,
    input  wire [31:0] wb_dat_w,
    input  wire [3:0]  wb_sel,
    output wire        wb_ack,
    output wire [31:0] wb_dat_r
);

    localparam [7:0] REG_STATUS   = 8'h00;
    localparam [7:0] REG_RX_LEN   = 8'h01;
    localparam [7:0] REG_RX_DATA  = 8'h02;
    localparam [7:0] REG_RX_POP   = 8'h03;
    localparam [7:0] REG_TX_DATA  = 8'h04;
    localparam [7:0] REG_TX_LEN   = 8'h05;
    localparam [7:0] REG_TX_KICK  = 8'h06;
    localparam [7:0] REG_MAC_LO   = 8'h08;
    localparam [7:0] REG_MAC_HI   = 8'h09;
    localparam [7:0] REG_TX_STAT  = 8'h0A;

    // ------------------------------------------------------------------
    // CRC32 (reflected 0xEDB88320), Ethernet FCS check residue 0xDEBB20E3
    // ------------------------------------------------------------------
    function [31:0] crc32_byte;
        input [31:0] crc_in;
        input [7:0]  d;
        integer i;
        reg [31:0] c;
        begin
            c = crc_in;
            for (i = 0; i < 8; i = i + 1) begin
                if (c[0] ^ d[i])
                    c = (c >> 1) ^ 32'hEDB88320;
                else
                    c = c >> 1;
            end
            crc32_byte = c;
        end
    endfunction



    // ------------------------------------------------------------------
    // SMI (clause 22) transaction engine: 32 preamble ones + 32 frame bits.
    // MDIO is launched at MDC falling edge (phase 0) and sampled at MDC
    // rising edge (phase 25) for proper setup/hold.
    // ------------------------------------------------------------------
    reg        smi_start;
    reg        smi_rw;          // 1=read, 0=write
    reg [4:0]  smi_reg;
    reg [15:0] smi_wdata;
    reg [63:0] smi_shift;
    reg [5:0]  smi_phase;
    reg [6:0]  smi_ct;
    reg        smi_busy;
    reg        smi_done;
    reg [15:0] smi_rx;
    reg        smi_od;

    assign mdio = smi_od ? 1'bZ : 1'b0;

    always @(posedge clk50 or negedge rst_n) begin
        if (!rst_n) begin
            smi_shift <= 64'hFFFFFFFFFFFFFFFF;
            smi_phase <= 6'd0;
            smi_ct    <= 7'd0;
            smi_busy  <= 1'b0;
            smi_done  <= 1'b0;
            smi_rx    <= 16'd0;
            smi_od    <= 1'b1;
            mdc       <= 1'b0;
        end else begin
            smi_done <= 1'b0;
            if (!smi_busy) begin
                mdc      <= 1'b0;
                smi_od   <= 1'b1;
                smi_phase<= 6'd0;
                if (smi_start) begin
                    smi_busy <= 1'b1;
                    smi_ct   <= 7'd0;
                    smi_rx   <= 16'd0;
                    smi_shift<= {32'hFFFFFFFF,
                                 2'b01,
                                 smi_rw ? 2'b10 : 2'b01,
                                 5'd1, smi_reg,
                                 smi_rw ? 2'b11 : 2'b10,
                                 smi_rw ? 16'hFFFF : smi_wdata};
                    smi_od   <= 1'b1; // first preamble bit (1)
                    mdc      <= 1'b0;
                end
            end else begin
                if (smi_phase == 6'd25) begin
                    if (smi_rw && smi_ct >= 7'd48)
                        smi_rx <= {smi_rx[14:0], mdio};
                end
                if (smi_phase == 6'd49) begin
                    smi_phase <= 6'd0;
                    mdc       <= 1'b0;
                    if (smi_ct == 7'd63) begin
                        smi_busy <= 1'b0;
                        smi_done <= 1'b1;
                        smi_od   <= 1'b1;
                    end else begin
                        smi_ct    <= smi_ct + 7'd1;
                        smi_shift <= {smi_shift[62:0], 1'b1};
                        smi_od    <= smi_shift[62];
                    end
                end else begin
                    smi_phase <= smi_phase + 6'd1;
                    if (smi_phase == 6'd24)
                        mdc <= 1'b1;
                end
            end
        end
    end

    // ------------------------------------------------------------------
    // PHY init / link monitor FSM
    // ------------------------------------------------------------------
    reg [3:0]  phy_state;
    reg [23:0] link_poll_cnt;
    reg        phy_ready;
    reg        link_up;

    always @(posedge clk50 or negedge rst_n) begin
        if (!rst_n) begin
            phy_state     <= 4'd0;
            smi_start     <= 1'b0;
            smi_rw        <= 1'b0;
            smi_reg       <= 5'd0;
            smi_wdata     <= 16'd0;
            phy_ready     <= 1'b0;
            link_up       <= 1'b0;
            link_poll_cnt <= 24'd0;
        end else begin
            smi_start <= 1'b0;
            if (phyrst_in) begin
                case (phy_state)
                    4'd0: begin
                        // short wait after PHY reset release
                        link_poll_cnt <= link_poll_cnt + 24'd1;
                        if (link_poll_cnt == 24'd2500)
                            phy_state <= 4'd1;
                    end
                    4'd1: begin
                        smi_rw <= 1'b0; smi_reg <= 5'd31; smi_wdata <= 16'h0007;
                        smi_start <= 1'b1; phy_state <= 4'd2;
                    end
                    4'd2: if (smi_done) begin
                        smi_rw <= 1'b0; smi_reg <= 5'd16; smi_wdata <= 16'h0FFE;
                        smi_start <= 1'b1; phy_state <= 4'd3;
                    end
                    4'd3: if (smi_done) begin
                        smi_rw <= 1'b1; smi_reg <= 5'd16;
                        smi_start <= 1'b1; phy_state <= 4'd4;
                    end
                    4'd4: if (smi_done) begin
                        smi_rw <= 1'b0; smi_reg <= 5'd31; smi_wdata <= 16'h0000;
                        smi_start <= 1'b1; phy_state <= 4'd5;
                    end
                    4'd5: if (smi_done) begin
                        smi_rw <= 1'b1; smi_reg <= 5'd1;
                        smi_start <= 1'b1; phy_state <= 4'd6;
                    end
                    4'd6: if (smi_done) begin
                        if (smi_rx[2]) begin
                            link_up       <= 1'b1;
                            phy_ready     <= 1'b1;
                            link_poll_cnt <= 24'd0;
                            phy_state     <= 4'd7;
                        end else begin
                            link_poll_cnt <= link_poll_cnt + 24'd1;
                            if (link_poll_cnt == 24'd3200000) begin
                                link_poll_cnt <= 24'd0;
                                phy_state <= 4'd5;
                            end
                        end
                    end
                    4'd7: begin
                        // periodic link monitor (~16 ms)
                        link_poll_cnt <= link_poll_cnt + 24'd1;
                        if (link_poll_cnt == 24'd800000) begin
                            link_poll_cnt <= 24'd0;
                            smi_rw <= 1'b1; smi_reg <= 5'd1;
                            smi_start <= 1'b1; phy_state <= 4'd8;
                        end
                    end
                    4'd8: if (smi_done) begin
                        link_up <= smi_rx[2];
                        phy_state <= 4'd7;
                    end
                    default: phy_state <= 4'd0;
                endcase
            end
        end
    end

    // ------------------------------------------------------------------
    // Packet FIFOs (2 KiB each)
    // ------------------------------------------------------------------
    (* ram_style = "block" *) reg [31:0] rx_fifo [0:511];
    (* ram_style = "block" *) reg [31:0] tx_fifo [0:511];
    reg        wb_ack_r;

    // ------------------------------------------------------------------
    // RX RMII front-end (same sampling/phase scheme as proven udp.sv)
    // ------------------------------------------------------------------
    reg [1:0]  rx_tick;
    reg [7:0]  rx_data_s;
    reg [7:0]  rx_cnt;
    reg [2:0]  rx_state;
    reg        fifo_in;
    reg [7:0]  fifo_d;

    wire mac_rst_n = rst_n & phy_ready;

    always @(posedge clk50 or negedge mac_rst_n) begin
        if (!mac_rst_n) begin
            rx_tick   <= 2'd0;
            rx_data_s <= 8'd0;
            rx_cnt    <= 8'd0;
            rx_state  <= 3'd0;
        end else begin
            if (rx_crs)
                rx_tick <= rx_tick + 2'd1;
            rx_cnt <= 8'd0;
            case (rx_state)
                3'd0: rx_state <= 3'd1;
                3'd1: if (rx_data_s == 8'h55) rx_state <= 3'd2;
                3'd2: begin
                    rx_tick <= 2'd1;
                    if (rx_data_s == 8'h55) begin
                        rx_cnt <= rx_cnt + 8'd1;
                    end else if (rx_data_s == 8'hD5 && rx_cnt > 8'd26) begin
                        rx_state <= 3'd3;
                        rx_tick  <= 2'd1;
                    end else begin
                        rx_state <= 3'd0;
                    end
                end
                3'd3: if (!rx_crs) rx_state <= 3'd0;
            endcase
            if (!rx_crs) begin
                rx_state  <= 3'd0;
                rx_data_s <= 8'h00;
            end else begin
                rx_data_s <= {rxd, rx_data_s[7:2]};
            end
        end
    end

    always @* begin
        fifo_in = (rx_tick == 2'd0) && (rx_state == 3'd3);
        fifo_d  = rx_data_s;
    end

    // ------------------------------------------------------------------
    // RX frame parser/writer (owns rx_avail/rx_len/rx_rd_word/rx_overflow)
    // ------------------------------------------------------------------
    reg [10:0] rx_byte_cnt;
    reg [31:0] rx_word;
    reg [31:0] rx_crc;
    reg        rx_frame_active;
    reg        rx_finish_pending;
    reg        rx_drop;
    reg [47:0] rx_dst;
    reg        rx_avail;
    reg [10:0] rx_len;
    reg [8:0]  rx_rd_word;
    reg        rx_overflow;

    wire [31:0] rx_crc_next = crc32_byte(rx_crc, fifo_d);

    // Wishbone-derived pulses for RX buffer control
    wire wb_req = wb_cyc && wb_stb && !wb_ack_r;
    wire rx_pop_wr = wb_req && wb_we && (wb_adr[7:0] == REG_RX_POP);
    wire rx_data_rd = wb_req && !wb_we && (wb_adr[7:0] == REG_RX_DATA);

    always @(posedge clk50 or negedge mac_rst_n) begin
        if (!mac_rst_n) begin
            rx_byte_cnt     <= 11'd0;
            rx_word         <= 8'd0;
            rx_crc          <= 32'hFFFFFFFF;
            rx_frame_active <= 1'b0;
            rx_finish_pending <= 1'b0;
            rx_drop         <= 1'b0;
            rx_dst          <= 48'd0;
            rx_avail        <= 1'b0;
            rx_len          <= 11'd0;
            rx_rd_word      <= 9'd0;
            rx_overflow     <= 1'b0;
        end else begin
            // Consume current frame on pop
            if (rx_pop_wr) begin
                rx_avail   <= 1'b0;
                rx_rd_word <= 9'd0;
                rx_overflow<= 1'b0;
            end
            if (rx_data_rd && rx_rd_word != 9'd511)
                rx_rd_word <= rx_rd_word + 9'd1;

            // Frame start
            if (rx_crs && rx_state == 3'd3 && !rx_frame_active) begin
                rx_frame_active <= 1'b1;
                rx_byte_cnt     <= 11'd0;
                rx_crc          <= 32'hFFFFFFFF;
                rx_drop         <= rx_avail;
                rx_dst          <= 48'd0;
            end

            // Byte capture (all bytes incl. FCS; strip 4 at end)
            if (fifo_in && rx_frame_active) begin
                if (rx_byte_cnt < 11'd2047) begin
                    if (!rx_drop) begin
                        case (rx_byte_cnt[1:0])
                            2'd0: rx_word[7:0]   <= fifo_d;
                            2'd1: rx_word[15:8]  <= fifo_d;
                            2'd2: rx_word[23:16] <= fifo_d;
                            2'd3: begin
                                rx_word[31:24] <= fifo_d;
                                rx_fifo[rx_byte_cnt[10:2]] <= {fifo_d, rx_word[23:0]};
                            end
                        endcase
                    end
                    if (rx_byte_cnt < 11'd6)
                        rx_dst[47 - rx_byte_cnt*8 -: 8] <= fifo_d;
                    if (rx_byte_cnt == 11'd5) begin
                        if (!(({rx_dst[47:8], fifo_d} == MAC_ADDR) ||
                              ({rx_dst[47:8], fifo_d} == 48'hFFFFFFFFFFFF)))
                            rx_drop <= 1'b1;
                    end
                end else begin
                    rx_drop <= 1'b1;
                end
                rx_crc      <= rx_crc_next;
                rx_byte_cnt <= rx_byte_cnt + 11'd1;
            end

            // End of frame: defer finalization by one clock so the last
            // byte/CRC update from the same edge is included.
            if (rx_frame_active && !rx_crs) begin
                rx_frame_active  <= 1'b0;
                rx_finish_pending <= 1'b1;
            end
            if (rx_finish_pending) begin
                rx_finish_pending <= 1'b0;
                if (!rx_drop && rx_crc == 32'hDEBB20E3 &&
                    rx_byte_cnt >= 11'd18 && rx_byte_cnt <= 11'd1522) begin
                    if (rx_byte_cnt[1:0] != 2'd0)
                        rx_fifo[rx_byte_cnt[10:2]] <= rx_word;
                    rx_len     <= rx_byte_cnt - 11'd4;
                    rx_avail   <= 1'b1;
                    rx_rd_word <= 9'd0;
                end
                rx_byte_cnt <= 11'd0;
            end
        end
    end

    // RX FIFO synchronous read port
    reg [31:0] rx_fifo_q;
    wire rx_rd_en_now = wb_req && !wb_we && (wb_adr[7:0] == REG_RX_DATA);
    always @(posedge clk50) begin
        if (rx_rd_en_now)
            rx_fifo_q <= rx_fifo[rx_rd_word];
    end

    // ------------------------------------------------------------------
    // TX MAC engine
    // ------------------------------------------------------------------
    localparam [2:0] TX_IDLE = 3'd0,
                     TX_PRE  = 3'd1,
                     TX_SFD  = 3'd2,
                     TX_DATA = 3'd3,
                     TX_FCS  = 3'd4,
                     TX_IFG  = 3'd5;

    reg [2:0]  tx_state;
    reg [1:0]  tx_bit_cnt;
    reg [7:0]  tx_byte;
    reg [3:0]  tx_pre_left;
    reg [10:0] tx_idx;
    reg [10:0] tx_len_latched;
    reg [31:0] tx_crc;
    reg [31:0] tx_fcs;
    reg [1:0]  tx_fcs_idx;
    reg [5:0]  tx_ifg_cnt;
    reg [31:0] tx_word_buf;
    reg        tx_busy;
    reg        tx_done;

    reg [8:0]  tx_wr_word;
    reg [10:0] tx_len_reg;

    // TX FIFO synchronous read port
    reg [8:0]  tx_rd_addr;
    reg        tx_rd_en;
    reg        tx_rd_en_d;
    reg [31:0] tx_fifo_q;
    always @(posedge clk50) begin
        if (tx_rd_en)
            tx_fifo_q <= tx_fifo[tx_rd_addr];
    end

    wire tx_kick_now = wb_req && wb_we && (wb_adr[7:0] == REG_TX_KICK) && !tx_busy;

    wire [10:0] tx_next_idx = tx_idx + 11'd1;
    wire [31:0] tx_fcs_next = ~tx_crc;
    reg  [7:0]  tx_next_byte;
    always @* begin
        case (tx_next_idx[1:0])
            2'd0: tx_next_byte = tx_word_buf[7:0];
            2'd1: tx_next_byte = tx_word_buf[15:8];
            2'd2: tx_next_byte = tx_word_buf[23:16];
            default: tx_next_byte = tx_word_buf[31:24];
        endcase
    end

    always @(posedge clk50 or negedge mac_rst_n) begin
        if (!mac_rst_n) begin
            tx_state       <= TX_IDLE;
            tx_bit_cnt     <= 2'd0;
            tx_byte        <= 8'd0;
            tx_pre_left    <= 4'd0;
            tx_idx         <= 11'd0;
            tx_len_latched <= 11'd0;
            tx_crc         <= 32'hFFFFFFFF;
            tx_fcs         <= 32'd0;
            tx_fcs_idx     <= 2'd0;
            tx_ifg_cnt     <= 6'd0;
            tx_word_buf    <= 32'd0;
            tx_busy        <= 1'b0;
            tx_done        <= 1'b0;
            txd            <= 2'd0;
            txen           <= 1'b0;
            tx_rd_en       <= 1'b0;
            tx_rd_en_d     <= 1'b0;
            tx_rd_addr     <= 9'd0;
        end else begin
            tx_rd_en   <= 1'b0;
            tx_rd_en_d <= tx_rd_en;
            tx_done    <= 1'b0;
            case (tx_state)
                TX_IDLE: begin
                    txen       <= 1'b0;
                    txd        <= 2'd0;
                    tx_bit_cnt <= 2'd0;
                    if (tx_kick_now) begin
                        tx_busy        <= 1'b1;
                        tx_state       <= TX_PRE;
                        tx_pre_left    <= 4'd6;
                        // Emit first preamble dibit (0x55 LSB pair = 01) now so
                        // txen and txd start in the same clock cycle.
                        tx_byte        <= 8'h15;
                        tx_bit_cnt     <= 2'd1;
                        txd            <= 2'b01;
                        tx_idx         <= 11'd0;
                        tx_len_latched <= (tx_len_reg > 11'd1518) ? 11'd1518 : tx_len_reg;
                        tx_crc         <= 32'hFFFFFFFF;
                        tx_fcs         <= 32'd0;
                        tx_fcs_idx     <= 2'd0;
                        tx_rd_en       <= 1'b1;
                        tx_rd_addr     <= 9'd0;
                        txen           <= 1'b1;
                    end
                end
                TX_PRE: begin
                    txd <= tx_byte[1:0];
                    if (tx_bit_cnt == 2'd3) begin
                        tx_bit_cnt <= 2'd0;
                        if (tx_pre_left != 4'd0) begin
                            tx_byte     <= 8'h55;
                            tx_pre_left <= tx_pre_left - 4'd1;
                        end else begin
                            tx_byte  <= 8'hD5;
                            tx_state <= TX_SFD;
                        end
                    end else begin
                        tx_bit_cnt <= tx_bit_cnt + 2'd1;
                        tx_byte    <= {2'b0, tx_byte[7:2]};
                    end
                end
                TX_SFD: begin
                    txd <= tx_byte[1:0];
                    if (tx_bit_cnt == 2'd3) begin
                        tx_bit_cnt <= 2'd0;
                        tx_state   <= TX_DATA;
                        tx_idx     <= 11'd0;
                        if (tx_len_latched != 11'd0) begin
                            tx_byte <= tx_acc_lane(tx_word_buf, 2'd0);
                            tx_crc  <= crc32_byte(32'hFFFFFFFF, tx_acc_lane(tx_word_buf, 2'd0));
                        end else begin
                            tx_byte <= 8'd0;
                            tx_crc  <= crc32_byte(32'hFFFFFFFF, 8'd0);
                        end
                    end else begin
                        tx_bit_cnt <= tx_bit_cnt + 2'd1;
                        tx_byte    <= {2'b0, tx_byte[7:2]};
                    end
                end
                TX_DATA: begin
                    txd <= tx_byte[1:0];
                    if (tx_bit_cnt == 2'd3) begin
                        tx_bit_cnt <= 2'd0;
                        if (tx_next_idx < tx_len_latched) begin
                            tx_idx  <= tx_next_idx;
                            tx_byte <= tx_next_byte;
                            tx_crc  <= crc32_byte(tx_crc, tx_next_byte);
                            if (tx_next_idx[1:0] == 2'd3 &&
                                (tx_next_idx + 11'd1) < tx_len_latched) begin
                                tx_rd_en   <= 1'b1;
                                tx_rd_addr <= tx_next_idx[10:2] + 9'd1;
                            end
                        end else if (tx_next_idx < 11'd60) begin
                            tx_idx  <= tx_next_idx;
                            tx_byte <= 8'd0;
                            tx_crc  <= crc32_byte(tx_crc, 8'd0);
                        end else begin
                            tx_state   <= TX_FCS;
                            tx_fcs     <= tx_fcs_next;
                            tx_fcs_idx <= 2'd0;
                            tx_byte    <= tx_fcs_next[7:0];
                        end
                    end else begin
                        tx_bit_cnt <= tx_bit_cnt + 2'd1;
                        tx_byte    <= {2'b0, tx_byte[7:2]};
                    end
                end
                TX_FCS: begin
                    txd <= tx_byte[1:0];
                    if (tx_bit_cnt == 2'd3) begin
                        tx_bit_cnt <= 2'd0;
                        if (tx_fcs_idx != 2'd3) begin
                            tx_fcs_idx <= tx_fcs_idx + 2'd1;
                            case (tx_fcs_idx + 2'd1)
                                2'd1: tx_byte <= tx_fcs[15:8];
                                2'd2: tx_byte <= tx_fcs[23:16];
                                default: tx_byte <= tx_fcs[31:24];
                            endcase
                        end else begin
                            // Keep txen high for this cycle so the last dibit
                            // of the FCS byte is actually transmitted; TX_IFG
                            // drops txen on the following clock.
                            tx_state   <= TX_IFG;
                            tx_ifg_cnt <= 6'd0;
                        end
                    end else begin
                        tx_bit_cnt <= tx_bit_cnt + 2'd1;
                        tx_byte    <= {2'b0, tx_byte[7:2]};
                    end
                end
                TX_IFG: begin
                    txen <= 1'b0;
                    txd  <= 2'd0;
                    if (tx_ifg_cnt == 6'd47) begin
                        tx_state <= TX_IDLE;
                        tx_done  <= 1'b1;
                        tx_busy  <= 1'b0;
                    end else begin
                        tx_ifg_cnt <= tx_ifg_cnt + 6'd1;
                    end
                end
                default: tx_state <= TX_IDLE;
            endcase
            // buffer prefetch result when ready (2 cycles after read issue)
            if (tx_rd_en_d)
                tx_word_buf <= tx_fifo_q;
        end
    end

    function [7:0] tx_acc_lane;
        input [31:0] w;
        input [1:0]  lane;
        begin
            case (lane)
                2'd0: tx_acc_lane = w[7:0];
                2'd1: tx_acc_lane = w[15:8];
                2'd2: tx_acc_lane = w[23:16];
                default: tx_acc_lane = w[31:24];
            endcase
        end
    endfunction

    // ------------------------------------------------------------------
    // Wishbone register/FIFO interface
    // ------------------------------------------------------------------
    reg [31:0] wb_dat_r_r;
    reg        wb_rxdata_sel;

    assign wb_ack   = wb_ack_r;
    assign wb_dat_r = wb_rxdata_sel ? rx_fifo_q : wb_dat_r_r;

    always @(posedge clk50 or negedge rst_n) begin
        if (!rst_n) begin
            wb_ack_r      <= 1'b0;
            wb_dat_r_r    <= 32'd0;
            wb_rxdata_sel <= 1'b0;
            tx_wr_word    <= 9'd0;
            tx_len_reg    <= 11'd0;
        end else begin
            wb_ack_r <= 1'b0;
            if (wb_req) begin
                wb_ack_r      <= 1'b1;
                wb_rxdata_sel <= 1'b0;
                if (wb_we) begin
                    case (wb_adr[7:0])
                        REG_TX_DATA: begin
                            if (!tx_busy) begin
                                tx_fifo[tx_wr_word] <= wb_dat_w;
                                tx_wr_word <= tx_wr_word + 9'd1;
                            end
                        end
                        REG_TX_LEN: tx_len_reg <= wb_dat_w[10:0];
                        REG_TX_KICK: begin
                            if (!tx_busy)
                                tx_wr_word <= 9'd0;
                        end
                        default: ;
                    endcase
                end else begin
                    case (wb_adr[7:0])
                        REG_STATUS: begin
                            wb_dat_r_r <= {26'd0, link_up, rx_overflow,
                                           tx_busy, rx_avail, phy_ready};
                        end
                        REG_RX_LEN:  wb_dat_r_r <= {21'd0, rx_len};
                        REG_RX_DATA: wb_rxdata_sel <= 1'b1;
                        REG_MAC_LO:  wb_dat_r_r <= MAC_ADDR[31:0];
                        REG_MAC_HI:  wb_dat_r_r <= {16'd0, MAC_ADDR[47:32]};
                        REG_TX_STAT: wb_dat_r_r <= {30'd0, tx_done, tx_busy};
                        default:     wb_dat_r_r <= 32'd0;
                    endcase
                end
            end
        end
    end

endmodule
