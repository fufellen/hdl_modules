`ifndef _mem_target_
`define _mem_target_

`include "../../../machines/machine_header.sv"  // тут mStates, uint8_t, uint32_t и т.д.

/*
    spi_mem_target — логический протокол поверх байтового интерфейса.

    Интерфейс (ровно под твой _tb):

        input  clk
        input  data_in_vld_stb
        input  uint8_t  data_in

        output logic    data_out_vld_stb
        output uint8_t  data_out

    Протокол текущей реализации:

    WRITE:
        [0]      : RW = 1
        [1..4]   : addr (uint32_t, LE)
        [5..20]  : 16 байт данных регистра
        [..]     : 4 байта CRC (MCU -> FPGA, пока игнор)
        [..]     : 3 dummy-байта (get_magic) → FPGA выдаёт 0x55, 0xAA, 0x77
        [..]     : 1 dummy-байт (get_err_code) → FPGA выдаёт error_code

    READ:
        [0]      : RW = 0
        [1..4]   : addr (uint32_t, LE)
        [..]     : dummy-байты данных → FPGA отдаёт байты памяти
        [..]     : 4 dummy-байта (get_crc)  → FPGA отдаёт 4 байта CRC (0x00)
        [..]     : 3 dummy-байта (get_magic) → 0x55, 0xAA, 0x77
        [..]     : 1 dummy-байт (get_err_code) → error_code
*/

module mem_target #(
    parameter int MEM_BYTES = 4096
)(
    input  logic   clk,
    input  logic   data_in_vld_stb,
    input  uint8_t data_in,
    input start_transaction_stb,
    input end_transaction_stb,

    output logic   data_out_vld_stb = 0,
    output uint8_t data_out         = 0,
    output uint8_t mem [0:MEM_BYTES-1] = '{default: 0},

    output logic data_and_addr_vld_stb = 0,
    output uint8_t [0 : 16-1] data_16b = 0, // 16-байтная нагрузка записи регистра
    output uint32_t addr_u32            // адрес, по которому будут записаны данные
);
    localparam
        ANS_OK           = 101, // нет ошибок
        ANS_CRC_ERR      = 1,   // нет совпадения контрольной суммы
        ANS_ADDR_INVALID = 2,   // недопустимый адрес
        ANS_WRITE_ERR    = 3;   // попытка записи в переменную только для чтения

    mStates r_SM_Main = s_IDLE;

    // -------------------------
    // Регистры протокола
    // -------------------------
    logic     rw_is_write = 1'b0;
    uint32_t  addr_reg    = '0;
    uint32_t  len_reg     = '0;

    logic [2:0] addr_byte_cnt = '0;   // 0..3
    logic [2:0] len_byte_cnt  = '0;   // 0..3

    uint32_t data_cnt     = '0;       // счётчик данных (read/write)
    logic [1:0] crc_cnt   = '0;       // 0..3 (CRC OUT при read или IN при write)
    logic [1:0] magic_cnt = '0;       // 0..2

    uint8_t error_code = 8'd101;      // 101 — нет ошибок, 2 — недопустимый адрес

    logic send_flg = 0;
    always_ff @(posedge clk) begin
        data_out_vld_stb <= 0;
        data_and_addr_vld_stb <= 0;

        case (r_SM_Main)

            s_IDLE: begin
                if (start_transaction_stb) begin
                    // data_out_vld_stb <= 1;
                    data_out         <= 0;

                    r_SM_Main <= s_STATE_9;
                end
            end

            s_STATE_9: begin
                data_cnt     <= '0;
                crc_cnt      <= '0;
                magic_cnt    <= '0;
                addr_byte_cnt<= '0;
                len_byte_cnt <= '0;
                error_code   <= ANS_OK;   // "нет ошибок" по умолчанию

                if (data_in_vld_stb) begin
                    rw_is_write <= (data_in != 0);  // 1=write, 0=read
                    addr_reg    <= '0;
                    r_SM_Main   <= s_STATE_1;           // принимаем addr
                end
            end

            // --------------------------------
            // s_STATE_1: принимаем addr (4 байта, LE)
            // --------------------------------
            s_STATE_1: begin
                if (data_in_vld_stb) begin
                    addr_reg <= addr_reg | (uint32_t'(data_in) << (8 * addr_byte_cnt));
                    addr_byte_cnt <= addr_byte_cnt + 1;

                    addr_u32 <= {data_in, addr_u32[8 +: 24]}; // LSB

                    if (addr_byte_cnt == 3) begin
                        len_reg      <= '0;
                        len_byte_cnt <= '0;
                        
                        if (rw_is_write)
                            r_SM_Main    <= s_STATE_3;  // записываем данные
                        else
                            r_SM_Main    <= s_STATE_5;  // чтение: отдаём данные на dummy-байты
                    end
                end
            end

            // --------------------------------
            // s_STATE_3: WRITE — принимаем фиксированные 16 байт данных
            // --------------------------------
            s_STATE_3: begin
                if (data_in_vld_stb) begin
                    
                    // для атомарного пакета валидность адреса определяется снаружи
                    data_16b <= {data_16b, data_in}; // MSB (todo или LSB?)
                    // data_16b <= {data_in, data_16b[0 +: 15]}; // LSB

                    if ((addr_reg + data_cnt) < MEM_BYTES 
                    // && error_code == ANS_OK
                    ) 
                    begin
                        mem[addr_reg + data_cnt] <= data_in;
                    end
                    data_cnt <= data_cnt + 1;

                    // if (data_cnt + 1 == len_reg) begin
                    if (data_cnt + 1 == 16) begin
                        // все данные приняты — дальше MCU шлёт 4 байта CRC
                        crc_cnt   <= '0;
                        r_SM_Main <= s_STATE_4;  // принимаем CRC (write)
                    end
                end
            end

            // --------------------------------
            // s_STATE_4: WRITE — принимаем 4 байта CRC от MCU (игнорируем)
            // --------------------------------
            s_STATE_4: begin
                if (data_in_vld_stb) begin
                    crc_cnt <= crc_cnt + 1;
                    if (crc_cnt == 3) begin
                        magic_cnt <= '0;
                        r_SM_Main <= s_STATE_7; // ждём dummy под magic/err
                    end
                end
            end

            // --------------------------------
            // s_STATE_5: READ — MCU шлёт len dummy-байт,
            //                мы на каждый отдаём байт данных
            // --------------------------------
            s_STATE_5: begin
                if(!send_flg) // нужно отправить следующий байт не дожидаясь нового dummy
                    send_flg <= 1;

                if (data_in_vld_stb || !send_flg) begin
                    uint8_t dout;

                    if ((addr_reg + data_cnt) < MEM_BYTES && error_code == ANS_OK)
                        dout = mem[addr_reg + data_cnt];
                    else
                        dout = 0;

                    data_out        <= dout;
                    data_out_vld_stb <= 1;

                    data_cnt <= data_cnt + 1;

                    // if (data_cnt + 1 == len_reg) begin
                    if (data_cnt == len_reg) begin
                        crc_cnt   <= '0;
                        send_flg  <= 0;
                        // data_out <= 0;
                        data_out_vld_stb <= 0;
                        r_SM_Main <= s_STATE_6; // дальше dummy под CRC OUT
                    end
                end
            end

            // --------------------------------
            // s_STATE_6: READ — MCU шлёт 4 dummy-байта (get_crc),
            //                мы на каждый отдаём байт CRC (пока 0x00)
            // --------------------------------
            s_STATE_6: begin

                if (data_in_vld_stb || !send_flg) begin
                    data_out         <= 8'h00;  // заглушка CRC
                    data_out_vld_stb <= 1;

                    crc_cnt <= crc_cnt + 1;
                    if (crc_cnt == 3) begin
                        magic_cnt <= '0;
                        send_flg  <= 0;
                        data_out_vld_stb <= 0;
                        r_SM_Main <= s_STATE_7; // дальше magic
                    end
                end
                
                if(!send_flg) begin
                    send_flg <= 1;
                    crc_cnt <= 0;
                end // нужно отправить следующий байт не дожидаясь нового dummy
            end

            // --------------------------------
            // s_STATE_7: READ/WRITE — MCU шлёт 3 dummy-байта (get_magic),
            //                        мы отдаём 0x55, 0xAA, 0x77
            // --------------------------------
            s_STATE_7: begin
                if(!send_flg) // нужно отправить следующий байт не дожидаясь нового dummy
                    send_flg <= 1;

                if (data_in_vld_stb || !send_flg) begin
                    unique case (magic_cnt)
                        2'd0: data_out <= 8'h55;
                        2'd1: data_out <= 8'hAA;
                        2'd2: data_out <= 8'h77;
                        // default: data_out <= 8'h00;
                    endcase

                    data_out_vld_stb <= 1;

                    magic_cnt <= magic_cnt + 1;
                    if (magic_cnt == 2) begin
                        send_flg <= 0;
                        r_SM_Main <= s_STATE_8; // следующий dummy под err_code
                    end
                end
            end

            // --------------------------------
            // s_STATE_8: READ/WRITE — MCU шлёт 1 dummy-байт (get_err_code),
            //                         мы отдаём error_code
            // --------------------------------
            s_STATE_8: begin
                if (data_in_vld_stb) begin
                    data_out         <= error_code;
                    data_out_vld_stb <= 1;
                    r_SM_Main        <= s_IDLE;

                    data_and_addr_vld_stb <= 1;
                end
            end

            default: begin
                r_SM_Main <= s_IDLE;
            end

        endcase

        // сброс машины состояний, когда начинается транзакция по SPI
        if(end_transaction_stb) r_SM_Main <= s_IDLE; 
    end

endmodule

`endif // _mem_target_
