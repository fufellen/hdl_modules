`include "../../machines/machine_header.sv"
`include "../../machines/general_tester.sv"

`include "FIFO_wrapper.sv"

module FIFO_wrapper_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	general_tester o_general_tester( .clk(clk) );
    
	interface_fifo o_interface_fifo();

	assign o_interface_fifo.write_clk = clk;
	assign o_interface_fifo.read_clk = clk;

	FIFO_wrapper #(
		.FIFO_choice("SINC"),
		// .FIFO_choice("ASINC"),
		.FIFO_depth(3) // 2^FIFO_depth байта глубина фифо
	) o_FIFO_wrapper (
    	.o_interface_fifo(o_interface_fifo)
	);

	task automatic SendSingleByte(input uint8_t data); begin
		o_interface_fifo.word_in <= data;
		o_general_tester.make_ndl(o_interface_fifo.ndl_word_in);
	end	endtask

	uint8_t word = 1;

	initial begin
		repeat(1) begin
			repeat(10)@(posedge clk);
			
			repeat(8) begin // накачка пользовательскими данными
				SendSingleByte(word);
				word ++;
			end
		end
	end

	initial begin
		o_interface_fifo.ndl_get_word_out <= 0;

		repeat(40)@(posedge clk); // ждем пока данные накачаются

		forever begin // выкачка всего фифо
			@(posedge clk);
			o_interface_fifo.ndl_get_word_out <= 0;
			if(!o_interface_fifo.fifo_empty) begin
				if(o_interface_fifo.ndl_get_word_out)
					o_interface_fifo.ndl_get_word_out <= 0;
				else
					o_interface_fifo.ndl_get_word_out <= 1;
			end
		end
	end

endmodule

