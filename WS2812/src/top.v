// SPDX-License-Identifier: Apache-2.0
// WS2812 smooth HSV hue demo for Tang Primer 20K.
// Reference: Sipeed TangMega-138K-example/ws2812 (Apache-2.0,
// Copyright (c) 2024 Shenzhen Sipeed Technology Co., Ltd.).
// Adapted for GW2A-LV18PG256C8/I7: 27 MHz clk (H11), WS2812 pin T9.
//
// Smooth HSV hue rotation on the onboard WS2812 LED:
//   - Hue 0..359 advances one degree per completed frame.
//   - Saturation = 200/255, Value = 30/255 (matches the Sipeed reference).
//   - WS2812 frame period is 100 ms (FPS=10), giving a ~36 s full hue cycle.
//   - No external reset pin: an internal 8-bit power-on counter holds the
//     logic in reset for the first 128 clocks after configuration.

module top (
    input  wire clk,      // 27 MHz board clock, pin H11
    output wire WS2812    // WS2812 data out, pin T9
);

    // Internal power-on reset: rst_n is low for the first 128 clk cycles.
    reg [7:0] por_cnt = 8'd0;
    wire rst_n = por_cnt[7];

    always @(posedge clk) begin
        if (!por_cnt[7]) begin
            por_cnt <= por_cnt + 8'd1;
        end
    end

    parameter [7:0] SATURATION = 8'd200;
    parameter [7:0] VALUE      = 8'd30;
    parameter integer FPS      = 10;

    reg [8:0] hue = 9'd0;
    wire frame_done;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hue <= 9'd0;
        end else if (frame_done) begin
            if (hue >= 9'd359) begin
                hue <= 9'd0;
            end else begin
                hue <= hue + 9'd1;
            end
        end
    end

    wire [7:0] led_r;
    wire [7:0] led_g;
    wire [7:0] led_b;

    hsv2rgb hsv2rgb_inst (
        .clk(clk),
        .rst_n(rst_n),
        .hue(hue),
        .saturation(SATURATION),
        .value(VALUE),
        .r(led_r),
        .g(led_g),
        .b(led_b)
    );

    ws2812 #(
        .CLK_FREQ(27_000_000),
        .FPS(FPS),
        .USED_LED(1)
    ) ws2812_inst (
        .clk(clk),
        .rst_n(rst_n),
        .red(led_r),
        .green(led_g),
        .blue(led_b),
        .dout(WS2812),
        .frame_done(frame_done)
    );

endmodule
