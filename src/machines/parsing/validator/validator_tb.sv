`include "../../machine_header.sv"
`include "../../general_tester.sv"

`include "validator.sv"

module validator_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	general_tester o_general_tester( .clk(clk) );
    

	parameter BYTE_PER_PACKET = 10;

	uint8_t [0:BYTE_PER_PACKET-1] pck;

	logic ndl_chk_pck = 0;
	validator #(
		.BYTE_PER_PACKET(BYTE_PER_PACKET)
	) obj_validator (
		.clk(clk),
		.ndl_chk_pck(ndl_chk_pck),
		.pck(pck)
	);

	initial begin
		pck = { 8'hFF, 8'hFE, 8'hAB, {4{8'h03}}, 8'hCD, 8'hFF, 8'h9B};

		repeat(2)@(posedge clk);
		ndl_chk_pck <= 1;
		repeat(1)@(posedge clk);
		ndl_chk_pck <= 0;
	end

endmodule

