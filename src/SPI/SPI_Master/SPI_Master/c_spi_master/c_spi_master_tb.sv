`include "c_spi_master.sv"
`include "../../../interface_SPI.svh"
`include "../../../../machines/machine_header.sv"

module c_spi_master_tb ();
    reg clk = 0; always #1 clk <= ~clk;

	interface_SPI #() if_spi();

	interface_clk if_clk(clk);
	
	// c_spi_master spi;
    // c_spi_master spi = new(if_spi, if_clk, /*half_period_cycles=*/2);
    c_spi_master spi = new(if_spi, if_clk, 1);


    uint8_t      tx_data[];
    uint8_t      rx_data[];
    int          i;


initial begin
	repeat(5) @(posedge clk);
    // spi = new(if_spi, if_clk, /*half_period_cycles=*/2);

    // Пример: одна транзакция
    spi.start_transaction();

    // Отправить один байт
    // spi.send_byte(8'h9A);
    spi.send_byte(8'b1001_1010);
    spi.end_transaction();


    // Отправить массив байт
    tx_data = new[3];
    tx_data = '{8'h11, 8'h22, 8'h33};

    spi.start_transaction();

    spi.send_bytes(tx_data);
    spi.end_transaction();


    spi.start_transaction();

    // Вычитать 4 байта со слейва (посылая dummy=0x00)
    spi.read_bytes(rx_data, 2, 8'h00);

    spi.end_transaction();

    // посмотреть, что прочитали
    for (i = 0; i < rx_data.size(); i++)
        $display("RX[%0d] = 0x%02h", i, rx_data[i]);
end

endmodule
