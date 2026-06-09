//
// Read pointer to write clock synchronizer
//
module sync_r2w
#(
  parameter ADDRSIZE = 4
)
(
  input   wclk,
  input   [ADDRSIZE:0] rptr,
  output reg [ADDRSIZE:0] wq2_rptr = 0//readpointer with write side
);
// initial
    // wq2_rptr = 0;

  reg [ADDRSIZE:0] wq1_rptr = 0;

  always_ff @(posedge wclk)
    {wq2_rptr,wq1_rptr} <= {wq1_rptr,rptr};

endmodule
