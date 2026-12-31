// PT8211 driver for Tang Primer 20K audio demo.
// PT8211 input format (datasheet V1.7): LSBJ/Japanese, two's complement,
// MSB first, DIN latched on BCK rising edge, WS high = left channel,
// WS low = right channel. Each channel word is 16 bits (16 BCK per word).
module pt8211_drive(
    input        clk_1p536m,//bit clock (1.5 MHz; 16 BCK per channel word)
    input        rst_n     ,//active-low asynchronous reset
    // user data interface
    input [15:0] idata     ,
    input [7:0]  gain_l    ,//left-channel fade gain (0..255)
    input [7:0]  gain_r    ,//right-channel fade gain (0..255)
    output       req       ,//sample request (one pulse per 16-bit word)
    // PT8211 interface
    output       HP_BCK   ,//same as clk_1p536m
    output       HP_WS    ,//PT8211 word select: high=left, low=right
    output       HP_DIN    //DAC serial data (two's complement, MSB first)
);
reg [4:0] b_cnt;
reg       req_r,req_r1;//req_r1 delays req_r by one clock
reg [15:0] idata_r;//shift register holding the current channel word
reg HP_WS_r,HP_DIN_r;
reg load_ch;//0: next loaded word is left (WS high), 1: right (WS low)

// Scale signed 16-bit sample by 8-bit unsigned gain (0..255), >> 8.
wire [7:0] gain_sel = load_ch ? gain_r : gain_l;
wire signed [15:0] idata_s = $signed(idata);
wire signed [8:0]  gain_s  = $signed({1'b0, gain_sel});
wire signed [24:0] prod_s  = idata_s * gain_s;
wire signed [15:0] idata_scaled = prod_s[23:8]; // signed product >> 8

assign HP_BCK = clk_1p536m;
assign HP_WS  = HP_WS_r   ;
assign HP_DIN = HP_DIN_r  ;
assign req    = req_r     ;
//b_cnt
always@(posedge clk_1p536m or negedge rst_n)
begin
if(!rst_n)
    b_cnt    <= 5'd0;
else
    b_cnt <= b_cnt+5'd1;
end
//req_r
always@(posedge clk_1p536m or negedge rst_n)
begin
if(!rst_n)
    req_r <= 1'b0;
else
    req_r <= (b_cnt == 5'd0) || (b_cnt == 5'd16);//one request per 16 BCK
end
//idata_r / load_ch
always@(posedge clk_1p536m or negedge rst_n)
begin
if(!rst_n)
    begin
    req_r1  <= 1'b0;
    idata_r <= 16'd0;
    load_ch <= 1'b0;
    end
else
    begin
    req_r1  <= req_r;
    if(req_r1) begin
        idata_r <= idata_scaled;
        load_ch <= ~load_ch;
    end else begin
        idata_r <= idata_r<<1;
    end
    end
end
//HP_DIN_r
always@(posedge clk_1p536m or negedge rst_n)
begin
if(!rst_n)
    HP_DIN_r <= 1'b0;
else
    HP_DIN_r <= idata_r[15];
end
//HP_WS_r (PT8211 polarity: high = left channel, low = right channel)
always@(posedge clk_1p536m or negedge rst_n)
begin
if(!rst_n)
    HP_WS_r <= 1'b0;
else
    HP_WS_r <= (b_cnt == 5'd3)?1'b1: ((b_cnt == 5'd19)?1'b0:HP_WS_r);//aligned to word start
end
endmodule
