`ifndef _parser1_
`define _parser1_

`include "../../machine_header.sv"
`include "../wd_dsrlsr/wd_dsrlsr.sv"
`include "../validator/validator.sv"

/*
    прием байтовой последовательности
    проверка заголовка и терминатора
    вывод сигнала валидности пакета и нагрузки
*/
module parser1 #( parameter
    WD_TIMEOUT = 100, // `TIME_S_TO_TICK(1/100)
    BYTE_PER_PACKET = 18,
    ENABLE_WD = 1,
    SRVC_BTS = 2 // колво служебных байт физического уровня
)(
    input
        logic
            clk,
            ndl_word_in,          // receive another byte
        uint8_t word_in,

    output 
        uint8_t [0:(BYTE_PER_PACKET - SRVC_BTS*2) - 1] pck_pload, // parsed pack
        logic ndl_pck_vld // packed validated
);

    logic ndl_pck_rdy;
    uint8_t [0 : BYTE_PER_PACKET - 1] pck;

    validator #(
        .BYTE_PER_PACKET(BYTE_PER_PACKET)
    ) o_validator (
        .clk(clk),
        .ndl_chk_pck(ndl_pck_rdy),
        .ndl_pck_vld(ndl_pck_vld),

        .pck(pck),
        .pck_pload(pck_pload)
    );

    wd_dsrlsr #(
        .BYTE_PER_PACKET(BYTE_PER_PACKET),
        .WD_TIMEOUT(WD_TIMEOUT),
        .ENABLE_WD(ENABLE_WD)
    ) obj_wd_dsrlsr (
        .clk(clk),
        .ndl_word_in(ndl_word_in),
        .word_in(word_in),
        .ndl_pck_rdy(ndl_pck_rdy),
        .pck(pck)
    );
endmodule

`endif // _parser1_