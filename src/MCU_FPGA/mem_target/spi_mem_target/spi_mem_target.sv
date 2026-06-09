`ifndef _spi_mem_target_
`define _spi_mem_target_

`include "../../../machines/machine_header.sv"  // тут mStates, uint8_t, uint32_t и т.д.

`include "../../../SPI/SPI_Slave/SPI_slave_overhead/SPI_slave_overhead/SPI_slave_overhead.sv"
`include "../mem_target/mem_target.sv"

module spi_mem_target #(
    parameter int MEM_BYTES = 4096
)(
    input  logic   clk,
    output uint8_t mem [0:MEM_BYTES-1],
    output logic dv_stb,

    output logic data_and_addr_vld_stb = 0,
    output uint8_t [0 : 16-1] data_16b, // данные с пакета 16 байт
    output uint32_t addr_u32,            // адрес, по которому будут записаны данные

	interface_SPI if_spi
);

    logic start_transaction_stb, end_transaction_stb;
    assign dv_stb = end_transaction_stb;

    interface_SPI_Slave_overhead if_spi_sl_oh();
	always_comb begin
		if_spi_sl_oh.if_spi.clk = if_spi.clk;
		if_spi_sl_oh.if_spi.mosi = if_spi.mosi;
		if_spi_sl_oh.if_spi.cs_n = if_spi.cs_n;

        if_spi.miso = if_spi_sl_oh.if_spi.miso;
	end

    SPI_slave_overhead #(
		.front_detectors_is_fast(0) // для сведения слаков
    ) o_SPI_slave_overhead (
        .clk(clk),
        .if_spi_sl_oh(if_spi_sl_oh)
    );

    front_detector #() enc_ch_front_detector (
        .clk(clk), 
        .i_raw_wire(if_spi.cs_n),
        .needle_front_detected(end_transaction_stb),
        .needle_backfront_detected(start_transaction_stb)
    );

    uint8_t data_out;
    logic data_out_vld_stb;


    assign if_spi_sl_oh.Byte_to_master = start_transaction_stb ? 0 : data_out;
    assign if_spi_sl_oh.ndl_Byte_to_master = start_transaction_stb || data_out_vld_stb;

    mem_target #(
        .MEM_BYTES(MEM_BYTES)
    ) obj_mem_target (
        .clk              (clk),
        .data_in_vld_stb  (if_spi_sl_oh.ndl_Byte_from_master),
        .data_in          (if_spi_sl_oh.Byte_from_master),

        .start_transaction_stb(start_transaction_stb),
        .end_transaction_stb(end_transaction_stb),

        .mem(mem),

        .data_out_vld_stb (data_out_vld_stb),
        .data_out         (data_out),

        .data_and_addr_vld_stb(data_and_addr_vld_stb),
        .data_16b(data_16b), // данные с пакета 16 байт
        .addr_u32(addr_u32)  // адрес, по которому будут записаны данные
    );

endmodule

`endif // _spi_mem_target_