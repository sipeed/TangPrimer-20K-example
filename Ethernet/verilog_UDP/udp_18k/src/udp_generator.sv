//----------------------------------------------------------------------
//   Licensed under the Apache License, Version 2.0 (the
//   "License"); you may not use this file except in
//   compliance with the License.  You may obtain a copy of
//   the License at
//
//       http://www.apache.org/licenses/LICENSE-2.0
//
//   Unless required by applicable law or agreed to in
//   writing, software distributed under the License is
//   distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
//   CONDITIONS OF ANY KIND, either express or implied.  See
//   the License for the specific language governing
//   permissions and limitations under the License.
//----------------------------------------------------------------------
//----------------------------------------------------------------------
// Author          : LAKKA
// Mail            : Ja_P_S@outlook.com
// File            : udp_generator.sv
// Description     : UDP/IPv4/ARP packet header generator and TX buffer. Split from udp.sv for readability;
//                   logic unchanged.
//----------------------------------------------------------------------
//----------------------------------------------------------------------
// Creation Date   : 06.05.2023
//----------------------------------------------------------------------

//先tx_en，把数据输进来，然后req，开始发送
module udp_generator #(parameter bit [31:0] ip_adr = 32'd0)(
    input clk, rst,
    input [7:0] data,
    input tx_en,
    input req,
    input [31:0] ip_adr_i,
    input [15:0] src_port,
    input [15:0] dst_port,

    output logic [31:0] head_o,
    output logic [7:0] data_o,
    output logic head_en,
    output logic data_en,
    output logic fin,

    output logic busy,

    output logic full
);

logic [7:0] buffer[2047:0];

shortint begin_ptr;
shortint end_ptr;

logic [7:0] buffer_port_i;
logic [7:0] buffer_port_o;
logic buffer_wr;

byte udp_gen_status;
shortint udp_gen_cnt;

logic [17:0] checksum;
logic [17:0] head_checksum;
logic [15:0] send_checksum;
logic [15:0] send_head_checksum;


logic [7:0] lst_in;

logic [15:0] sendlen;

logic [31:0] local_ip;
logic [31:0] local_src_port;
logic [31:0] local_dst_port;

logic [15:0] pack_num;
logic [15:0] head_len;
logic [15:0] udp_len;

always_comb begin
    head_len <= 16'd28 + sendlen[15:0];
    udp_len <= 16'd8 + sendlen[15:0];
    send_checksum <= 16'hFFEF - checksum[15:0];
    if(checksum[15:0]>16'hFFEF)begin
        send_checksum <= 16'hFFEF - 16'd1 - checksum[15:0];
    end
    send_head_checksum <= 16'h0000 - head_checksum[15:0];
end

logic [7:0] udp_head_p1 [3:0] = {8'h08, 8'h00, 8'h45, 8'h00};
logic [7:0] udp_head_p2 [3:0] = {8'h40, 8'h00, 8'h40, 8'h11};

always@(posedge clk or negedge rst)begin
    if(rst == 0)begin
        begin_ptr <= 0;
        end_ptr <= 0;
        head_en <= 1'b0;
        data_en <= 1'b0;
        fin <= 1'b0;

        buffer_wr <= 1'b0;
        udp_gen_status <= 0;

        checksum <= 18'h00000;
        head_checksum <= 18'h00000;
        sendlen <= 0;

        full <= 0;
    end else begin
        buffer_wr <= 1'b0;
        if(buffer_wr && (!full))
            buffer[end_ptr] <= buffer_port_i;
        buffer_port_o <= buffer[begin_ptr];

        full <= (end_ptr + 2048 - begin_ptr)%2048 > (2048-128);

        head_en <= 1'b0;
        data_en <= 1'b0;
        fin <= 1'b0;
        busy <= (udp_gen_status != 0) || req;

        udp_gen_cnt <= udp_gen_cnt + 16'd1;

        if(tx_en)begin
            lst_in <= data;

            buffer_wr <= 1'b1;
            buffer_port_i <= data;
            end_ptr <= (end_ptr + 1)%16'd2048;
            sendlen <= sendlen + 16'd1;
            if(sendlen[0] == 1'b1)begin
                checksum <= {2'b0,checksum[15:0]} + {lst_in,data} + {16'd0,checksum[17:16]};
            end
        end

        case(udp_gen_status)
            0:begin
                if(req)begin
                    udp_gen_status <= 1;
                    udp_gen_cnt <= 0;
                    local_ip <= ip_adr_i;
                    local_src_port <= src_port;
                    local_dst_port <= dst_port;
                    pack_num <= pack_num + 16'd1;

                    head_checksum <= 18'h0C512;
                end
            end
            1:begin
                //length *2 + protocol + src_ip + dst_ip  + src_port + dst_port
                if(udp_gen_cnt == 0)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]} + {2'b00,sendlen} + {2'b00,sendlen} + 18'h11;
                end
                if(udp_gen_cnt == 1)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]} + {2'b00,ip_adr[31:16]} + {2'b00,ip_adr[15:0]};
                end
                if(udp_gen_cnt == 2)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]} + {2'b00,local_ip[31:16]} + {2'b00,local_ip[15:0]};
                end
                if(udp_gen_cnt == 3)begin
                    checksum <= 18'({2'b0,checksum[15:0]} + {16'd0,checksum[17:16]} + {2'b00,local_src_port} + {2'b00,local_dst_port});
                end
                if(udp_gen_cnt == 4)begin
                    if(sendlen[0] == 1'b1)begin
                        checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]} + {lst_in,8'd00};
                    end
                end
                if(udp_gen_cnt == 5)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]};
                end
                if(udp_gen_cnt == 6)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]};
                end
                if(udp_gen_cnt == 7)begin
                    checksum <= {2'b0,checksum[15:0]} + {16'd0,checksum[17:16]};
                end

                //headchksum, len + id + src_ip + dst_ip
                if(udp_gen_cnt == 0)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]} + {2'b00,pack_num};
                if(udp_gen_cnt == 1)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]} + {2'b00,head_len};
                if(udp_gen_cnt == 2)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]} + {2'b00,local_ip[31:16]} + {2'b00,local_ip[15:0]};
                if(udp_gen_cnt == 3)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]} + {2'b00,ip_adr[31:16]} + {2'b00,ip_adr[15:0]};
                if(udp_gen_cnt == 4)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]};
                if(udp_gen_cnt == 5)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]};
                if(udp_gen_cnt == 6)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]};
                if(udp_gen_cnt == 7)
                    head_checksum <= {2'b0,head_checksum[15:0]} + {16'd0,head_checksum[17:16]};

                if(udp_gen_cnt == 0)begin//push ip
                    head_en <= 1'b1;
                    head_o <= local_ip;
                end
                if(udp_gen_cnt == 1)begin//push length
                    head_en <= 1'b1;
                    head_o <= head_len + 14;
                end

                data_en <= 1'b1;
                if(udp_gen_cnt < 4)data_o <= udp_head_p1[3-udp_gen_cnt];
                if(udp_gen_cnt >= 4 && udp_gen_cnt < 6)data_o <= head_len[(5-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 6 && udp_gen_cnt < 8)data_o <= pack_num[(7-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 8 && udp_gen_cnt < 12)data_o <= udp_head_p2[11-udp_gen_cnt];
                if(udp_gen_cnt >= 12 && udp_gen_cnt < 14)data_o <= send_head_checksum[(13-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 14 && udp_gen_cnt < 18)data_o <= ip_adr[(17-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 18 && udp_gen_cnt < 22)data_o <= local_ip[(21-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 22 && udp_gen_cnt < 24)data_o <= local_src_port[(23-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 24 && udp_gen_cnt < 26)data_o <= local_dst_port[(25-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 26 && udp_gen_cnt < 28)data_o <= udp_len[(27-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 28 && udp_gen_cnt < 30)data_o <= send_checksum[(29-udp_gen_cnt)*8 +: 8];
                if(udp_gen_cnt >= 30)data_o <= buffer_port_o;

                if(udp_gen_cnt >= 28 && udp_gen_cnt < 28+sendlen)begin
                    begin_ptr <= (begin_ptr + 1)%16'd2048;
                end

                if(udp_gen_cnt == 29+sendlen)begin
                    udp_gen_status <= 2;
                    sendlen <= 0;
                end
            end
            2:begin
                fin <= 1'b1;
                udp_gen_status <= 0;

                checksum <= 18'h00000;
            end

        endcase
    end
end


endmodule
