//----------------------------------------------------------------------
// RMII PHY interface shared by top.sv and udp.sv
//----------------------------------------------------------------------
`ifndef RMII_INTERFACE
`define RMII_INTERFACE
interface rmii(
    input  clk50m,   // 50 MHz RMII reference clock from RTL8201F
    input  rx_crs,   // carrier sense / receive data valid
    output mdc,      // SMI management clock (1 MHz)
    output txen,     // transmit enable
    inout  mdio,     // SMI management data (open-drain)
    output [1:0] txd,
    input  [1:0] rxd
);
endinterface //rmii
`endif //RMII_INTERFACE
