module rptr_empty
#(
  parameter ADDRSIZE = 4
)
(
  input   rinc, rclk,
  input   [ADDRSIZE :0] rq2_wptr,
  output reg rempty = 1,
  output  [ADDRSIZE-1:0] raddr,
  output reg [ADDRSIZE :0] rptr = 0
);
// initial begin
    // rempty = 1;
    // rptr = 0;
// end

  reg [ADDRSIZE:0] rbin = 0;
  wire [ADDRSIZE:0] rgraynext, rbinnext;

  //-------------------
  // GRAYSTYLE2 pointer
  //-------------------

  always_ff @(posedge rclk)
      {rbin, rptr} <= {rbinnext, rgraynext};

  // Memory read-address pointer (okay to use binary to address memory)
  assign raddr = rbin[ADDRSIZE-1:0];
  assign rbinnext = rbin + (rinc & ~rempty);

  assign rgraynext = rbinnext;//(rbinnext>>1) ^ rbinnext; // конвертация в грей

  // assign rgraynext = (rbinnext>>1) ^ rbinnext; // конвертация в грей

  //---------------------------------------------------------------
  // FIFO empty when the next rptr == synchronized wptr or on reset
  //---------------------------------------------------------------
  logic rempty_val;
  assign rempty_val = (rgraynext == rq2_wptr);

  always_ff @(posedge rclk)
    rempty <= rempty_val;

endmodule
