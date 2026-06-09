`ifndef SPIPACKPARSER
`define SPIPACKPARSER

`include "parser1/parser1.sv"
`include "../machine_header.sv"
`include "../../SPI/interface_SPI.svh"
`include "../../SPI/SPI_Slave/SPI_slave_overhead/SPI_slave_overhead/SPI_slave_overhead.sv"

module SPI_pack_parser #( parameter
    BYTE_PER_PACKET = 18,
    SRVC_BTS = 2
)(
    input
        clk,
    output
        ndl_pck_vld, // игла на валидный пакет
        uint8_t [0:(BYTE_PER_PACKET - SRVC_BTS*2) - 1] pck_pload,

    interface_SPI if_spi
);

    interface_SPI_Slave_overhead if_spi_sl_oh();
	always_comb begin
		if_spi_sl_oh.if_spi.clk = if_spi.clk;
		if_spi_sl_oh.if_spi.mosi = if_spi.mosi;
		if_spi_sl_oh.if_spi.cs_n = if_spi.cs_n;
	end

    SPI_slave_overhead #(
		.front_detectors_is_fast(0) // для сведения слаков
    ) o_SPI_slave_overhead (
        .clk(clk),
        .if_spi_sl_oh(if_spi_sl_oh)
    );

    parser1 #(
        .WD_TIMEOUT(`TIME_S_TO_TICK(1/100)), // пауза между словами 1/100 секунды
        .BYTE_PER_PACKET(BYTE_PER_PACKET),
        .ENABLE_WD(1)
    ) obj_parser1 (
        .clk(clk),
        .word_in(if_spi_sl_oh.Byte_from_master),
        .ndl_word_in(if_spi_sl_oh.ndl_Byte_from_master),
        .pck_pload(pck_pload),
        .ndl_pck_vld(ndl_pck_vld)
    );

endmodule

`endif //SPIPACKPARSER