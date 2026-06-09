`ifndef C_SPI_MASTER_SV
`define C_SPI_MASTER_SV

`include "../../../../machines/machine_header.sv"
`include "../../../interface_SPI.svh"

class c_spi_master;

    virtual interface_SPI vspi;
    virtual interface_clk vclk;

    int half_period_cycles;

    // --- SPI mode: CPOL/CPHA ---
    logic cpol = 0;
    logic cpha = 0;

    function new(
        virtual interface_SPI   vspi,
        virtual interface_clk   vclk,
        int                     half_period_cycles = 2,
        logic                   cpol = 0,
        logic                   cpha = 1
    );
        this.vspi               = vspi;
        this.vclk               = vclk;
        this.half_period_cycles = half_period_cycles;
        this.cpol               = cpol;
        this.cpha               = cpha;

        // init lines
        this.vspi.cs_n = 1;
        this.vspi.clk  = this.cpol; // idle = CPOL
        this.vspi.mosi = 0;
    endfunction

    // Удобный сеттер режима (если захочешь менять на лету)
    task automatic set_mode(input logic cpol, input logic cpha);
        this.cpol = cpol;
        this.cpha = cpha;
        vspi.clk  = this.cpol;
    endtask

    task automatic wait_half_period();
        // int i;
        // for (i = 0; i < half_period_cycles; i++)
            // @(posedge vclk.clk);

        repeat(half_period_cycles)@(posedge vclk.clk);
    endtask

    // helper: переключить SCLK на "active" уровень (противоположный idle)
    function automatic logic active_level();
        return ~cpol;
    endfunction

    task automatic start_transaction();
        // держим idle
        vspi.clk  = cpol;
        vspi.mosi = 0;

        @(posedge vclk.clk);
        vspi.cs_n = 0;
        @(posedge vclk.clk);
    endtask

    task automatic end_transaction();
        @(posedge vclk.clk);
        vspi.cs_n = 1;
        vspi.clk  = cpol;
        vspi.mosi = 0;
    endtask

    // transfer 1 byte full-duplex, MSB first
    task automatic transfer_byte(
        input  uint8_t tx,
        output uint8_t rx
    );
        int bit_idx;
        rx = '0;

        // гарантируем старт с idle
        vspi.clk = cpol;

        for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin

            if (cpha == 0) begin
                // CPHA=0:
                // - данные должны быть валидны ДО первого активного фронта
                // - семплинг на первом активном фронте

                // 1) idle half: выставляем MOSI
                vspi.clk  = cpol;
                vspi.mosi = tx[bit_idx];
                wait_half_period();

                // 2) active edge/half: семплим MISO
                vspi.clk = active_level();
                rx[bit_idx] = vspi.miso;
                wait_half_period();

                // возвращаем в idle
                vspi.clk = cpol;
            end
            else begin
                // CPHA=1:
                // - первый активный фронт "сдвигает", на нём данные меняются
                // - семплинг на втором фронте

                // 1) active half: выставляем MOSI (после первого фронта)
                vspi.clk = active_level();
                vspi.mosi = tx[bit_idx];
                wait_half_period();

                // 2) idle half: семплим MISO (на втором фронте)
                vspi.clk = cpol;
                rx[bit_idx] = vspi.miso;
                wait_half_period();
            end
        end

        // в конце — idle
        vspi.clk = cpol;
    endtask

    task automatic send_byte(input uint8_t tx);
        uint8_t dummy_rx;
        transfer_byte(tx, dummy_rx);
    endtask

    task automatic send_bytes(input uint8_t data[]);
        int i;
        for (i = 0; i < data.size(); i++)
            send_byte(data[i]);
    endtask

    task automatic read_bytes(
        output uint8_t rx_data[],
        input  int     len,
        input  uint8_t dummy_byte = 8'h00
    );
        int i;
        rx_data = new[len];
        for (i = 0; i < len; i++)
            transfer_byte(dummy_byte, rx_data[i]);
    endtask

endclass : c_spi_master

`endif // C_SPI_MASTER_SV
