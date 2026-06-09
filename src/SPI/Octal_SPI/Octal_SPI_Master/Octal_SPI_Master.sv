/*
    отправка одного байта по фронту тактового сигнала
    - нет реализации SS
*/

`include "../../../machines/machine_header.sv"
`include "../../../front_detector/front_detector.sv"

module Octal_SPI_Master #(
    parameter CLKS_PER_HALF_BIT = 2
)(
    input        clk,       // FPGA Clock // тактирование модуля
    input uint8_t Byte_to_slave,        // Byte to transmit on MOSI // байт на передачу
    input         ndl_Byte_to_slave,          // Data Valid Pulse with Byte_to_slave // игла на передачу
    output logic free,       // Transmit Ready for next byte

    output reg ndl_Byte_from_slave = 0,     // Data Valid pulse (1 clock cycle)
    output uint8_t Byte_from_slave = 0,   // Byte received on MISO

    output logic o_SPI_Clk = 0,
    input i_SPI_MISO,
    output logic o_SPI_MOSI = 0
);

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
    o_SPI_Clk <= r_SPI_Clk;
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
// Works with both CPHA=0 and CPHA=1
always @(posedge clk) begin
    if (free)
        r_TX_Bit_Count <= 7;
    else
        if (r_TX_DV) begin
        // if (ndl_Byte_to_slave) begin
            o_SPI_MOSI     <= r_TX_Byte[7];
            r_TX_Bit_Count <= 6;
        end
        else
            if (ndl_SPI_Clk_backfront) begin
                r_TX_Bit_Count <= r_TX_Bit_Count - 1;
                o_SPI_MOSI     <= r_TX_Byte[r_TX_Bit_Count];
            end
end


// Purpose: Read in MISO data.
always @(posedge clk) begin
    ndl_Byte_from_slave   <= 0;

    if (free) // Check if ready is high, if so reset bit count to default
        r_RX_Bit_Count <= 7;
    else 
        if (ndl_SPI_Clk_front) begin
            Byte_from_slave[r_RX_Bit_Count] <= i_SPI_MISO;  // Sample data
            r_RX_Bit_Count <= r_RX_Bit_Count - 1;

            if (!r_RX_Bit_Count)
                ndl_Byte_from_slave   <= 1;   // Byte done, pulse Data Valid
        end
end



endmodule // SPI_Master
