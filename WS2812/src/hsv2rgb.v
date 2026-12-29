// SPDX-License-Identifier: Apache-2.0
// WS2812 smooth HSV hue demo for Tang Primer 20K.
// Reference: Sipeed TangMega-138K-example/ws2812 (Apache-2.0,
// Copyright (c) 2024 Shenzhen Sipeed Technology Co., Ltd.).
// Adapted for GW2A-LV18PG256C8/I7 at 27 MHz (clk H11, WS2812 T9).
//
// Fixed-point HSV -> RGB conversion.
// Hue is 0..359 degrees (one degree per step). Saturation and Value are
// 8-bit (0..255). The wheel uses integer arithmetic only:
//   delta  = floor(Value * Saturation / 256)   // V - V_min
//   V_min  = Value - delta
//   ramp   = round(delta * f / 60), f = 0..59 within each 60-degree sector
// Outputs are registered (one clock latency).

module hsv2rgb (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [8:0] hue,         // 0..359
    input  wire [7:0] saturation,  // 0..255
    input  wire [7:0] value,       // 0..255
    output reg  [7:0] r,
    output reg  [7:0] g,
    output reg  [7:0] b
);

    reg [2:0] sector;
    reg [8:0] f9;

    always @(*) begin
        if (hue < 9'd60) begin
            sector = 3'd0;
            f9 = hue;
        end else if (hue < 9'd120) begin
            sector = 3'd1;
            f9 = hue - 9'd60;
        end else if (hue < 9'd180) begin
            sector = 3'd2;
            f9 = hue - 9'd120;
        end else if (hue < 9'd240) begin
            sector = 3'd3;
            f9 = hue - 9'd180;
        end else if (hue < 9'd300) begin
            sector = 3'd4;
            f9 = hue - 9'd240;
        end else begin
            sector = 3'd5;
            f9 = (hue >= 9'd360) ? 9'd59 : (hue - 9'd300);
        end
    end

    wire [5:0] f = f9[5:0];

    wire [15:0] sat_x_val = saturation * value;
    wire [7:0]  delta = sat_x_val[15:8];
    wire [7:0]  v_min = value - delta;

    // ramp = round(delta * f / 60), constant division by 60.
    wire [15:0] ramp_num = (delta * f) + 16'd30;
    wire [15:0] ramp_full = ramp_num / 16'd60;
    wire [7:0]  ramp = ramp_full[7:0];

    // Keep arithmetic width explicit to avoid truncation warnings.
    wire [8:0] v_plus_w = {1'b0, v_min} + {1'b0, ramp};
    wire [8:0] v_minus_w = {1'b0, value} - {1'b0, ramp};
    wire [7:0] v_plus = (v_plus_w > 9'd255) ? 8'd255 : v_plus_w[7:0];
    wire [7:0] v_minus = v_minus_w[8] ? 8'd0 : v_minus_w[7:0];

    reg [7:0] r_next;
    reg [7:0] g_next;
    reg [7:0] b_next;

    always @(*) begin
        case (sector)
            3'd0: begin
                r_next = value;
                g_next = v_plus;
                b_next = v_min;
            end
            3'd1: begin
                r_next = v_minus;
                g_next = value;
                b_next = v_min;
            end
            3'd2: begin
                r_next = v_min;
                g_next = value;
                b_next = v_plus;
            end
            3'd3: begin
                r_next = v_min;
                g_next = v_minus;
                b_next = value;
            end
            3'd4: begin
                r_next = v_plus;
                g_next = v_min;
                b_next = value;
            end
            default: begin
                r_next = value;
                g_next = v_min;
                b_next = v_minus;
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r <= 8'd0;
            g <= 8'd0;
            b <= 8'd0;
        end else begin
            r <= r_next;
            g <= g_next;
            b <= b_next;
        end
    end

endmodule
