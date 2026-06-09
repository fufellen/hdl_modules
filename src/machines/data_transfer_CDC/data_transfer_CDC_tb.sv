`include "../machine_header.sv"
`include "../general_tester.sv"

`include "data_transfer_CDC.sv"

module data_transfer_CDC_tb ();
	reg clk = 0; always #3 clk <= ~clk;
	reg clk_fast = 0; always #1 clk_fast <= ~clk_fast;

	general_tester o_general_tester( .clk(clk) );
    
	logic 
		ndl_word_in = 0,
		ndl_get_word_out = 0,
		out_data_ready
	;

	uint8_t 
		word_in = 0,
		word_out
	;

	data_transfer_CDC o_data_transfer_CDC(
		.clk_1(clk),
		.ndl_word_in_clk_1(ndl_word_in),
		.word_in(word_in),

		.clk_2(clk_fast),
		.ndl_word_out_clk_2(ndl_word_out),
		.word_out(word_out)
	);

	task automatic SendSingleByte(input uint8_t data); begin
		word_in <= data;
		o_general_tester.make_ndl(ndl_word_in);
	end	endtask

  	logic [7:0] dataPayload[0:255];
	always_comb begin
		// dataPayload[0]  = 8'h00;
		// dataPayload[1]  = 8'h01;
		// dataPayload[2]  = 8'h80;
		// dataPayload[3]  = 8'hFF;
		// dataPayload[4]  = 8'h55;
		// dataPayload[5]  = 8'hAA;

		dataPayload[0]  = 0;
		dataPayload[1]  = 3;
		dataPayload[2]  = 4;
		dataPayload[3]  = 5;
		dataPayload[4]  = 6;
		dataPayload[5]  = 7;
	end

	uint8_t 
		dataLength = 6,
		word = 1;

	initial begin
		repeat(1) begin
			repeat(4)@(posedge clk);

			// накачка пользовательскими данными
			// repeat(3) begin
			// 	SendSingleByte(word);
			// 	word ++;
			// end

			// передача на отправку 3х байт
			SendSingleByte(1);
			SendSingleByte(2);
			SendSingleByte(3);

			// repeat(10)@(posedge clk);
			// o_SPI_master_wrapper.SendSingleByte(1);
			// o_SPI_master_wrapper.SendSingleByte(2);

			repeat(3)@(posedge clk);
		end
	end

	// initial begin
	// 	repeat(600)@(posedge clk);
	// 	forever begin
	// 		@(posedge clk);
	// 		if(out_data_ready)
	// 			o_general_tester.make_ndl(ndl_get_word_out);
	// 	end
	// end

	always_ff @(posedge clk) begin
		ndl_get_word_out <= 0;

		if(out_data_ready) begin
			if(ndl_get_word_out)
				ndl_get_word_out <= 0;
			else
				ndl_get_word_out <= 1;
		end
	end

endmodule

