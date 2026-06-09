`ifndef _sync_register_ 
`define _sync_register_

module sync_register #( parameter busSize = 1 )(
    input clk,                   // тактирование модуля    
    input [busSize-1:0] i_raw_wire,

    output reg [busSize-1:0] o_synced_wire = 0
);

always @(posedge(clk))
    // o_wire_latched[busSize-1:0] <= {i_raw_wire[busSize-1:0]};
    o_synced_wire <= i_raw_wire;
endmodule

`endif  // _sync_register_