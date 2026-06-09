`ifndef _synchronizer_ 
`define _synchronizer_
module synchronizer #( // переходной модуль для устранения метастабильности при переходе между клок доменами
  parameter 
    WIDTH = 3
)(
  input clk, rst_n, [WIDTH-1:0] data_in, 
  output reg [WIDTH-1:0] data_out
);
  reg [WIDTH-1:0] storage;
  always_ff@(posedge clk) begin
    storage <= data_in;
    data_out <= storage;
  end
endmodule
`endif  //_synchronizer_