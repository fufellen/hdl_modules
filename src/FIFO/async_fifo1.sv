// Top level wrapper
//

// instantation
/*
async_fifo1#(
  .DSIZE(),
  .ASIZE()
 ) async_fifo (
  .winc(), .wclk(), .wrst_n(),//winc write enable signal
  .rinc(), .rclk(), .rrst_n(),//rinc read enable signal

  .wdata(), //[DSIZE-1:0]

  .rdata, // [DSIZE-1:0] 
  .wfull(),
  .rempty()
);
*/

module async_fifo1
#(
  parameter DSIZE = 8, // размер слова
  parameter ASIZE = 4  // (2^ASIZE) хранящихся слов
 )
(
  input   winc, wclk,//winc write enable signal
  input   rinc, rclk,//rinc read enable signal
  input   [DSIZE-1:0] wdata,

  output  [DSIZE-1:0] rdata,
  output  wfull,
  output  rempty
);

  wire [ASIZE-1:0] waddr, raddr;
  wire [ASIZE:0] wptr, rptr, wq2_rptr, rq2_wptr;

  sync_r2w #(ASIZE) sync_r2w (.*);
  sync_w2r #(ASIZE) sync_w2r (.*);
  fifomem #(DSIZE, ASIZE) fifomem (.*);
  rptr_empty #(ASIZE) rptr_empty (.*);
  wptr_full #(ASIZE) wptr_full (.*);

endmodule
