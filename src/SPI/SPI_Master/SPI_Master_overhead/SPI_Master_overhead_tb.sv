`include "SPI_Master_overhead.sv"
`include "../SPI_Master_overhead/interface_SPI_Master_overhead.svh"

module SPI_Master_overhead_tb ();
	reg clk = 0; always #1 clk <= ~clk;

    interface_SPI_Master_overhead if_spi_m_oh();

    SPI_Master_overhead o_SPI_Master_overhead_0(
        .clk(clk),
        .if_SPI_Master_oh(if_spi_m_oh)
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

    string text = "hello_world";
    initial begin
        repeat(5) @(posedge clk);

        // Test single byte
        // SendSingleByte(1);
        // SendSingleByte(8'b10000000);

        if_spi_m_oh.num_bytes_to_slave <= $size(text);
        foreach (text[i]) begin
            SendSingleByte(text[i]);
            $display(i);
            $display("%s", text[i]);
        end
    end


    // initial begin
    //     if_spi_m_oh.ndl_Byte_to_slave = 0;
    //     if_spi_m_oh.Byte_to_slave = 0;


    //     repeat(5)@(posedge clk);

    //     if_spi_m_oh.num_bytes_to_slave <= 2;
    //     SendSingleByte(8'hCD);
    //     SendSingleByte(8'hAA);

    // end


endmodule // SPI_Slave
