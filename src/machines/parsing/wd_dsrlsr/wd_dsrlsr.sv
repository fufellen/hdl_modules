`ifndef _wd_dsrlsr_
`define _wd_dsrlsr_

`include "../../machine_header.sv"
`include "../../../timer/timer.sv"

/*
    собирает пакет из последовательности байт
    если превышено время ожидания очередного байта - 
        - пакет стирается и начинается ожидание очередного байта
*/

module wd_dsrlsr #( // собирает пакет из последовательных байт
    parameter
        BYTE_PER_PACKET = 18,
        WD_TIMEOUT = -'b1, // максимально возможное значение в переменной
        ENABLE_WD = 1
)(
  input
    logic
        clk,
        ndl_word_in,
    uint8_t word_in,

  output
    logic ndl_pck_rdy = 0,
    uint8_t [0 : BYTE_PER_PACKET - 1]pck = '{default: 'bz} // упакованный массив
);
    logic [$clog2(BYTE_PER_PACKET) - 1 : 0]idx = 0;

	wire rst_wd_tmr = (ENABLE_WD && idx) ? ndl_word_in : 1; // если idx == 0 - выкл таймер

    logic wd_tmr;
    timer #( .PERIOD(WD_TIMEOUT) ) dbg_tmr (
        .clk(clk),
        .period(WD_TIMEOUT),
        .reset(rst_wd_tmr),
        .timer_event_stb(wd_tmr)
    );

    always_ff @(posedge clk) begin
        ndl_pck_rdy <= 0;
        if(wd_tmr) idx <= 0;

        if(ndl_word_in) begin
            pck[idx] <= word_in;

            if(idx < BYTE_PER_PACKET-1)
                idx <= idx + 1;
            else begin
                idx <= 0;
                ndl_pck_rdy <= 1;
            end
        end
    end
    
endmodule

`endif // _wd_dsrlsr_