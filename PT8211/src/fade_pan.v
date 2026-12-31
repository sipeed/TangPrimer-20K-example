// Alternating left/right channel fade envelope for the PT8211 demo.
// Generated gains are complementary: gain_l = 255 - fade, gain_r = fade.
// At reset left is full-scale (255) and right is silent (0); right then
// fades in while left fades out (and vice versa) continuously.
// FADE_STEP_CYCLES=6000 at clk=1.5 MHz gives 4 ms per gain step,
// ~1.02 s for a full 0..255 fade and ~2.04 s per L->R->L cycle.
module fade_pan #(
    parameter [15:0] FADE_STEP_CYCLES = 16'd6000
)(
    input      clk,
    input      rst_n,
    output [7:0] gain_l,
    output [7:0] gain_r
);
reg [15:0] step_cnt;
reg [7:0]  fade;   // right-channel gain; left = 255 - fade
reg        dir;    // 1: right fading in (left out), 0: left fading in

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        step_cnt <= 16'd0;
        fade     <= 8'd0;
        dir      <= 1'b1;
    end else if (step_cnt == (FADE_STEP_CYCLES - 16'd1)) begin
        step_cnt <= 16'd0;
        if (dir) begin
            if (fade == 8'd255) begin
                fade <= 8'd254;
                dir  <= 1'b0;
            end else begin
                fade <= fade + 8'd1;
            end
        end else begin
            if (fade == 8'd0) begin
                fade <= 8'd1;
                dir  <= 1'b1;
            end else begin
                fade <= fade - 8'd1;
            end
        end
    end else begin
        step_cnt <= step_cnt + 16'd1;
    end
end

assign gain_r = fade;
assign gain_l = 8'd255 - fade;

endmodule
