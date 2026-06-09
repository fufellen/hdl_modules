`ifndef _c_mem_client_
`define _c_mem_client_
`include "c_mem_driver_base.sv"
`include "../../machines/machine_header.sv"

/*
	высокоуровневый класс записи/чтения данных из памяти
	реализует только методы пользовательского интерфейса
	
	содержит абстрактный класс отправки байт (т.е. реализация отправки байт его не интересует)
*/
class c_mem_client;
    c_mem_driver_base drv; // полиморфный драйвер
    uint32_t num_bytes; // сколько ожидаем читать

    function new(c_mem_driver_base drv);
        this.drv = drv;
    endfunction

    // запись массива байт
    task write(
        input uint32_t addr,
        input uint8_t data_bytes[]
    );
        drv.send_write_packet(addr, data_bytes.size(), data_bytes);
    endtask

    // чтение len байт. read_data[$] заполняем снаружи по data_out.
    task read(
        input uint32_t addr,
        input uint32_t len
    );
        num_bytes = len;
        drv.send_read_packet(addr, len);
    endtask
endclass

`endif // _c_mem_client_