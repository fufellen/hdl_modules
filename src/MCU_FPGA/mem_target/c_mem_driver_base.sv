`ifndef _c_mem_driver_base_
`define _c_mem_driver_base_
`include "../../machines/machine_header.sv"

/*
	Реализация протокола взаимодействия между МК и ПЛИС,
	без конкретной привязки к интерфейсу передачи данных
	только формирование пакетов записи/чтения
*/
virtual class c_mem_driver_base;

    // чисто виртуальный метод — обязан быть реализован в наследниках
    pure virtual task send_byte(uint8_t b);
    pure virtual task start_transaction();
    pure virtual task end_transaction();

    // общая реализация: отправка u32 LE
    task send_u32_le(uint32_t val);
        send_byte(val[7:0]);
        send_byte(val[15:8]);
        send_byte(val[23:16]);
        send_byte(val[31:24]);
    endtask

    task send_dummy_crc();
        send_byte(8'h00);
        send_byte(8'h00);
        send_byte(8'h00);
        send_byte(8'h00);
    endtask

    task get_crc();
        send_byte(0);
        send_byte(0);
        send_byte(0);
        send_byte(0);
    endtask

    task get_magic();
        send_byte(0);
        send_byte(0);
        send_byte(0);
    endtask

    task get_err_code();
        send_byte(0);
    endtask

    // high-level: пакет записи. RTL mem_target принимает фиксированные 16 байт данных;
    // если пользователь передал меньше, остаток добивается нулями.
    task send_write_packet(
        input uint32_t addr,
        input uint32_t len,
        input uint8_t         data_bytes[]
    );
        int i;
        start_transaction();

        $display("\n--- WRITE packet: addr=0x%08h, len=%0d ---", addr, len);
        send_byte(1);  // RW=1
        send_u32_le(addr); // отправка слова адреса

        for (i = 0; i < 16; i++) begin
            if (i < len)
                send_byte(data_bytes[i]);
            else
                send_byte(8'h00);
        end

        send_dummy_crc();
        get_magic();
        get_err_code();

        end_transaction();

    endtask

    // high-level: пакет чтения
    task send_read_packet(
        input uint32_t addr,
        input uint32_t len
    );
        int i;
        start_transaction();

        $display("\n--- READ packet: addr=0x%08h, len=%0d ---", addr, len);
        send_byte(0);  // RW=0
        send_u32_le(addr);

        for (i = 0; i < len; i++)
            send_byte(0);  // dummy для данных

        get_crc();
        get_magic();
        get_err_code();

        end_transaction();

    endtask
endclass

`endif // _c_mem_driver_base_
