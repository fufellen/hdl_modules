`include "../../SPI_Master/SPI_Master/c_spi_master/c_spi_master.sv"
// C:\workspace\verilog\src\SPI\SPI_Master\SPI_Master\c_spi_master\c_spi_master.sv
// C:\workspace\verilog\src\SPI\SPI_Slave\c_spi_slave\c_spi_slave_tb.sv

`include "c_spi_slave.sv"
`include "../../interface_SPI.svh"
`include "../../../machines/machine_header.sv"

module c_spi_slave_tb ();
    reg clk = 0; always #1 clk <= ~clk;

    interface_SPI #() if_spi();
    interface_clk if_clk(clk);

    // Master + Slave на одном SPI интерфейсе
    c_spi_master spi_m = new(if_spi, if_clk, 1, 0, 1);
    c_spi_slave  spi_s = new(if_spi, if_clk, 0, 1); // CPOL=0, CPHA=1

    uint8_t tx_data[];
    uint8_t rx_data[];
    int     i;
    uint8_t resp3[];

    uint8_t tx_data_lcl;

    initial begin
        // запустить slave в фоне
        fork
            spi_s.run();
        join_none

        repeat(5) @(posedge clk);

        // --- 1) Slave отдаёт 1 байт, master его читает на dummy ---
        spi_s.push_tx_byte(8'hA5);

        spi_m.start_transaction();
            // spi_m.read_bytes(rx_data, 1, 8'h00);
            spi_m.read_bytes(rx_data, 1, 8'h55);
        spi_m.end_transaction();

        $display("MASTER READ (1B): 0x%02h", rx_data[0]);

        // показать что принял slave за эту транзакцию (dummy от мастера)
        while (spi_s.pop_rx_byte(tx_data_lcl)) begin
            $display("SLAVE RX (from master dummy): 0x%02h", tx_data_lcl);
        end


        // // --- 2) Master шлёт 3 байта, slave параллельно отдаёт 3 байта ---
        // // uint8_t resp3[] = '{8'h10, 8'h20, 8'h30};
        // resp3 = new[3];
        // resp3 = '{8'h10, 8'h20, 8'h30};
        // spi_s.push_tx_bytes(resp3);

        // tx_data = new[3];
        // tx_data = '{8'h11, 8'h22, 8'h33};

        // spi_m.start_transaction();
        // for (i = 0; i < tx_data.size(); i++) begin
        //     uint8_t rxb;
        //     spi_m.transfer_byte(tx_data[i], rxb);
        //     $display("MASTER TX=0x%02h  RX=0x%02h", tx_data[i], rxb);
        // end
        // spi_m.end_transaction();

        // // показать что принял slave
        // i = 0;
        // begin
        //     uint8_t b;
        //     while (spi_s.pop_rx_byte(b)) begin
        //         $display("SLAVE RX[%0d] = 0x%02h", i, b);
        //         i++;
        //     end
        // end


        // // --- 3) Master делает "read 2 bytes", slave заранее кладёт 2 байта ---
        // spi_s.push_tx_bytes('{8'hDE, 8'hAD});

        // spi_m.start_transaction();
        // spi_m.read_bytes(rx_data, 2, 8'h00);
        // spi_m.end_transaction();

        // for (i = 0; i < rx_data.size(); i++)
        //     $display("MASTER READ2 RX[%0d] = 0x%02h", i, rx_data[i]);

        // // что принял slave (два dummy)
        // i = 0;
        // begin
        //     uint8_t b;
        //     while (spi_s.pop_rx_byte(b)) begin
        //         $display("SLAVE RX(dummy)[%0d] = 0x%02h", i, b);
        //         i++;
        //     end
        // end

    end

endmodule
