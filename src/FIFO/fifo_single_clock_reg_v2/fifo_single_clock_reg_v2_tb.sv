`include "../../machines/machine_header.sv"
`include "../../machines/general_tester.sv"
`include "fifo_single_clock_reg_v2.sv"
`include "../../machines/machine_header.sv"

module fifo_single_clock_reg_v2_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	general_tester o_general_tester( .clk(clk) );
    
	interface_fifo o_interface_fifo();

	parameter ASIZE = 2;
    parameter DEPTH = 1 << ASIZE; // степень двойки
    parameter DEPTH_W = $clog2(DEPTH) + 1;
    logic [DEPTH_W-2:0] w_ptr, r_ptr;
	// if(w_ptr > r_ptr)
	//     num_words <= w_ptr - r_ptr;
	// else
	//     num_words <= DEPTH - r_ptr +  w_ptr;
	uint16_t num_words;
	// logic [DEPTH_W-2:0] num_words;
	// assign num_words = w_ptr - r_ptr;
	
	fifo_single_clock_reg_v2 #(
		.DEPTH(DEPTH) // число должно быть двойкой в степени // MUST be power of 2
	) o_fifo_single_clock_reg_v2 (
		.clk(clk),
		.nrst(1),

		.w_req( o_interface_fifo.ndl_word_in),
		.w_data(o_interface_fifo.word_in),
		.full(o_interface_fifo.fifo_full),

		.r_req(o_interface_fifo.ndl_get_word_out),
		.r_data(o_interface_fifo.word_out),
		.empty(o_interface_fifo.fifo_empty),

		.w_ptr(w_ptr), // write pointer
        .r_ptr(r_ptr),  // read pointer
		.words_stored(num_words)
	);

	task automatic SendSingleByte(input uint8_t data); begin
		o_interface_fifo.word_in <= data;
		o_general_tester.make_ndl(o_interface_fifo.ndl_word_in);
	end	endtask

	task automatic GetSingleByte(); begin
		o_general_tester.make_ndl(o_interface_fifo.ndl_get_word_out);
	end	endtask

	uint8_t word = 1;



	initial begin
		repeat(2) begin
			repeat(5)@(posedge clk);
			
			repeat(4) begin // накачка пользовательскими данными
				SendSingleByte(word);
				word ++;
			end

			repeat(5)@(posedge clk);

			repeat(4) begin // накачка пользовательскими данными
				GetSingleByte();
				word ++;
			end
		end
	end

	// initial begin
	// 	o_interface_fifo.ndl_get_word_out <= 0;

	// 	repeat(40)@(posedge clk); // ждем пока данные накачаются

	// 	forever begin // выкачка всего фифо
	// 		@(posedge clk);
	// 		o_interface_fifo.ndl_get_word_out <= 0;
	// 		if(!o_interface_fifo.fifo_empty) begin
	// 			if(o_interface_fifo.ndl_get_word_out)
	// 				o_interface_fifo.ndl_get_word_out <= 0;
	// 			else
	// 				o_interface_fifo.ndl_get_word_out <= 1;
	// 		end
	// 	end
	// end

endmodule

