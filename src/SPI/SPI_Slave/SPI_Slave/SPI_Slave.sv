`ifndef SPISLAVE
`define SPISLAVE
///////////////////////////////////////////////////////////////////////////////
// Description: SPI (Serial Peripheral Interface) Slave
//              Creates slave based on input configuration.
//              Receives a byte one bit at a time on MOSI
//              Will also push out byte data one bit at a time on miso.  
//              Any data on input byte will be shipped out on miso.
//              Supports multiple bytes per transaction when CS_n is kept 
//              low during the transaction.
//
// Note:        clk must be at least 4x faster than clk
//              miso is tri-stated when not communicating.  Allows for multiple
//              SPI Slaves on the same interface.
//
// Parameters:  SPI_MODE, can be 0, 1, 2, or 3.  See above.
//              Can be configured in one of 4 modes:
//              Mode | Clock Polarity (CPOL/CKP) | Clock Phase (CPHA)
//               0   |             0             |        0
//               1   |             0             |        1
//               2   |             1             |        0
//               3   |             1             |        1
//              More info: https://en.wikipedia.org/wiki/Serial_Peripheral_Interface_Bus#Mode_numbers
///////////////////////////////////////////////////////////////////////////////
`include "../../../front_detector/front_detector.sv"
`include "../../../machines/machine_header.sv"

module SPI_Slave #( parameter
    front_detectors_is_fast = 1, // 0 - последовательная логика, 1 - комбинационная
    SPI_MODE = 1
)(
    // Control/Data Signals,
    input
        clk,      // FPGA Clock
        ndl_Byte_to_master,    // Data Valid pulse to register Byte_to_master
        uint8_t Byte_to_master,  // Byte to serialize to miso.

    output
        logic
            ndl_Byte_from_master = 0,  // Data Valid pulse (1 clock cycle)
        uint8_t Byte_from_master = 0,  // Byte received on MOSI

    // SPI Interface
    input
        spi_clk,
        mosi,
        cs_n,        // active low
    output     
        miso
);
wire w_SPI_MISO_Mux;

reg [2:0] r_RX_Bit_Count = 0;
reg [2:0] r_TX_Bit_Count = 6;

uint8_t r_TX_Byte;

logic 
    preload_bit = 0, // бит предзагрузки
    ndl_SPI_Clk_front,
    ndl_SPI_Clk_backfront,
    MOSI_saved = 0,
    clk_stb
;

wire ndl_i_SPI_CS_n_front;
front_detector #( .is_fast(front_detectors_is_fast) ) o_front_detector_i_SPI_CS_n (
    .clk(clk), 
    .i_raw_wire(cs_n),
    .needle_front_detected(ndl_i_SPI_CS_n_front)
);

front_detector #( .is_fast(front_detectors_is_fast) ) o_front_detector_SPI_Clk (
    .clk(clk), 
    .i_raw_wire(spi_clk),
    .needle_front_detected(ndl_SPI_Clk_front),
    .needle_backfront_detected(ndl_SPI_Clk_backfront)
);

assign clk_stb = (SPI_MODE == 1) ? ndl_SPI_Clk_backfront : 'z;


always @(posedge clk) begin
    if(ndl_i_SPI_CS_n_front) r_RX_Bit_Count <= 0;
    ndl_Byte_from_master <= 0;

    MOSI_saved <= mosi;

    if(clk_stb) begin
        r_RX_Bit_Count <= r_RX_Bit_Count + 1;

        Byte_from_master <= { Byte_from_master[6:0], MOSI_saved };

        if (r_RX_Bit_Count == 7) ndl_Byte_from_master <= 1;
    end
end

always @(posedge clk) begin
    if(ndl_i_SPI_CS_n_front)
        r_TX_Bit_Count <= 6;  // Send MSb first // семерка уже стоит на линии через предзагрузку

    if(clk_stb) begin
        r_TX_Bit_Count <= r_TX_Bit_Count - 1;

        preload_bit <= r_TX_Byte[r_TX_Bit_Count];
    end

    if (ndl_Byte_to_master) begin
        r_TX_Byte <= Byte_to_master;
        preload_bit <= Byte_to_master[7]; // предзагрузка
    end
end

// Tri-state miso when CS is high.  Allows for multiple slaves to talk.
assign miso = cs_n ? 'Z : preload_bit;

endmodule

`endif // SPISLAVE