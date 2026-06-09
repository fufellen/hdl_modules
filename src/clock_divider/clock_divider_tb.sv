`ifndef _clock_divider_tb_
`define _clock_divider_tb_

`include "../machines/general_tester.sv"
`include "clock_divider.sv"

module clock_divider_tb();

    reg clk = 0;
    always #1 clk <= ~clk; // квантование цифровой части
	general_tester o_general_tester(.clk(clk));

    clock_divider #(
        .DIVISOR(5),
        .INIT_VAL(0)
    ) obj_clock_divider(
        .clock_in(clk),
        .clock_out()
    );

    initial begin

    end

endmodule

`endif // _ref_encoder_v4_tb_