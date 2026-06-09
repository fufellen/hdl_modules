`ifndef _DATA_TRANSFER_CDC_
`define _DATA_TRANSFER_CDC_

`include "../machine_header.sv"
`include "../../FIFO/FIFO6/async_fifo.v"
/*
    модуль получает данные по иглам в одном клок домене 
    и выдает иглы с данными в другом клок домене
*/
module data_transfer_CDC #(
    parameter ASIZE = 2 // 2^ASIZE байта глубина фифо
)(
    // игла - данные из одного клок домена в другой
    input
        logic
            clk_1,
            clk_2,

            ndl_word_in_clk_1,
        uint8_t word_in,
        logic external_module_busy,
    
    output
        logic ndl_word_out_clk_2 = 0,
        logic fifo_full,
        logic fifo_empty,
        uint8_t word_out // todo - нужно буферизировать данные, чтобы свести слаки
);

    logic ndl_word_out_clk_2_local;
    uint8_t word_out_local;
    async_fifo #( // буферизация данных перед передачей
        .ASIZE(ASIZE) // 2^ASIZE байта глубина фифо
    ) o_async_fifo_into (
        .wclk(clk_1),
        .wrst_n(1),
        .winc(ndl_word_in_clk_1),
        .wdata(word_in),
        .wfull(fifo_full),

        .rclk(clk_2),
        .rrst_n(1),
        .rinc(ndl_word_out_clk_2_local),
        .rdata(word_out_local),
        .rempty(fifo_empty)
    );

	always_ff @(posedge clk_2) begin // генератор игл
		ndl_word_out_clk_2_local <= 0;

		if(!fifo_empty && !external_module_busy) begin
			if(ndl_word_out_clk_2_local)
				ndl_word_out_clk_2_local <= 0;
			else begin
				ndl_word_out_clk_2_local <= 1;
                word_out <= word_out_local;
            end
		end

        // slack
        ndl_word_out_clk_2 <= 0;
        if(ndl_word_out_clk_2_local)
            ndl_word_out_clk_2 <= 1;
	end

endmodule



`endif //_DATA_TRANSFER_CDC_