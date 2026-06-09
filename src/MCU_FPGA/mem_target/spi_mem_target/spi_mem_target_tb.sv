`include "../../../machines/machine_header.sv"
`include "../mem_byte_if.sv"
`include "spi_mem_target.sv"
`include "../c_mem_driver_base.sv"
`include "../c_direct_bus_driver.sv"
`include "../c_mem_client.sv"
`include "../../../SPI/interface_SPI.svh"
`include "../c_direct_bus_driver_spi.sv"

module spi_mem_target_tb;

    reg clk = 0; always #1 clk <= ~clk;

    mem_byte_if mb_if (clk);

    localparam int MEM_BYTES = 4096;

	interface_SPI if_spi();

	interface_clk if_clk(clk);

    logic data_and_addr_vld_stb;
    uint8_t mem [0:MEM_BYTES-1];
    logic dv_stb;
    uint8_t [0 : 16-1] data_16b;
    uint32_t addr_u32;

    spi_mem_target #(
        .MEM_BYTES(MEM_BYTES)
    ) obj_spi_mem_target (
        .clk(clk),
        .mem(mem),
        .dv_stb(dv_stb),
        .data_and_addr_vld_stb(data_and_addr_vld_stb),
        .data_16b(data_16b),
        .addr_u32(addr_u32),
        .if_spi(if_spi)
    );

    // --- данные и счётчик ---
    uint8_t   data[];        // что пишем
    uint8_t   read_data[];   // что прочитали
    int    out_byte_cnt;  // номер байта ответа

    // Монитор ответов от DUT
    always @(posedge clk) begin
        if (mb_if.data_out_vld_stb) begin
            $display("[%0t] TX byte = 0x%02h", $time, mb_if.data_out);

            if (out_byte_cnt < read_data.size())
                read_data[out_byte_cnt] = mb_if.data_out;

            out_byte_cnt++;
        end
    end

    uint32_t 
        addr = 0,
        byte_to_read = 0;

    initial begin
        int i;
        // создаём драйвер и клиента
        c_direct_bus_driver_spi drv = new(if_spi, if_clk); // реализация способа отправки байт
        c_mem_client mem = new(drv);

        repeat (5) @(posedge clk);

        // тестовые данные
        data = new[4];
        data = '{8'h11, 8'h22, 8'h33, 8'h44};

        byte_to_read = 4;
        addr = 2;
        // WRITE
        mem.write(addr, data);

        repeat (20) @(posedge clk);

        // подготовим буфер под чтение
        read_data    = new[4];
        out_byte_cnt = 0;

        // READ
        mem.read(addr, byte_to_read);

        wait (out_byte_cnt >= byte_to_read);

        // Проверка
        $display("\n--- CHECK: сравнение записанных и прочитанных данных ---");
        for (i = 0; i < byte_to_read; i++) begin
            if (read_data[i] !== data[i])
                $error("Mismatch at index %0d: wrote 0x%02h, read 0x%02h", i, data[i], read_data[i]);
            else
                $display("data vld[%0d]: 0x%02h == 0x%02h", i, data[i], read_data[i]);
        end
        $display("--- CHECK DONE ---\n");

        // #20 $finish;
    end

endmodule
