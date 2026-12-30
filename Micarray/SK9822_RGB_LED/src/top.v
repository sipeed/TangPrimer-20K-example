// SK9822 RGB LED chain demo for Sipeed Tang Primer 20K (GW2A-LV18PG256C8/I7)
// 27 MHz clock on H11; serial clock/data on P9/T9.
//
// Frame format per SK9822 LED: {3'b111, LED_LIGHT[4:0], RGB[23:0]}.
// Transmission sequence: one 32-bit start frame (0x00000000), one data frame
// per LED (SD9822_NUM), then one 32-bit end frame (0xFFFFFFFF). The 24-bit
// RGB value is shifted left twice per full sequence (inherited upstream
// behavior: the rotation condition holds on two clk_slow edges), so the
// displayed color advances 2 bit positions after each start/data/end sequence.
//
// clk_delay[13] is a free-running 27 MHz counter bit (27 MHz / 2^14 =
// 1647.95 Hz). The transmit FSM toggles sk9822_ck once per rising edge of
// clk_slow, giving an SK9822 SCLK of ~823.98 Hz (32-bit frame ~38.84 ms,
// full start/data/end sequence for 12 LEDs ~0.544 s).
module top (
	input 		clk,    // Clock

	output reg	sk9822_ck = 1'b0,
	output reg  sk9822_da = 1'b0
);

parameter SD9822_NUM = 12;//串联灯珠数量

parameter FRAME_LEN  = 32;//数据帧长度

//起始帧
parameter START_FRAME = 32'H00000000;
//结束帧
parameter END_FRAME   = 32'HFFFFFFFF;
//数据帧
parameter LED_LIGHT = 5'B01111; //全局亮度
reg [23:0] data_rgb = 24'h000001; //具体颜色
wire [31:0] data_frame = {3'b111,LED_LIGHT,data_rgb};

//clk降频: clk_slow = clk / 2^14 (27 MHz -> 1647.95 Hz)
parameter CLK_FRE = 27_000_000;
reg [23:0] clk_delay = 24'd0;
wire clk_slow = clk_delay[13];
always@(posedge clk) clk_delay <= clk_delay + 24'd1;

//发送状态机
reg [31:0] send_frame;
reg [6:0] send_frame_cnt = 7'd0;
reg [4:0] send_bit_cnt = 5'd0;
reg 	  send_bit;
always@(posedge clk_slow)
	if(!sk9822_ck)begin //上升沿发送
		sk9822_ck <= 1'b1;
	end
	else begin     //下降沿取值
		sk9822_ck <= 1'b0;
		sk9822_da <= send_frame[(FRAME_LEN - 1) - send_bit_cnt];
		send_bit_cnt <= send_bit_cnt + 5'd1;

		if(send_bit_cnt == FRAME_LEN - 1)
			send_frame_cnt <= (send_frame_cnt < (SD9822_NUM + 1))? send_frame_cnt + 7'd1 : 7'd0;
	end

//发送数据控制
always@(*)
	if(send_frame_cnt == 0)
		send_frame = START_FRAME;
	else if(send_frame_cnt == (SD9822_NUM + 1))
		send_frame = END_FRAME;
	else
		send_frame = data_frame;

//颜色转移状态机
always@(posedge clk_slow)
	if(send_frame_cnt ==(SD9822_NUM + 1) & send_bit_cnt == 0)
		data_rgb <= {data_rgb[22:0],data_rgb[23]};//24位RGB移位显示

endmodule
