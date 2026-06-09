`include "../../machine_header.sv"
`include "../../general_tester.sv"

`include "parser1.sv"

module parser1_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	general_tester o_general_tester( .clk(clk) );
    
	logic 
		ndl_word_in = 0
	;

	uint8_t 
		word_in = 0,
		word_out
	;

	parameter 	BYTE_PER_PACKET = 23; // 2 + 1 + 1 + 1 + 16 + 2

	uint8_t [0:(BYTE_PER_PACKET) - 1] pck_pload;

	parser1 #(
		.WD_TIMEOUT(5),
		.BYTE_PER_PACKET(BYTE_PER_PACKET),
		.ENABLE_WD(1)
	) o_parser1 (
		.clk(clk),
		.word_in(word_in),
		.ndl_word_in(ndl_word_in),
		.pck_pload(pck_pload),
		.ndl_pck_vld(ndl_pck_vld)
	);

	task automatic SendSingleByte(input uint8_t data); begin
		word_in <= data;
		o_general_tester.make_ndl(ndl_word_in);
	end	endtask

	int cnt = 0;
	initial begin
		repeat(1) begin
			repeat(10)@(posedge clk);

			// отправка битого пакета
			SendSingleByte('hFF);
			SendSingleByte('hFE);

			SendSingleByte('h10); 	// номер протокола
			SendSingleByte('hBB);	// сквозная нумерация

			SendSingleByte('hCC);	// номер команды
			repeat(16) SendSingleByte(cnt++); // нагрузка протокола

			SendSingleByte('hFF);
			SendSingleByte('h9B);

		end
			// repeat(10)@(posedge clk); // отправка после таймаута

			// // отправка корректного пакета
			// SendSingleByte('hFF);
			// SendSingleByte('hFE);

			// SendSingleByte('hAA); 	// номер протокола
			// SendSingleByte('hBB);	// сквозная нумерация

			// repeat(6)SendSingleByte(3);
			// SendSingleByte('hFF);
			// SendSingleByte('h9B);
	end

endmodule

