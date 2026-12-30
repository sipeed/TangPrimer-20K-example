// RV32 VexRiscv + lwIP + RMII MAC + DDR3 ethernet demo top (Tang Primer 20K).
`timescale 1ns/1ps
module rv32_tcp_top #(
    parameter [47:0] MAC_ADDR = 48'h0600AABB0CDD
)(
    input  wire        clk,              // 27 MHz H11
    input  wire        rst_n,            // S0 T10 active-low
    output wire [5:0]  led,              // active-low Dock LEDs
    output wire        uart_tx,          // debug UART TX M11

    // RMII / RTL8201F
    input  wire        netrmii_clk50m,
    input  wire [1:0]  netrmii_rxd,
    input  wire        netrmii_rx_crs,
    output wire [1:0]  netrmii_txd,
    output wire        netrmii_txen,
    output wire        netrmii_mdc,
    inout  wire        netrmii_mdio,
    output wire        phyrst,

    // DDR3 SDRAM
    output wire [12:0] ddr_addr,
    output wire [2:0]  ddr_bank,
    output wire        ddr_cs,
    output wire        ddr_ras,
    output wire        ddr_cas,
    output wire        ddr_we,
    output wire        ddr_ck,
    output wire        ddr_ck_n,
    output wire        ddr_cke,
    output wire        ddr_odt,
    output wire        ddr_reset_n,
    output wire [1:0]  ddr_dm,
    inout  wire [15:0] ddr_dq,
    inout  wire [1:0]  ddr_dqs,
    inout  wire [1:0]  ddr_dqs_n
);

    // ------------------------------------------------------------------
    // Clocks / resets
    // ------------------------------------------------------------------
    wire clk50m = netrmii_clk50m;
    reg [1:0] rst50_sync;
    always @(posedge clk50m or negedge rst_n) begin
        if (!rst_n) rst50_sync <= 2'b00;
        else        rst50_sync <= {rst50_sync[0], 1'b1};
    end
    wire rst50_n = rst50_sync[1];

    wire memory_clk;
    wire ddr_pll_lock;
    wire ddr_clk;
    wire ddr_rst;
    wire ddr_init_calib_complete;

    mem_pll u_mem_pll (
        .clkin     (clk),
        .reset     (~rst_n),
        .clkout    (memory_clk),
        .clkoutd3  (),
        .lock      (ddr_pll_lock)
    );

    reg [1:0] rst_ddr_sync;
    always @(posedge ddr_clk or negedge rst_n) begin
        if (!rst_n) rst_ddr_sync <= 2'b00;
        else        rst_ddr_sync <= {rst_ddr_sync[0], 1'b1};
    end
    wire rst_ddr_n = rst_ddr_sync[1];

    // PHY reset must be released from the 27 MHz domain: the RTL8201F supplies
    // the 50 MHz RMII clock that clocks the CPU/MAC, so PHY reset cannot depend
    // on clk50. Hold PHY reset low for ~10 ms, then release.
    reg [19:0] phy_rst_cnt;
    reg        phyrst_r;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phy_rst_cnt <= 20'd0;
            phyrst_r    <= 1'b0;
        end else if (!phyrst_r) begin
            if (phy_rst_cnt == 20'd500000) begin
                phyrst_r <= 1'b1;
            end else begin
                phy_rst_cnt <= phy_rst_cnt + 20'd1;
            end
        end
    end
    assign phyrst = phyrst_r;

    // ------------------------------------------------------------------
    // Wishbone interconnect wires
    // ------------------------------------------------------------------
    wire        ib_cyc, ib_stb, ib_we;
    wire [29:0] ib_adr;
    wire [31:0] ib_dat_w, ib_dat_r;
    wire [3:0]  ib_sel;
    wire [2:0]  ib_cti;
    wire [1:0]  ib_bte;
    wire        ib_ack;

    wire        db_cyc, db_stb, db_we;
    wire [29:0] db_adr;
    wire [31:0] db_dat_w, db_dat_r;
    wire [3:0]  db_sel;
    wire [2:0]  db_cti;
    wire [1:0]  db_bte;
    wire        db_ack;

    // VexRiscv RV32IM core (from Litex/sipeed_tang_primer_20k source)
    VexRiscv u_cpu (
        .clk                    (clk50m),
        .reset                  (~rst50_n),
        .externalResetVector    (32'h00000000),
        .timerInterrupt         (1'b0),
        .softwareInterrupt      (1'b0),
        .externalInterruptArray (32'd0),

        .iBusWishbone_CYC       (ib_cyc),
        .iBusWishbone_STB       (ib_stb),
        .iBusWishbone_WE        (ib_we),
        .iBusWishbone_ADR       (ib_adr),
        .iBusWishbone_DAT_MOSI  (ib_dat_w),
        .iBusWishbone_SEL       (ib_sel),
        .iBusWishbone_CTI       (ib_cti),
        .iBusWishbone_BTE       (ib_bte),
        .iBusWishbone_ACK       (ib_ack),
        .iBusWishbone_DAT_MISO  (ib_dat_r),
        .iBusWishbone_ERR       (1'b0),

        .dBusWishbone_CYC       (db_cyc),
        .dBusWishbone_STB       (db_stb),
        .dBusWishbone_WE        (db_we),
        .dBusWishbone_ADR       (db_adr),
        .dBusWishbone_DAT_MOSI  (db_dat_w),
        .dBusWishbone_SEL       (db_sel),
        .dBusWishbone_CTI       (db_cti),
        .dBusWishbone_BTE       (db_bte),
        .dBusWishbone_ACK       (db_ack),
        .dBusWishbone_DAT_MISO  (db_dat_r),
        .dBusWishbone_ERR       (1'b0)
    );

    // ------------------------------------------------------------------
    // Code ROM split into two power-of-two BSRAM arrays:
    //   rom0: words 0x0000..0x1FFF (32 KiB)
    //   rom1: words 0x2000..0x2FFF (16 KiB)
    // ------------------------------------------------------------------
    (* ram_style = "block" *) reg [31:0] rom0 [0:8191];
    (* ram_style = "block" *) reg [31:0] rom1 [0:4095];
    initial $readmemh("rv32_tcp_rom0.init", rom0);
    initial $readmemh("rv32_tcp_rom1.init", rom1);

    reg [31:0] rom0_q, rom1_q;
    reg        rom1_sel_q;
    reg        ib_rom_ack;
    reg        db_rom_ack;
    wire ib_req = ib_cyc && ib_stb && (ib_adr < 30'h00003000);
    wire db_rom_sel = (db_adr < 30'h00003000);
    wire db_rom_req = db_cyc && db_stb && db_rom_sel;
    wire rom_sel_i = ib_req && !ib_rom_ack;
    wire rom_sel_d = db_rom_req && !db_rom_ack && !rom_sel_i;
    wire [13:0] rom_raddr = rom_sel_i ? ib_adr[13:0] :
                            (rom_sel_d ? db_adr[13:0] : 14'd0);
    wire rom1_sel = (rom_sel_i && ib_adr[13]) || (rom_sel_d && db_adr[13]);
    wire [12:0] rom0_raddr = rom_raddr[12:0];
    wire [11:0] rom1_raddr = rom_raddr[11:0];

    always @(posedge clk50m) begin
        rom0_q      <= rom0[rom0_raddr];
        rom1_q      <= rom1[rom1_raddr];
        rom1_sel_q  <= rom1_sel;
        ib_rom_ack  <= rom_sel_i;
        db_rom_ack  <= rom_sel_d;
    end
    wire [31:0] rom_q = rom1_sel_q ? rom1_q : rom0_q;
    assign ib_ack   = ib_rom_ack;
    assign ib_dat_r = rom_q;

    // ------------------------------------------------------------------
    // On-chip RAM (8 KiB, 2048 x 32) at byte 0x10000000
    // ------------------------------------------------------------------
    (* ram_style = "block" *) reg [31:0] ram [0:2047];
    wire db_ram_sel = ((db_adr >= 30'h04000000) && (db_adr < 30'h04000800)) ||
                      ((db_adr >= 30'h24000000) && (db_adr < 30'h24000800));
    wire db_ram_req = db_cyc && db_stb && db_ram_sel;
    reg [31:0] ram_q;
    reg        db_ram_ack;

    always @(posedge clk50m) begin
        db_ram_ack <= 1'b0;
        if (db_ram_req && !db_ram_ack) begin
            db_ram_ack <= 1'b1;
            if (db_we) begin
                if (db_sel[0]) ram[db_adr[10:0]][7:0]   <= db_dat_w[7:0];
                if (db_sel[1]) ram[db_adr[10:0]][15:8]  <= db_dat_w[15:8];
                if (db_sel[2]) ram[db_adr[10:0]][23:16] <= db_dat_w[23:16];
                if (db_sel[3]) ram[db_adr[10:0]][31:24] <= db_dat_w[31:24];
            end else begin
                ram_q <= ram[db_adr[10:0]];
            end
        end
    end

    // ------------------------------------------------------------------
    // DDR3 SDRAM interface + Wishbone bridge at byte 0x40000000
    // ------------------------------------------------------------------
    wire [26:0] ddr_app_addr;
    wire [2:0]  ddr_app_cmd;
    wire        ddr_app_cmd_en;
    wire [127:0] ddr_wr_data;
    wire        ddr_wr_data_en;
    wire        ddr_wr_data_end;
    wire [15:0] ddr_wr_data_mask;
    wire        ddr_cmd_ready;
    wire        ddr_wr_data_rdy;
    wire [127:0] ddr_rd_data;
    wire        ddr_rd_data_valid;
    wire        ddr_rd_data_end;
    wire        ddr_sr_ack, ddr_ref_ack;

    DDR3MI u_ddr3 (
        .clk                (clk),
        .memory_clk         (memory_clk),
        .pll_lock           (ddr_pll_lock),
        .rst_n              (rst_n),
        .clk_out            (ddr_clk),
        .ddr_rst            (ddr_rst),
        .init_calib_complete(ddr_init_calib_complete),
        .cmd_ready          (ddr_cmd_ready),
        .cmd                (ddr_app_cmd),
        .cmd_en             (ddr_app_cmd_en),
        .addr               (ddr_app_addr),
        .wr_data_rdy        (ddr_wr_data_rdy),
        .wr_data            (ddr_wr_data),
        .wr_data_en         (ddr_wr_data_en),
        .wr_data_end        (ddr_wr_data_end),
        .wr_data_mask       (ddr_wr_data_mask),
        .rd_data            (ddr_rd_data),
        .rd_data_valid      (ddr_rd_data_valid),
        .rd_data_end        (ddr_rd_data_end),
        .sr_req             (1'b0),
        .ref_req            (1'b0),
        .sr_ack             (ddr_sr_ack),
        .ref_ack            (ddr_ref_ack),
        .burst              (1'b1),
        .O_ddr_addr         (ddr_addr),
        .O_ddr_ba           (ddr_bank),
        .O_ddr_cs_n         (ddr_cs),
        .O_ddr_ras_n        (ddr_ras),
        .O_ddr_cas_n        (ddr_cas),
        .O_ddr_we_n         (ddr_we),
        .O_ddr_clk          (ddr_ck),
        .O_ddr_clk_n        (ddr_ck_n),
        .O_ddr_cke          (ddr_cke),
        .O_ddr_odt          (ddr_odt),
        .O_ddr_reset_n      (ddr_reset_n),
        .O_ddr_dqm          (ddr_dm),
        .IO_ddr_dq          (ddr_dq),
        .IO_ddr_dqs         (ddr_dqs),
        .IO_ddr_dqs_n       (ddr_dqs_n)
    );

    wire db_ddr_sel = ((db_adr >= 30'h10000000) && (db_adr < 30'h14000000)) ||
                      ((db_adr >= 30'h30000000) && (db_adr < 30'h34000000));
    wire db_ddr_req = db_cyc && db_stb && db_ddr_sel;
    wire db_ddr_ack;
    wire [31:0] db_ddr_dat;

    ddr3_wb_bridge u_ddr_bridge (
        .cpu_clk        (clk50m),
        .cpu_rst_n      (rst50_n),
        .wb_cyc         (db_ddr_req),
        .wb_stb         (1'b1),
        .wb_we          (db_we),
        .wb_adr         (db_adr),
        .wb_dat_w       (db_dat_w),
        .wb_sel         (db_sel),
        .wb_ack         (db_ddr_ack),
        .wb_dat_r       (db_ddr_dat),
        .ddr_clk        (ddr_clk),
        .ddr_rst_n      (rst_ddr_n),
        .ddr_init_calib_complete(ddr_init_calib_complete),
        .ddr_addr       (ddr_app_addr),
        .ddr_cmd        (ddr_app_cmd),
        .ddr_cmd_en     (ddr_app_cmd_en),
        .ddr_wr_data    (ddr_wr_data),
        .ddr_wr_data_en (ddr_wr_data_en),
        .ddr_wr_data_end(ddr_wr_data_end),
        .ddr_wr_data_mask(ddr_wr_data_mask),
        .ddr_cmd_ready  (ddr_cmd_ready),
        .ddr_wr_data_rdy(ddr_wr_data_rdy),
        .ddr_rd_data    (ddr_rd_data),
        .ddr_rd_data_valid(ddr_rd_data_valid),
        .ddr_rd_data_end(ddr_rd_data_end)
    );

    // ------------------------------------------------------------------
    // MMIO decode: byte 0x80000000..0x80003FFF (word 0x20000000..)
    //   +0x0000..0x00FF : RMII MAC
    //   +0x0400         : UART TX (word 0x100)
    //   +0x0800         : GPIO/status (word 0x200)
    // ------------------------------------------------------------------
    wire mmio_sel = (db_adr[29:12] == 18'h20000);
    wire mac_sel = mmio_sel && (db_adr[11:8] == 4'h0);
    wire db_mac_req = db_cyc && db_stb && mac_sel;
    wire db_mac_ack;
    wire [31:0] db_mac_dat;

    rmii_mac #(.MAC_ADDR(MAC_ADDR)) u_mac (
        .clk50  (clk50m),
        .rst_n  (rst50_n),
        .rxd    (netrmii_rxd),
        .rx_crs (netrmii_rx_crs),
        .txd    (netrmii_txd),
        .txen   (netrmii_txen),
        .mdc    (netrmii_mdc),
        .mdio   (netrmii_mdio),
        .phyrst_in(phyrst),
        .wb_cyc (db_mac_req),
        .wb_stb (1'b1),
        .wb_we  (db_we),
        .wb_adr (db_adr),
        .wb_dat_w(db_dat_w),
        .wb_sel (db_sel),
        .wb_ack (db_mac_ack),
        .wb_dat_r(db_mac_dat)
    );

    reg [5:0]  led_r;
    reg [31:0] gpio_rdata;
    reg        gpio_ack;
    reg        uart_start;
    reg [7:0]  uart_data;
    reg [15:0] ms_div;
    reg [31:0] ms_cnt;

    always @(posedge clk50m or negedge rst50_n) begin
        if (!rst50_n) begin
            ms_div <= 16'd0;
            ms_cnt <= 32'd0;
        end else if (ms_div == 16'd49999) begin
            ms_div <= 16'd0;
            ms_cnt <= ms_cnt + 32'd1;
        end else begin
            ms_div <= ms_div + 16'd1;
        end
    end

    wire mmio_uart = mmio_sel && (db_adr[11:0] == 12'h100);
    wire mmio_gpio = mmio_sel && (db_adr[11:0] == 12'h200);
    wire mmio_ms   = mmio_sel && (db_adr[11:0] == 12'h201);

    always @(posedge clk50m or negedge rst50_n) begin
        if (!rst50_n) begin
            led_r      <= 6'b111111;
            gpio_rdata <= 32'd0;
            gpio_ack   <= 1'b0;
            uart_start <= 1'b0;
            uart_data  <= 8'd0;
        end else begin
            gpio_ack   <= 1'b0;
            uart_start <= 1'b0;
            if (db_cyc && db_stb && !gpio_ack) begin
                if (mmio_uart && db_we) begin
                    gpio_ack   <= 1'b1;
                    uart_start <= 1'b1;
                    uart_data  <= db_dat_w[7:0];
                end else if (mmio_gpio) begin
                    gpio_ack <= 1'b1;
                    if (db_we) begin
                        led_r <= db_dat_w[5:0];
                    end else begin
                        gpio_rdata <= {24'd0, ddr_pll_lock,
                                       ddr_init_calib_complete, led_r};
                    end
                end else if (mmio_ms && !db_we) begin
                    gpio_ack   <= 1'b1;
                    gpio_rdata <= ms_cnt;
                end
            end
        end
    end

    uart_tx u_uart (
        .clk   (clk50m),
        .rst_n (rst50_n),
        .start (uart_start),
        .data  (uart_data),
        .tx    (uart_tx),
        .busy  ()
    );

    assign led = led_r;

    // ------------------------------------------------------------------
    // D-bus response mux
    // ------------------------------------------------------------------
    assign db_ack = db_rom_ack | db_ram_ack | db_ddr_ack |
                    db_mac_ack | gpio_ack;
    assign db_dat_r = db_rom_ack ? rom_q :
                      db_ram_ack ? ram_q :
                      db_ddr_ack ? db_ddr_dat :
                      db_mac_ack ? db_mac_dat :
                      gpio_ack   ? gpio_rdata : 32'd0;

endmodule
