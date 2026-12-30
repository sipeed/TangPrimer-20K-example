// Wishbone (50 MHz CPU domain) -> Gowin DDR3 6.1 native app bridge.
// One outstanding request; 32-bit CPU accesses mapped onto 128-bit BL8 beats
// (16 bytes per beat). Byte writes use wr_data_mask (active-high mask).
`timescale 1ns/1ps
module ddr3_wb_bridge (
    input  wire        cpu_clk,
    input  wire        cpu_rst_n,
    input  wire        wb_cyc,
    input  wire        wb_stb,
    input  wire        wb_we,
    input  wire [29:0] wb_adr,       // word address (byte address >> 2)
    input  wire [31:0] wb_dat_w,
    input  wire [3:0]  wb_sel,
    output reg         wb_ack,
    output reg  [31:0] wb_dat_r,

    input  wire        ddr_clk,
    input  wire        ddr_rst_n,
    input  wire        ddr_init_calib_complete,
    output reg  [26:0] ddr_addr,
    output reg  [2:0]  ddr_cmd,
    output reg         ddr_cmd_en,
    output reg  [127:0] ddr_wr_data,
    output reg         ddr_wr_data_en,
    output reg         ddr_wr_data_end,
    output reg  [15:0] ddr_wr_data_mask,
    input  wire        ddr_cmd_ready,
    input  wire        ddr_wr_data_rdy,
    input  wire [127:0] ddr_rd_data,
    input  wire        ddr_rd_data_valid,
    input  wire        ddr_rd_data_end
);

    // DDR window is 256 MiB (2^26 32-bit words) mapped at byte 0x40000000
    // (cached) and alias 0xC0000000 (uncached, bit31=1 in VexRiscv).
    // The low 26 word-address bits are identical for both aliases.
    wire [29:0] word_off = {4'b0000, wb_adr[25:0]};
    wire [1:0]  cur_lane = word_off[1:0];

    reg        busy;
    reg        req_toggle;
    reg [26:0] req_addr;
    reg        req_we;
    reg [127:0] req_wdata;
    reg [15:0] req_mask;
    reg [1:0]  req_lane;
    reg        rsp_seen;

    // DDR-domain response registers (stable while busy)
    reg        rsp_toggle;
    reg [127:0] rsp_rdata;

    // synchronize response toggle into cpu_clk
    (* async_reg = "true" *) reg [1:0] rsp_sync;
    always @(posedge cpu_clk or negedge cpu_rst_n) begin
        if (!cpu_rst_n) rsp_sync <= 2'b00;
        else            rsp_sync <= {rsp_sync[0], rsp_toggle};
    end

    always @(posedge cpu_clk or negedge cpu_rst_n) begin
        if (!cpu_rst_n) begin
            wb_ack     <= 1'b0;
            wb_dat_r   <= 32'd0;
            busy       <= 1'b0;
            req_toggle <= 1'b0;
            req_addr   <= 27'd0;
            req_we     <= 1'b0;
            req_wdata  <= 128'd0;
            req_mask   <= 16'hFFFF;
            req_lane   <= 2'd0;
            rsp_seen   <= 1'b0;
        end else begin
            wb_ack <= 1'b0;
            if (!busy && !wb_ack && wb_cyc && wb_stb) begin
                req_addr   <= {word_off[25:2], 3'b000};
                req_we     <= wb_we;
                req_lane   <= cur_lane;
                case (cur_lane)
                    2'd0: req_wdata <= {96'd0, wb_dat_w};
                    2'd1: req_wdata <= {64'd0, wb_dat_w, 32'd0};
                    2'd2: req_wdata <= {32'd0, wb_dat_w, 64'd0};
                    default: req_wdata <= {wb_dat_w, 96'd0};
                endcase
                req_mask <= ~({12'd0, wb_sel} << (cur_lane * 4));
                req_toggle <= ~req_toggle;
                busy <= 1'b1;
            end
            if (busy && (rsp_sync[1] != rsp_seen)) begin
                rsp_seen <= rsp_sync[1];
                busy     <= 1'b0;
                wb_ack   <= 1'b1;
                case (req_lane)
                    2'd0: wb_dat_r <= rsp_rdata[31:0];
                    2'd1: wb_dat_r <= rsp_rdata[63:32];
                    2'd2: wb_dat_r <= rsp_rdata[95:64];
                    default: wb_dat_r <= rsp_rdata[127:96];
                endcase
            end
        end
    end

    // ------------------------------------------------------------------
    // DDR user clock domain
    // ------------------------------------------------------------------
    localparam [2:0] D_IDLE     = 3'd0,
                     D_WR_WAIT  = 3'd1,
                     D_WR_SEND  = 3'd2,
                     D_RD_WAIT  = 3'd3,
                     D_RD_SEND  = 3'd4,
                     D_RD_WAITD = 3'd5;

    reg [2:0]  d_state;
    reg        ddr_seen;
    (* async_reg = "true" *) reg [1:0] req_sync;

    always @(posedge ddr_clk or negedge ddr_rst_n) begin
        if (!ddr_rst_n) begin
            req_sync  <= 2'b00;
            d_state   <= D_IDLE;
            ddr_seen  <= 1'b0;
            rsp_toggle<= 1'b0;
            rsp_rdata <= 128'd0;
            ddr_addr  <= 27'd0;
            ddr_cmd   <= 3'b000;
            ddr_cmd_en<= 1'b0;
            ddr_wr_data <= 128'd0;
            ddr_wr_data_en <= 1'b0;
            ddr_wr_data_end<= 1'b0;
            ddr_wr_data_mask <= 16'hFFFF;
        end else begin
            req_sync <= {req_sync[0], req_toggle};
            case (d_state)
                D_IDLE: begin
                    ddr_cmd_en    <= 1'b0;
                    ddr_wr_data_en<= 1'b0;
                    ddr_wr_data_end<=1'b0;
                    if (ddr_init_calib_complete && (req_sync[1] != ddr_seen)) begin
                        ddr_seen <= req_sync[1];
                        ddr_addr <= req_addr;
                        if (req_we) begin
                            ddr_cmd          <= 3'b000; // write
                            ddr_wr_data      <= req_wdata;
                            ddr_wr_data_mask <= req_mask;
                            d_state          <= D_WR_WAIT;
                        end else begin
                            ddr_cmd          <= 3'b001; // read
                            d_state          <= D_RD_WAIT;
                        end
                    end
                end
                D_WR_WAIT: begin
                    if (ddr_cmd_ready && ddr_wr_data_rdy) begin
                        ddr_cmd_en     <= 1'b1;
                        ddr_wr_data_en <= 1'b1;
                        ddr_wr_data_end<= 1'b1;
                        d_state        <= D_WR_SEND;
                    end
                end
                D_WR_SEND: begin
                    if (ddr_cmd_ready && ddr_wr_data_rdy) begin
                        ddr_cmd_en     <= 1'b0;
                        ddr_wr_data_en <= 1'b0;
                        ddr_wr_data_end<= 1'b0;
                        rsp_toggle     <= ~rsp_toggle;
                        d_state        <= D_IDLE;
                    end
                end
                D_RD_WAIT: begin
                    if (ddr_cmd_ready) begin
                        ddr_cmd_en <= 1'b1;
                        d_state    <= D_RD_SEND;
                    end
                end
                D_RD_SEND: begin
                    if (ddr_cmd_ready) begin
                        ddr_cmd_en <= 1'b0;
                        d_state    <= D_RD_WAITD;
                    end
                end
                D_RD_WAITD: begin
                    if (ddr_rd_data_valid) begin
                        rsp_rdata <= ddr_rd_data;
                        rsp_toggle<= ~rsp_toggle;
                        d_state   <= D_IDLE;
                    end
                end
                default: d_state <= D_IDLE;
            endcase
        end
    end

endmodule
