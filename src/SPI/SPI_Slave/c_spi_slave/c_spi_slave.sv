`ifndef C_SPI_SLAVE_SV
`define C_SPI_SLAVE_SV

`include "../../../machines/machine_header.sv"
`include "../../interface_SPI.svh"

class c_spi_slave;

    virtual interface_SPI vspi;
    virtual interface_clk vclk;

    // SPI mode
    logic cpol = 0;
    logic cpha = 0;

    // Очереди байтов
    uint8_t tx_q[$];   // что slave отдаст мастеру
    uint8_t rx_q[$];   // что slave принял от мастера

    // внутреннее
    uint8_t  cur_tx;
    uint8_t  cur_rx;
    int      bit_idx;
    bit      running = 0;

    function new(
        virtual interface_SPI vspi,
        virtual interface_clk vclk,
        logic cpol = 0,
        logic cpha = 1
    );
        this.vspi = vspi;
        this.vclk = vclk;
        this.cpol = cpol;
        this.cpha = cpha;

        // init lines (slave обычно не трогает cs_n/clk, но miso обязан)
        this.vspi.miso = 1'b0;
    endfunction

    task automatic set_mode(input logic cpol, input logic cpha);
        this.cpol = cpol;
        this.cpha = cpha;
    endtask

    // --- API: загрузить ответные байты ---
    task automatic push_tx_byte(input uint8_t b);
        tx_q.push_back(b);
    endtask

    task automatic push_tx_bytes(input uint8_t data[]);
        int i;
        for (i = 0; i < data.size(); i++)
            tx_q.push_back(data[i]);
    endtask

    // --- API: забрать принятый байт (если есть) ---
    function automatic bit pop_rx_byte(output uint8_t b);
        if (rx_q.size() == 0) return 0;
        b = rx_q.pop_front();
        return 1;
    endfunction

    function automatic int rx_size();
        return rx_q.size();
    endfunction

    // Взять следующий tx байт (или 0x00 если очередь пустая)
    function automatic uint8_t next_tx();
        uint8_t b;
        if (tx_q.size() != 0) b = tx_q.pop_front();
        else                  b = 8'h00;
        return b;
    endfunction

    // Какие фронты считаем "leading"/"trailing" относительно CPOL
    function automatic bit is_leading_edge();
        // leading = переход от idle(cpol) к ~cpol
        // значит на leading: clk == ~cpol (после события)
        return (vspi.clk === ~cpol);
    endfunction

    // Установить MISO бит (MSB first)
    task automatic drive_miso_bit(input int idx);
        vspi.miso = cur_tx[idx];
    endtask

    // Главный цикл обслуживания: блокирующий, зови его в fork
    task automatic run();
        bit leading;
        running = 1;

        forever begin
            // ждать активирования CS
            @(negedge vspi.cs_n);

            // начать транзакцию
            cur_tx  = next_tx();
            cur_rx  = '0;
            bit_idx = 7;

            // Важно: при CPHA=0 slave должен выставить первый бит ДО первого leading фронта
            if (cpha == 0) begin
                drive_miso_bit(bit_idx);
            end
            else begin
                // CPHA=1: первый ведущий фронт "сдвиговый", можно держать что угодно до него
                vspi.miso = 1'b0;
            end

            // пока CS активен — обслуживаем фронты SCLK
            while (vspi.cs_n == 0) begin
                @ (posedge vspi.clk or negedge vspi.clk or posedge vspi.cs_n);

                if (vspi.cs_n == 1) break;

                // Определяем, какой это фронт относительно CPOL
                // bit leading = is_leading_edge();
                leading = is_leading_edge();

                // Правила:
                // CPHA=0: sample MOSI on leading, change MISO on trailing
                // CPHA=1: change MISO on leading, sample MOSI on trailing
                if (cpha == 0) begin
                    if (leading) begin
                        // sample MOSI
                        cur_rx[bit_idx] = vspi.mosi;
                    end
                    else begin
                        // trailing: подготовить следующий bit на MISO
                        bit_idx--;
                        if (bit_idx < 0) begin
                            rx_q.push_back(cur_rx);
                            cur_rx  = '0;
                            bit_idx = 7;
                            cur_tx  = next_tx();
                        end
                        drive_miso_bit(bit_idx);
                    end
                end
                else begin
                    if (leading) begin
                        // leading: сменить MISO на текущий бит
                        drive_miso_bit(bit_idx);
                    end
                    else begin
                        // trailing: sample MOSI
                        cur_rx[bit_idx] = vspi.mosi;
                        bit_idx--;
                        if (bit_idx < 0) begin
                            rx_q.push_back(cur_rx);
                            cur_rx  = '0;
                            bit_idx = 7;
                            cur_tx  = next_tx();
                            // для CPHA=1 следующий байт начнём выдавать на следующем leading
                        end
                    end
                end
            end

            // CS деактивирован: можно отпустить MISO
            vspi.miso = 1'b0;
        end
    endtask

endclass : c_spi_slave

`endif // C_SPI_SLAVE_SV
