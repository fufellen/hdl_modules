`include "front_detector.sv"

module front_detector_tb();

logic clk = 0;
always #1 clk <= ~clk;
logic rst = 0;

parameter busSize = 1;
logic [busSize-1:0]i_raw_wire = 0;
logic [busSize-1:0]needle_front_detected;
logic [busSize-1:0]needle_backfront_detected;
logic [busSize-1:0]needle_change_detected;

initial begin
    repeat(5) @(posedge(clk));
    i_raw_wire <= 0;
    repeat(1) @(posedge clk);
    i_raw_wire <= 1;
    repeat(1) @(posedge clk);
    i_raw_wire <= 0;


    forever begin
        repeat(5) @(posedge(clk));
        // i_control <= $unsigned($random) % 10;
        i_raw_wire <= $unsigned($random);
    end
end

front_detector #(
    .busSize(busSize)
    , .is_fast(1)
    // , .is_fast(0)
) o_front_detector (
    .clk(clk), 
    .i_raw_wire(i_raw_wire),
    .needle_front_detected(needle_front_detected),
    .needle_backfront_detected(needle_backfront_detected),
    .needle_change_detected(needle_change_detected)
);

endmodule