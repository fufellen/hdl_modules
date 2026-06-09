`ifndef _SPI_slave_overhead_
`define _SPI_slave_overhead_

`include "../interface_SPI_Slave_overhead.svh"
`include "../../SPI_Slave/SPI_Slave.sv"

module SPI_slave_overhead #( parameter
    front_detectors_is_fast = 1,
    SPI_MODE = 1
) (
    input clk,
    interface_SPI_Slave_overhead if_spi_sl_oh
);

    SPI_Slave #(
        .front_detectors_is_fast(front_detectors_is_fast),
        .SPI_MODE(SPI_MODE)
    ) o_SPI_Slave (
        .clk(clk),
        .ndl_Byte_from_master(if_spi_sl_oh.ndl_Byte_from_master),
        .Byte_from_master(if_spi_sl_oh.Byte_from_master),

        .ndl_Byte_to_master(if_spi_sl_oh.ndl_Byte_to_master),
        .Byte_to_master(if_spi_sl_oh.Byte_to_master),

        .spi_clk(if_spi_sl_oh.if_spi.clk),
        .miso(if_spi_sl_oh.if_spi.miso),
        .mosi(if_spi_sl_oh.if_spi.mosi),
        .cs_n(if_spi_sl_oh.if_spi.cs_n)
    );

endmodule

`endif // _SPI_slave_overhead_