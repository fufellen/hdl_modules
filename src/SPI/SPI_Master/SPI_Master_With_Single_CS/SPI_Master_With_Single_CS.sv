///////////////////////////////////////////////////////////////////////////////
// Description: SPI (Serial Peripheral Interface) Master
//              With single chip-select (AKA Slave Select) capability
//
//              Supports arbitrary length byte transfers.
// 
//              Instantiates a SPI Master and adds single CS.
//              If multiple CS signals are needed, will need to use different
//              module, OR multiplex the CS from this at a higher level.
//
// Note:        clk must be at least 2x faster than i_SPI_Clk
//
// Parameters:  SPI_MODE, can be 0, 1, 2, or 3.  See above.
//              Can be configured in one of 4 modes:
//              Mode | Clock Polarity (CPOL/CKP) | Clock Phase (CPHA)
//               0   |             0             |        0
//               1   |             0             |        1
//               2   |             1             |        0
//               3   |             1             |        1
//
//              CLKS_PER_HALF_BIT - Sets frequency of o_SPI_Clk.  o_SPI_Clk is
//              derived from clk.  Set to integer number of clocks for each
//              half-bit of SPI data.  E.g. 100 MHz clk, CLKS_PER_HALF_BIT = 2
//              would create o_SPI_CLK of 25 MHz.  Must be >= 2
//
//              MAX_BYTES_PER_CS - Set to the maximum number of bytes that
//              will be sent during a single CS-low pulse.
// 
//              CS_INACTIVE_CLKS - Sets the amount of time in clock cycles to
//              hold the state of Chip-Selct high (inactive) before next 
//              command is allowed on the line.  Useful if chip requires some
//              time when CS is high between trasnfers.
///////////////////////////////////////////////////////////////////////////////

`ifndef SPI_MASTER_WITH_SINGLE_CS
`define SPI_MASTER_WITH_SINGLE_CS
`include "../../../machines/machine_header.sv"

`include "../SPI_Master/SPI_Master.sv"
//C:\workspace\verilog\src\SPI\SPI_Master\SPI_Master\SPI_Master.sv
//C:\workspace\verilog\src\SPI\SPI_Master\SPI_Master_With_Single_CS\SPI_Master_With_Single_CS.sv
module SPI_Master_With_Single_CS #(
    parameter CLKS_PER_HALF_BIT = 2,
    parameter MAX_BYTES_PER_CS = 2,
    parameter CS_INACTIVE_CLKS = 1,
    parameter SPI_clk_same_as_clk = 0,
    parameter MODE = 0
)(
    // Control/Data Signals,
    // провода для "запитки" модуля
    input        clk,       // FPGA Clock

    // TX (MOSI) Signals
    // провода для ввода данных
    // после иглы на начало передачи нужно передать колво байт на передачу
    input [$clog2(MAX_BYTES_PER_CS+1)-1:0] i_TX_Count,  // # bytes per CS low
    input [7:0]  Byte_to_slave,       // Byte to transmit on MOSI
    input        ndl_Byte_to_slave,         // Data Valid Pulse with Byte_to_slave
    output       o_TX_Ready,      // Transmit Ready for next byte

    // RX (MISO) Signals
    output reg [$clog2(MAX_BYTES_PER_CS+1)-1:0] o_RX_Count,  // Index RX byte
    output       ndl_Byte_from_slave,     // Data Valid pulse (1 clock cycle)
    output [7:0] Byte_from_slave,   // Byte received on MISO

    // SPI Interface
    output o_SPI_Clk,
    input  i_SPI_MISO,
    output o_SPI_MOSI,
    output o_SPI_CS_n
);

localparam IDLE        = 2'b00;
localparam TRANSFER    = 2'b01;
localparam CS_INACTIVE = 2'b10;

reg [1:0] r_SM_CS = IDLE;
reg r_CS_n = 1; // Resets to high
reg [$clog2(CS_INACTIVE_CLKS)-1:0] r_CS_Inactive_Count = CS_INACTIVE_CLKS;
reg [$clog2(MAX_BYTES_PER_CS+1)-1:0] r_TX_Count = 0;
wire w_Master_Ready;

// блокировка строба при i_TX_Count==0 — защита от ложной транзакции при старте FPGA
wire ndl_valid = ndl_Byte_to_slave & (|i_TX_Count);

// Instantiate Master
SPI_Master #(
    .SPI_clk_same_as_clk(SPI_clk_same_as_clk),
    .CLKS_PER_HALF_BIT(CLKS_PER_HALF_BIT),
    .MODE(MODE)
) o_SPI_Master (
    // Control/Data Signals,
    .clk(clk),         // FPGA Clock

    // TX (MOSI) Signals
    .Byte_to_slave(Byte_to_slave),         // Byte to transmit
    .ndl_Byte_to_slave(ndl_valid),             // Data Valid Pulse 
    .free(w_Master_Ready),   // Transmit Ready for Byte

    // RX (MISO) Signals
    .ndl_Byte_from_slave(ndl_Byte_from_slave),       // Data Valid pulse (1 clock cycle)
    .Byte_from_slave(Byte_from_slave),   // Byte received on MISO

    // SPI Interface
    .spi_clk(o_SPI_Clk),
    .miso(i_SPI_MISO),
    .mosi(o_SPI_MOSI)
);


// Purpose: Control CS line using State Machine
always @(posedge clk) begin
    case (r_SM_CS)      
        IDLE: begin
            if (r_CS_n & ndl_valid) begin // Start of transmission
                r_TX_Count <= i_TX_Count - 1; // Register TX Count
                r_CS_n     <= 0;       // Drive CS low
                r_SM_CS    <= TRANSFER;   // Transfer bytes
            end
        end

        TRANSFER: begin
            // Wait until SPI is done transferring do next thing
            if (w_Master_Ready) begin
                if (r_TX_Count > 0) begin
                    if (ndl_valid)
                        r_TX_Count <= r_TX_Count - 1;
                end
                else begin
                    r_CS_n  <= 1; // we done, so set CS high
                    r_CS_Inactive_Count <= CS_INACTIVE_CLKS;
                    r_SM_CS             <= CS_INACTIVE;
                end
            end
        end

        CS_INACTIVE: begin
            if (r_CS_Inactive_Count > 0)
                r_CS_Inactive_Count <= r_CS_Inactive_Count - 1;
            else
                r_SM_CS <= IDLE;
        end

        default: begin
            r_CS_n  <= 1; // we done, so set CS high
            r_SM_CS <= IDLE;
        end
    endcase
end


// Purpose: Keep track of RX_Count
always @(posedge clk) begin
    if (r_CS_n) // параллельный сброс
        o_RX_Count <= 0;
    else
        if (ndl_Byte_from_slave)
            o_RX_Count <= o_RX_Count + 1'b1;
end

assign o_SPI_CS_n = r_CS_n;

assign o_TX_Ready  = ((r_SM_CS == IDLE) || (r_SM_CS == TRANSFER && w_Master_Ready && r_TX_Count > 0)) &&
                            !ndl_valid;

endmodule // SPI_Master_With_Single_CS

`endif //SPI_MASTER_WITH_SINGLE_CS