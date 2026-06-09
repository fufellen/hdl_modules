`ifndef _sync_fifo_ 
`define _sync_fifo_

`include "../../synchronizer/synchronizer.sv"

module sync_fifo #(
  parameter FIFO_SIZE = 8,
  parameter FIFO_SIZE_LG2 = $clog2(FIFO_SIZE),
  parameter DWIDTH = 32
)(
  input wire CLK1,
  input wire CLK2,
  input wire RST,

  // write
  output wire FULL,
  input wire WR_EN,
  input wire [DWIDTH-1:0] WR_DATA,

  // read
  output wire EMPTY,
  input wire RD_EN,
  output wire [DWIDTH-1:0] RD_DATA
);

// Memory and pointers
reg [DWIDTH-1:0] mem[0:FIFO_SIZE-1];
reg [FIFO_SIZE_LG2:0] write_ptr, read_ptr;
reg [FIFO_SIZE_LG2:0] gray_write_ptr, gray_read_ptr;

// Synchronized pointers
wire [FIFO_SIZE_LG2:0] sync_gray_write_ptr, sync_gray_read_ptr;

// Convert pointers to Gray code
always_ff @(posedge CLK1 or posedge RST) begin
    if (RST) write_ptr <= 0;
    else if (WR_EN && !FULL) write_ptr <= write_ptr + 1;
end
always_ff @(posedge CLK2 or posedge RST) begin
    if (RST) read_ptr <= 0;
    else if (RD_EN && !EMPTY) read_ptr <= read_ptr + 1;
end

assign gray_write_ptr = (write_ptr >> 1) ^ write_ptr;
assign gray_read_ptr = (read_ptr >> 1) ^ read_ptr;

// Synchronization
synchronizer #(.WIDTH(FIFO_SIZE_LG2+1)) sync_wr2rd (.clk(CLK2), .data_in(gray_write_ptr), .data_out(sync_gray_write_ptr));
synchronizer #(.WIDTH(FIFO_SIZE_LG2+1)) sync_rd2wr (.clk(CLK1), .data_in(gray_read_ptr), .data_out(sync_gray_read_ptr));

// Convert Gray back to binary for comparison
function [FIFO_SIZE_LG2:0] gray_to_binary(input [FIFO_SIZE_LG2:0] gray);
    integer i;
    begin
        gray_to_binary[FIFO_SIZE_LG2] = gray[FIFO_SIZE_LG2];
        for (i = FIFO_SIZE_LG2-1; i >= 0; i = i - 1) begin
            gray_to_binary[i] = gray_to_binary[i+1] ^ gray[i];
        end
    end
endfunction

wire [FIFO_SIZE_LG2:0] bin_write_ptr = gray_to_binary(sync_gray_write_ptr);
wire [FIFO_SIZE_LG2:0] bin_read_ptr = gray_to_binary(sync_gray_read_ptr);

// Status flags
assign FULL = (bin_write_ptr[FIFO_SIZE_LG2-1:0] == read_ptr[FIFO_SIZE_LG2-1:0]) && (bin_write_ptr[FIFO_SIZE_LG2] != read_ptr[FIFO_SIZE_LG2]);
assign EMPTY = (sync_gray_write_ptr == gray_read_ptr);

// Memory access
assign RD_DATA = mem[read_ptr[FIFO_SIZE_LG2-1:0]];
always_ff @(posedge CLK1) begin
    if (WR_EN && !FULL) mem[write_ptr[FIFO_SIZE_LG2-1:0]] <= WR_DATA;
end

endmodule

`endif  //_sync_fifo_

