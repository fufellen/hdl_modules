`include "../../interface_SPI.svh"
`include "SPI_master_wrapper.sv"

module SPI_master_wrapper_tb ();
	reg clk = 0; always #1 clk <= ~clk;

	interface_SPI o_interface_SPI();

	SPI_master_wrapper o_SPI_master_wrapper(
		.clk(clk),
		.o_interface_SPI(o_interface_SPI)
	);

  	logic [7:0] dataPayload[0:255];
	uint8_t dataLength = 0;
	initial begin
		repeat(10)@(posedge clk);
		o_SPI_master_wrapper.SendSingleByte(8'hAA);
		// o_SPI_master_wrapper.SendSingleByte(1);
		o_SPI_master_wrapper.SendSingleByte(2);

		repeat(10)@(posedge clk);
		dataLength      = 6;
		
		dataPayload[0]  = 8'h00;
		dataPayload[1]  = 8'h01;
		dataPayload[2]  = 8'h80;
		dataPayload[3]  = 8'hFF;
		dataPayload[4]  = 8'h55;
		dataPayload[5]  = 8'hAA;
		o_SPI_master_wrapper.SendMultiByte(dataPayload, dataLength);
	end
	
endmodule