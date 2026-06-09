`ifndef _c_direct_bus_driver_spi_
`define _c_direct_bus_driver_spi_

`include "c_mem_driver_base.sv"
`include "../../machines/machine_header.sv"
`include "../../SPI/interface_SPI.svh"
`include "../../SPI/SPI_Master/SPI_Master/c_spi_master/c_spi_master.sv"
/*
	реализует виртуальный "метод" отправки байта родительского класса
	// аналогично можно реализовать c_spi_bus_driver extends c_mem_driver_base для отправки байт уже по SPI
*/
class c_direct_bus_driver_spi extends c_mem_driver_base;
    c_spi_master spi_master;

    virtual interface_clk vclk;
    function new(
        virtual interface_SPI vspi,
        virtual interface_clk vclk
    );
        // spi_master = new(vspi, vclk, 2);
        // this.vclk = vclk;
        this.vclk = vclk;
        spi_master = new(vspi, vclk, 1);
        // spi_master = new(vspi, vclk, 0);
    endfunction

    virtual task start_transaction();
        spi_master.start_transaction();
    endtask

    virtual task end_transaction();
        spi_master.end_transaction();
    endtask

    virtual task send_byte(uint8_t b);
        repeat(5) @(posedge vclk.clk); // пауза перед отправкой байта
        spi_master.send_byte(b);
    endtask
endclass

`endif //_c_direct_bus_driver_spi_