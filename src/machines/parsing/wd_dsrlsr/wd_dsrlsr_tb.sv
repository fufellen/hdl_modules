`include "../../machine_header.sv"
`include "../../general_tester.sv"

`include "wd_dsrlsr.sv"

module wd_dsrlsr_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	general_tester o_general_tester( .clk(clk) );
    

	parameter BYTE_PER_PACKET = 10;

	uint8_t word_in;

	logic ndl_word_in = 0;
	wd_dsrlsr #(
		.BYTE_PER_PACKET(BYTE_PER_PACKET),
		.WD_TIMEOUT(10)
	) obj_wd_dsrlsr (
		.clk(clk),
		.ndl_word_in(ndl_word_in),
		.word_in(word_in)
	);

	task automatic SendSingleByte(input uint8_t data);
		word_in <= data;
		o_general_tester.make_ndl(ndl_word_in);
	endtask

	initial begin
		repeat(2) begin
			repeat(2)@(posedge clk);

			SendSingleByte('hFF);
			SendSingleByte('hFE);

			repeat(6)SendSingleByte(3);

			SendSingleByte('hFF);
			SendSingleByte('h9B);

			// repeat(6)SendSingleByte(4);

		end
	end

endmodule

