// Minimal 8N1 UART transmitter for debug (50 MHz clock, 115200 baud).
`timescale 1ns/1ps
module uart_tx #(
    parameter integer CLK_FREQ = 50000000,
    parameter integer BAUD     = 115200
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [7:0]  data,
    output reg         tx,
    output reg         busy
);
    localparam integer DIV = (CLK_FREQ + BAUD/2) / BAUD;
    reg [7:0]  sh;
    reg [3:0]  bits_left;
    reg [15:0] cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx <= 1'b1;
            busy <= 1'b0;
            sh <= 8'd0;
            bits_left <= 4'd0;
            cnt <= 16'd0;
        end else begin
            if (!busy) begin
                tx <= 1'b1;
                cnt <= 16'd0;
                if (start) begin
                    sh <= data;
                    busy <= 1'b1;
                    bits_left <= 4'd10; // start + 8 data + stop
                end
            end else begin
                if (cnt == DIV-1) begin
                    cnt <= 16'd0;
                    case (bits_left)
                        4'd10: begin tx <= 1'b0; bits_left <= 4'd9; end
                        4'd9, 4'd8, 4'd7, 4'd6, 4'd5, 4'd4, 4'd3, 4'd2: begin
                            tx <= sh[0];
                            sh <= {1'b0, sh[7:1]};
                            bits_left <= bits_left - 4'd1;
                        end
                        4'd1: begin tx <= 1'b1; bits_left <= 4'd0; end
                        default: begin tx <= 1'b1; busy <= 1'b0; end
                    endcase
                end else begin
                    cnt <= cnt + 16'd1;
                end
            end
        end
    end
endmodule
