`ifndef _c_direct_bus_driver_
`define _c_direct_bus_driver_

`include "c_mem_driver_base.sv"
`include "../../machines/machine_header.sv"

/*
	реализует виртуальный "метод" отправки байта родительского класса
	// аналогично можно реализовать c_spi_bus_driver extends c_mem_driver_base для отправки байт уже по SPI
*/
class c_direct_bus_driver extends c_mem_driver_base;
    virtual mem_byte_if vif;

    function new(virtual mem_byte_if vif);
        this.vif = vif;
        this.vif.data_in_vld_stb = 0;
        this.vif.start_transaction_stb = 0;
        this.vif.end_transaction_stb = 0;
    endfunction

    virtual task start_transaction();
        @(posedge vif.clk);
        vif.start_transaction_stb = 1;
        @(posedge vif.clk);
        vif.start_transaction_stb = 0;

    endtask

    virtual task end_transaction();
        @(posedge vif.clk);
        vif.end_transaction_stb = 1;
        @(posedge vif.clk);
        vif.end_transaction_stb = 0;
    endtask



    virtual task send_byte(uint8_t b);
        // задержка, как у тебя (можно убрать repeat(8), если не нужен)
        repeat (8) @(posedge vif.clk);
        @(posedge vif.clk);
        vif.data_in         = b;
        vif.data_in_vld_stb = 1;
        @(posedge vif.clk);
        vif.data_in_vld_stb = 0;
    endtask
endclass

`endif //_c_direct_bus_driver_