`ifndef _general_tester_
`define _general_tester_

module general_tester(
	input clk
);
	task automatic make_ndl(ref logic ndl_var);
		fork
			begin
				@(posedge clk);
				ndl_var = 1;
				@(posedge clk);
				ndl_var = 0;
				// @(posedge clk);
			end
		join_none
	endtask

	task automatic make_stb(ref logic var_to_stb);
		fork
			begin
				// @(posedge clk);
				var_to_stb = 1;
				@(posedge clk);
				var_to_stb = 0;
				// @(posedge clk);
			end
		join_none
	endtask


	// task automatic make_ndl(ref logic ndl_var);
	// 	// @(posedge clk);
	// 	ndl_var = 1;
	// 	@(posedge clk);
	// 	ndl_var = 0;
	// 	@(posedge clk);
	// endtask
endmodule

`endif //_general_tester_