/*
    Модуль - обертка для выбора типа FIFO
*/
`ifndef _FIFO_wrapper_
`define _FIFO_wrapper_

`include "../../machines/machine_header.sv"

// `include "../fifo_single_clock_reg_v1/fifo_single_clock_reg_v1.sv" // sinc fifo
`include "../fifo_single_clock_reg_v2/fifo_single_clock_reg_v2.sv" // sinc fifo

`include "../FIFO6/async_fifo.v" // asinc fifo

module FIFO_wrapper #( parameter
    FIFO_choice = "ASINC",
    FIFO_depth = 2, // 2^FIFO_depth байта глубина фифо
    USE_EXTERNAL_RSTN = 0
)(
    interface_fifo o_interface_fifo
);

generate // чтобы это явно при инстанцировании не прописывать
    if(!USE_EXTERNAL_RSTN) begin
        always_comb begin
            o_interface_fifo.write_reset_n = 1;
            o_interface_fifo.read_reset_n = 1;
        end
    end
endgenerate

generate
    if(FIFO_choice == "SINC") begin
        parameter DEPTH = 1 << FIFO_depth; // степень двойки

        // fifo_single_clock_reg_v1 #(
        //     .DEPTH(DEPTH) // число должно быть двойкой в степени // MUST be power of 2
        // ) o_fifo_single_clock_reg_v1 (
        //     .clk(o_interface_fifo.write_clk),
        //     .nrst(o_interface_fifo.write_reset_n), // 1

        //     .w_req( o_interface_fifo.ndl_word_in),
        //     .w_data(o_interface_fifo.word_in),
        //     .full(o_interface_fifo.fifo_full),

        //     .r_req(o_interface_fifo.ndl_get_word_out),
        //     .r_data(o_interface_fifo.word_out),
        //     .empty(o_interface_fifo.fifo_empty)
        // );

        fifo_single_clock_reg_v2 #(
            .DEPTH(DEPTH), // число должно быть двойкой в степени // MUST be power of 2
            .DATA_W(o_interface_fifo.BUS_SIZE)
        ) o_fifo_single_clock_reg_v2 (
            .clk(o_interface_fifo.write_clk),
            .nrst(o_interface_fifo.write_reset_n), // 1

            .w_req( o_interface_fifo.ndl_word_in),
            .w_data(o_interface_fifo.word_in),
            .full(o_interface_fifo.fifo_full),

            .r_req(o_interface_fifo.ndl_get_word_out),
            .r_data(o_interface_fifo.word_out),
            .empty(o_interface_fifo.fifo_empty)
        );
    end
    else if(FIFO_choice == "ASINC") begin

        async_fifo #( // буферизация данных перед передачей
            .DSIZE(o_interface_fifo.BUS_SIZE),
            .ASIZE(FIFO_depth) // 2^ASIZE байта глубина фифо
        ) o_async_fifo_1 (
            .wclk(o_interface_fifo.write_clk),
            .wrst_n(o_interface_fifo.write_reset_n), // 1
            .winc(o_interface_fifo.ndl_word_in),
            .wdata(o_interface_fifo.word_in),
            .wfull(o_interface_fifo.fifo_full),

            .rclk(o_interface_fifo.read_clk),
            .rrst_n(o_interface_fifo.read_reset_n), // 1
            .rinc(o_interface_fifo.ndl_get_word_out),
            .rdata(o_interface_fifo.word_out),
            .rempty(o_interface_fifo.fifo_empty)
        );
    end

endgenerate

endmodule

`endif // _FIFO_wrapper_