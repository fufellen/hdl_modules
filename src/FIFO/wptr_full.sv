module wptr_full
#(
  parameter ADDRSIZE = 4
)
(
  input   winc, wclk,
  input   [ADDRSIZE :0] wq2_rptr,
  output reg  wfull = 0,
  output  [ADDRSIZE-1:0] waddr,
  output reg [ADDRSIZE :0] wptr = 0
);
    // initial begin
        // wfull = 0;
        // wptr = 0;
    // end

  reg [ADDRSIZE:0] wbin = 0;
  wire [ADDRSIZE:0] wgraynext, wbinnext;

  // GRAYSTYLE2 pointer
  always_ff @(posedge wclk)
    {wbin, wptr} <= {wbinnext, wgraynext};

  // Memory write-address pointer (okay to use binary to address memory)
  assign waddr = wbin[ADDRSIZE-1:0];
  assign wbinnext = wbin + (winc & ~wfull);
  
  // assign wgraynext = wbinnext;//(wbinnext>>1) ^ wbinnext; // конвертация в ГРЕЙ
  assign wgraynext = (wbinnext>>1) ^ wbinnext; // конвертация в ГРЕЙ

  //------------------------------------------------------------------
  // Simplified version of the three necessary full-tests:
  // assign wfull_val=((wgnext[ADDRSIZE] !=wq2_rptr[ADDRSIZE] ) &&
  // (wgnext[ADDRSIZE-1] !=wq2_rptr[ADDRSIZE-1]) &&
  // (wgnext[ADDRSIZE-2:0]==wq2_rptr[ADDRSIZE-2:0]));
  //------------------------------------------------------------------

  assign wfull_val = (wgraynext=={~wq2_rptr[ADDRSIZE:ADDRSIZE-1], wq2_rptr[ADDRSIZE-2:0]});
  // assign wfull_val = (wgraynext == wq2_rptr);

  always_ff @(posedge wclk)
    wfull <= wfull_val;

endmodule
