`include "SPI_Master.sv"

`include "../SPI_Master_overhead/interface_SPI_Master_overhead.svh"
`include "../SPI_Master_With_Single_CS/SPI_Master_With_Single_CS.sv"

module SPI_Master_tb ();
	reg clk = 0; always #1 clk <= ~clk;

    interface_SPI_Master_overhead if_spi_m_oh();

    SPI_Master #(
        .CLKS_PER_HALF_BIT(2)
    ) o_SPI_Master (
        // Control/Data Signals,
        .clk(clk),         // FPGA Clock

        .Byte_to_slave(if_spi_m_oh.Byte_to_slave),         // Byte to transmit
        .ndl_Byte_to_slave(if_spi_m_oh.ndl_Byte_to_slave),             // Data Valid Pulse 
        .free(if_spi_m_oh.SPI_free),   // Transmit Ready for Byte

        .ndl_Byte_from_slave(if_spi_m_oh.ndl_Byte_from_slave),       // Data Valid pulse (1 clock cycle)
        .Byte_from_slave(if_spi_m_oh.Byte_from_slave),   // Byte received on MISO

        // SPI Interface
        .spi_clk(if_spi_m_oh.if_spi.clk),
        .miso(if_spi_m_oh.if_spi.miso),
        .mosi(if_spi_m_oh.if_spi.mosi)
    );


    // Sends a single byte from master.
    task automatic SendSingleByte(input [7:0] data);
        @(posedge clk);
        if_spi_m_oh.Byte_to_slave <= data;
        if_spi_m_oh.ndl_Byte_to_slave   <= 1;
        @(posedge clk);
        if_spi_m_oh.ndl_Byte_to_slave <= 0;
        @(posedge if_spi_m_oh.SPI_free);
    endtask // SendSingleByte

  
    initial begin
        repeat(5) @(posedge clk);

        // Test single byte
        SendSingleByte(1);
        SendSingleByte(8'b10000000);
    end

endmodule // SPI_Slave
