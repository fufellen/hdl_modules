`include "../../../machines/machine_header.sv"
`include "../mem_byte_if.sv"
`include "mem_target.sv"
`include "../c_mem_driver_base.sv"
`include "../c_direct_bus_driver.sv"
`include "../c_mem_client.sv"

module mem_target_tb;

    reg clk = 0; always #1 clk <= ~clk;

    mem_byte_if mb_if (clk);

    localparam int MEM_BYTES = 4096;

    mem_target #(
        .MEM_BYTES(MEM_BYTES)
    ) dut (
        .clk              (clk),
        .data_in_vld_stb  (mb_if.data_in_vld_stb),
        .data_in          (mb_if.data_in),

        .start_transaction_stb(mb_if.start_transaction_stb),
        .end_transaction_stb(mb_if.end_transaction_stb),

        .data_out_vld_stb (mb_if.data_out_vld_stb),
        .data_out         (mb_if.data_out)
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
        c_direct_bus_driver drv = new(mb_if);
        c_mem_client       mem = new(drv);
        

        repeat (5) @(posedge clk);


        // тестовые данные
        // data = new[10];
        data = new[16];
        data = '{8'h11, 8'h22, 8'h33, 8'h44, 8'h55, 8'h66, 8'h77, 8'h88, 
                8'h99, 8'hAA, 8'hBB, 8'hCC, 8'hDD, 8'hEE, 8'hFF, 8'h11};

        byte_to_read = 16;
        addr = 2;
        // addr = 1080;
        // WRITE
        mem.write(addr, data);

        repeat (20) @(posedge clk);

        // // подготовим буфер под чтение
        // // read_data    = new[4];
        // read_data    = new[20];
        // out_byte_cnt = 0;

        // // READ
        // mem.read(addr, byte_to_read);

        // wait (out_byte_cnt >= byte_to_read);

        // // Проверка
        // $display("\n--- CHECK: сравнение записанных и прочитанных данных ---");
        // // $display ("read_data: %p \n", read_data);
        // $display ("read_data:");
        // foreach (read_data[i]) begin
        // //      str = $sformatf("expected_ix: %0.0f", expected_ix);
        // // str = {str, "\t\t"};
        //     $write("%h",read_data[i]);
        // end
        // $write ("\n");


        // for (i = 0; i < byte_to_read; i++) begin
        //     if (read_data[i] !== data[i])
        //         $error("Mismatch at index %0d: wrote 0x%02h, read 0x%02h", i, data[i], read_data[i]);
        //     else
        //         $display("data vld[%0d]: 0x%02h == 0x%02h", i, data[i], read_data[i]);
        // end
        // $display("--- CHECK DONE ---\n");

        // // #20 $finish;
    end

    always begin
        @(posedge mb_if.data_in_vld_stb);
        $write("%h_", mb_if.data_in);
    end

endmodule
