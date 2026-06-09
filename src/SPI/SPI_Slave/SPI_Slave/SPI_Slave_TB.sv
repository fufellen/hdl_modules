///////////////////////////////////////////////////////////////////////////////
// Description:       Simple test bench for SPI Master and Slave modules
///////////////////////////////////////////////////////////////////////////////

`include "../../SPI_Master/SPI_Master/c_spi_master/c_spi_master.sv"
`include "../../../machines/machine_header.sv"
`include "SPI_Slave.sv"
`include "../c_spi_slave/c_spi_slave.sv"

module SPI_Slave_tb ();

    reg clk = 0; always #1 clk <= ~clk;

	interface_SPI #() if_spi();
	interface_clk if_clk(clk);
	
    c_spi_master spi = new(if_spi, if_clk, /*half_period_cycles=*/ 10, /*cpol*/ 0, /*cpha*/ 1);

    c_spi_slave  spi_s = new(if_spi, if_clk, 0, 1); // CPOL=0, CPHA=1


    uint8_t      tx_data[];
    uint8_t      rx_data[];
    int          i;

    uint8_t tx_data_lcl;

    initial begin
        // запустить slave в фоне
        // fork
        //     spi_s.run();
        // join_none

        repeat(5) @(posedge clk);

        spi.start_transaction();
            // spi.send_byte(8'h9A);
            // spi.send_byte(8'b1001_1010); // Отправить один байт
            // spi.send_byte(8'b0000_0101); // Отправить один байт
            spi.send_byte(8'b0100_0100); // Отправить один байт
            // spi.send_byte(1); // Отправить один байт
            repeat(20) @(posedge clk);

            spi.send_byte(0); // Отправить один байт

        spi.end_transaction();



        // показать что принял slave за эту транзакцию (dummy от мастера)
        while (spi_s.pop_rx_byte(tx_data_lcl)) begin
            $display("SLAVE RX SOFT (from master): 0x%02h", tx_data_lcl);
        end


        // // Отправить массив байт
        // tx_data = new[3];
        // tx_data = '{8'h11, 8'h22, 8'h33};

        // spi.start_transaction();
        //     spi.send_bytes(tx_data);
        // spi.end_transaction();

        // spi.start_transaction();
        //     // Вычитать 4 байта со слейва (посылая dummy=0x00)
        //     spi.read_bytes(rx_data, 2, 8'h00);
        // spi.end_transaction();

        // // посмотреть, что прочитали
        // for (i = 0; i < rx_data.size(); i++)
        //     $display("RX[%0d] = 0x%02h", i, rx_data[i]);
    end



    logic ndl_Byte_from_master, ndl_Byte_to_master;
    uint8_t Byte_from_master, Byte_to_master;

    always begin
        @(posedge ndl_Byte_from_master);
        $display("SLAVE RX HARD (from master): 0x%02h", Byte_from_master);
    end

    assign Byte_to_master = Byte_from_master;
    assign ndl_Byte_to_master = ndl_Byte_from_master;

    SPI_Slave #(
    ) o_SPI_Slave (
        .clk(clk),

        .ndl_Byte_from_master(ndl_Byte_from_master),
        .Byte_from_master(Byte_from_master),
        .ndl_Byte_to_master(ndl_Byte_to_master),
        // .Byte_to_master(Byte_to_master),
        .Byte_to_master(8'b0000_0100),
        // .Byte_to_master(8'b0000_0010),
        // .Byte_to_master(8'b1000_0000),

        .spi_clk(if_spi.clk),
        .miso(if_spi.miso),
        .mosi(if_spi.mosi),
        .cs_n(if_spi.cs_n)
    );

endmodule // SPI_Slave



