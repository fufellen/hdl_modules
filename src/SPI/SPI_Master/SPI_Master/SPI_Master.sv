/*
    отправка одного байта в одно время по битам
    модуль используется как составная часть контроллера SPI:
    - нет реализации SS
*/
`include "../../../machines/machine_header.sv"

module SPI_Master #(
    parameter CLKS_PER_HALF_BIT = 2,
    parameter SPI_clk_same_as_clk = 0,
    parameter MODE = 0 // 0: Mode 0 (sample on rising, shift on falling), 1: Mode 1 (shift on rising, sample on falling)
)(
    // Control/Data Signals,
    // провода для "запитки" модуля
    input        clk,       // FPGA Clock // тактирование модуля

    // TX (MOSI) Signals
    // провода для ввода данных
    input uint8_t  Byte_to_slave,        // Byte to transmit on MOSI // байт на передачу
    input        ndl_Byte_to_slave,          // Data Valid Pulse with Byte_to_slave // игла на передачу
    output logic   free = 1,       // Transmit Ready for next byte

    // RX (MISO) Signals
    // провода для сьема полученных данных
    output reg       ndl_Byte_from_slave = 0,     // Data Valid pulse (1 clock cycle)
    output uint8_t Byte_from_slave = 0,   // Byte received on MISO

    // SPI Interface
    // провода на вывод к SLAVE
    output logic spi_clk,
    input      miso,
    output logic mosi = 0
);

generate
    if(SPI_clk_same_as_clk) begin
        uint8_t r_TX_Byte = 0;
        reg [2:0] r_TX_Bit_Count = 7; // send MSb first;

        always @(posedge clk) begin

            if(r_TX_Bit_Count < 7) begin
                r_TX_Bit_Count <= r_TX_Bit_Count - 1;
                mosi <= r_TX_Byte[r_TX_Bit_Count];
            end
            else
                free <= 1;
            
            if(ndl_Byte_to_slave) begin
                r_TX_Byte <= Byte_to_slave;
                mosi <= Byte_to_slave[7];

                r_TX_Bit_Count <= 6;
                free <= 0;
            end
        end

        assign spi_clk = clk && !free;
    end

    else begin
        reg [$clog2(CLKS_PER_HALF_BIT*2)-1:0] r_SPI_Clk_Count = 0;
        reg r_SPI_Clk = 0;
        reg [4:0] r_SPI_Clk_Edges = 0;
        reg ndl_SPI_Clk_front = 0;
        reg ndl_SPI_Clk_backfront = 0;

        uint8_t r_TX_Byte = 0;

        reg [2:0] r_RX_Bit_Count = 7;
        reg [2:0] r_TX_Bit_Count = 7; // send MSb first;

        // Purpose: Generate SPI Clock correct number of times when DV pulse comes
        always @(posedge clk) begin
            ndl_SPI_Clk_front  <= 0;
            ndl_SPI_Clk_backfront <= 0;

            if (ndl_Byte_to_slave) begin
                free      <= 0;
                r_SPI_Clk_Edges <= 16;  // Total # edges in one byte ALWAYS 16
            end
            else
                if (r_SPI_Clk_Edges > 0) begin
                    free <= 0;

                    if (r_SPI_Clk_Count == CLKS_PER_HALF_BIT*2 - 1 ) begin //1
                        r_SPI_Clk_Edges <= r_SPI_Clk_Edges - 1;

                        ndl_SPI_Clk_backfront <= 1;
                        r_SPI_Clk_Count <= 0;
                        r_SPI_Clk       <= ~r_SPI_Clk;
                    end
                    else
                        if (r_SPI_Clk_Count == CLKS_PER_HALF_BIT-1) begin
                            r_SPI_Clk_Edges <= r_SPI_Clk_Edges - 1;

                            ndl_SPI_Clk_front  <= 1;
                            r_SPI_Clk_Count <= r_SPI_Clk_Count + 1;
                            r_SPI_Clk       <= ~r_SPI_Clk;
                        end
                    else
                        r_SPI_Clk_Count <= r_SPI_Clk_Count + 1;
                end
                else
                    free <= 1;
        end

        // Purpose: Add clock delay to signals for alignment.
        always @(posedge clk) begin
            spi_clk <= r_SPI_Clk;
        end

        reg r_TX_DV = 0;
        // Purpose: Register Byte_to_slave when Data Valid is pulsed.
        // Keeps local storage of byte in case higher level module changes the data
        always @(posedge clk) begin
            r_TX_DV <= ndl_Byte_to_slave; // 1 clock cycle delay

            if (ndl_Byte_to_slave)
                r_TX_Byte <= Byte_to_slave;
        end

        // Purpose: Generate MOSI data
        always @(posedge clk) begin
            if (free)
                r_TX_Bit_Count <= 7;
            else if (MODE == 0) begin
                if (r_TX_DV) begin
                    mosi     <= r_TX_Byte[7];
                    r_TX_Bit_Count <= 6;
                end
                else if (ndl_SPI_Clk_backfront) begin
                    r_TX_Bit_Count <= r_TX_Bit_Count - 1;
                    mosi     <= r_TX_Byte[r_TX_Bit_Count];
                end
            end
            else begin // MODE == 1
                if (ndl_SPI_Clk_front) begin
                    mosi     <= r_TX_Byte[r_TX_Bit_Count];
                    r_TX_Bit_Count <= r_TX_Bit_Count - 1;
                end
            end
        end

        // Purpose: Read in MISO data.
        always @(posedge clk) begin
            ndl_Byte_from_slave   <= 0;

            if (free)
                r_RX_Bit_Count <= 7;
            else 
                if ((MODE == 0) ? ndl_SPI_Clk_front : ndl_SPI_Clk_backfront) begin
                    Byte_from_slave[r_RX_Bit_Count] <= miso;
                    r_RX_Bit_Count <= r_RX_Bit_Count - 1;

                    if (!r_RX_Bit_Count)
                        ndl_Byte_from_slave   <= 1;
                end
        end
    end

endgenerate

endmodule // SPI_Master
