module sync_w2r
#(
  parameter ADDRSIZE = 4
)
(
  input   rclk,
  input   [ADDRSIZE:0] wptr,
  output reg [ADDRSIZE:0] rq2_wptr = 0
);
//  initial
    // rq2_wptr = 0;

  reg [ADDRSIZE:0] rq1_wptr = 0;

  always_ff @(posedge rclk)
    {rq2_wptr,rq1_wptr} <= {rq1_wptr,wptr};

endmodule

