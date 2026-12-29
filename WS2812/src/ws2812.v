// SPDX-License-Identifier: Apache-2.0
// WS2812 smooth HSV hue demo for Tang Primer 20K.
// Reference: Sipeed TangMega-138K-example/ws2812 (Apache-2.0,
// Copyright (c) 2024 Shenzhen Sipeed Technology Co., Ltd.).
// Adapted for GW2A-LV18PG256C8/I7 at 27 MHz (clk H11, WS2812 T9).
//
// Deterministic WS2812 serializer:
//   - One 24-bit GRB word per LED, MSB first (G7..G0, R7..R0, B7..B0).
//   - Bit period = 32 clocks @ 27 MHz (1.185 us):
//       '0': high 10 clocks (370 ns), low 22 clocks (815 ns)
//       '1': high 22 clocks (815 ns), low 10 clocks (370 ns)
//   - Frame period = CLK_FREQ / FPS (100 ms for 27 MHz, FPS=10); the
//     remaining low time after the 24-bit word(s) is the fixed reset gap
//     (~99.97 ms for one LED, well above the WS2812 >50 us reset time).
//   - The LED color is latched only at frame boundaries; frame_done pulses
//     once per frame after the last bit has completed.

module ws2812 #(
    parameter integer CLK_FREQ = 27_000_000,
    parameter integer FPS      = 10,
    parameter integer USED_LED = 1
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] red,
    input  wire [7:0] green,
    input  wire [7:0] blue,
    output wire       dout,
    output reg        frame_done
);

    // Bit timing in 27 MHz clock cycles. Keep integer constants explicit.
    localparam integer BIT_HIGH = 22; // ~815 ns (T1H / T0L)
    localparam integer BIT_LOW  = 10; // ~370 ns (T0H / T1L)
    localparam integer BIT_CYCLES = BIT_HIGH + BIT_LOW; // 32 cycles
    localparam integer FRAME_CYCLES = CLK_FREQ / FPS;

    reg [31:0] frame_cnt = 32'd0;
    reg [23:0] shift = 24'd0;
    reg [5:0]  bit_cycle = 6'd0;
    reg [4:0]  bit_idx = 5'd0;
    reg [7:0]  led_idx = 8'd0;
    reg        active = 1'b0;

    wire current_bit = shift[23];
    wire high_phase = (bit_cycle < (current_bit ? BIT_HIGH : BIT_LOW));
    assign dout = active && high_phase;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            frame_cnt <= 32'd0;
            shift <= 24'd0;
            bit_cycle <= 6'd0;
            bit_idx <= 5'd0;
            led_idx <= 8'd0;
            active <= 1'b0;
            frame_done <= 1'b0;
        end else begin
            frame_done <= 1'b0;

            if (frame_cnt == (FRAME_CYCLES - 1)) begin
                frame_cnt <= 32'd0;
            end else begin
                frame_cnt <= frame_cnt + 32'd1;
            end

            if (!active) begin
                // Start a new frame at the frame-period boundary.
                if (frame_cnt == 32'd0) begin
                    shift <= {green, red, blue};
                    bit_cycle <= 6'd0;
                    bit_idx <= 5'd0;
                    led_idx <= 8'd0;
                    active <= 1'b1;
                end
            end else begin
                if (bit_cycle == (BIT_CYCLES - 1)) begin
                    bit_cycle <= 6'd0;
                    if (bit_idx == 5'd23) begin
                        if (led_idx == (USED_LED - 1)) begin
                            active <= 1'b0;
                            frame_done <= 1'b1;
                            led_idx <= 8'd0;
                            bit_idx <= 5'd0;
                        end else begin
                            // Next LED in the chain, same color.
                            led_idx <= led_idx + 8'd1;
                            bit_idx <= 5'd0;
                            shift <= {green, red, blue};
                        end
                    end else begin
                        bit_idx <= bit_idx + 5'd1;
                        shift <= {shift[22:0], 1'b0};
                    end
                end else begin
                    bit_cycle <= bit_cycle + 6'd1;
                end
            end
        end
    end

endmodule
