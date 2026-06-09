// чтение байт с последовательного порта и запись их в память
// размер считанного пакета должен быть не меньше 18 байт, иначе сброс по таймауту

/*
    LSB:
        FE FF 00 00 FF FF 00 00 00 00 00 00 00 00 00 00 9B FF 
        head                                            terminator
    []  0  1 ...                                        16 17
    инвертирование порядка благодаря способу записи
*/
module machine_parse_pack_from_UART
#(
    parameter UART_BOD_RATE     = 115_200,
    parameter CLK_FREQUENCY     = 27_000_000,
    parameter BYTE_PER_PACKET   = 18
)(
    input   clk,
    output  [(BYTE_PER_PACKET-4)-1:0][7:0] r_packet_fields,
    output  packet_validated, // игла на валидный пакет
    input   UART_Rx_wire
);

logic [7:0] w_Rx_Byte; // входной байт
logic w_Rx_DV;

localparam BIT_PER_BYTE = 8;
localparam CLKS_PER_BIT = CLK_FREQUENCY / UART_BOD_RATE;
localparam WD_TIMEOUT = CLKS_PER_BIT * BIT_PER_BYTE * 5; // таймер по времени на 5 байт

parser1 #(
    .WD_TIMEOUT(WD_TIMEOUT),
    .BYTE_PER_PACKET(BYTE_PER_PACKET),
    .ENABLE_WD(1)
) o_parser (
    .clk(clk),
    .w_Rx_Byte(w_Rx_Byte),
    .w_Rx_DV(w_Rx_DV),

    .r_packet_fields(r_packet_fields),
    .packet_validated(packet_validated)
);

uart_rx #(
    .UART_FREQUENCY(UART_BOD_RATE),
    .CLK_FREQUENCY(CLK_FREQUENCY)
) UART_RX_INST (
    .i_Clock(clk),

    .i_Rx_Serial(UART_Rx_wire),     // UART wire
    .o_Rx_DV(w_Rx_DV),              // pulse data received
    .o_Rx_Byte(w_Rx_Byte)            // received byte
);

endmodule //machine_pack_to_UART