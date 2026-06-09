`ifndef _SPI_Master_overhead_
`define _SPI_Master_overhead_

`include "interface_SPI_Master_overhead.svh"
`include "../SPI_Master_With_Single_CS/SPI_Master_With_Single_CS.sv"

module SPI_Master_overhead #( parameter
    SPI_clk_same_as_clk = 0,
    CLKS_PER_HALF_BIT = 1,
    MODE = 0
)(
    input clk,
    interface_SPI_Master_overhead if_SPI_Master_oh // overhead
);
    SPI_Master_With_Single_CS #(
        .SPI_clk_same_as_clk(SPI_clk_same_as_clk),
        .CLKS_PER_HALF_BIT(CLKS_PER_HALF_BIT),//NS_WAIT/50/NS_PER_TICK), // 100 MHz clk, CLKS_PER_HALF_BIT = 2
        .MODE(MODE),
        // create o_SPI_CLK of 25 MHz.  Must be >= 2
        // деление входной частоты на o_SPI_CLK = clk/(CLKS_PER_HALF_BIT*2)
        .MAX_BYTES_PER_CS(1050) // amount of bytes per CS
    ) o_SPI_Master_With_Single_CS(
        .clk    (clk),       // FPGA Clock

        .i_TX_Count (if_SPI_Master_oh.num_bytes_to_slave),      // # bytes per CS low // колво байт, которое CS = 0

        .Byte_to_slave  (if_SPI_Master_oh.Byte_to_slave),       // Byte to transmit on MOSI
        .ndl_Byte_to_slave    (if_SPI_Master_oh.ndl_Byte_to_slave),         // Data Valid Pulse with Byte_to_slave (по игле начало передачи)
        .o_TX_Ready (if_SPI_Master_oh.SPI_free),      // Transmit Ready for next byte (while == 1 - машина свободна)

        .Byte_from_slave  (if_SPI_Master_oh.Byte_from_slave),   // Byte received on MISO (принятый байт - нужно положить в RAM)

        .o_SPI_Clk  (if_SPI_Master_oh.if_spi.clk),
        .i_SPI_MISO (if_SPI_Master_oh.if_spi.miso),
        .o_SPI_MOSI (if_SPI_Master_oh.if_spi.mosi),
        .o_SPI_CS_n (if_SPI_Master_oh.if_spi.cs_n)
    );
endmodule

`endif // _SPI_Master_overhead_