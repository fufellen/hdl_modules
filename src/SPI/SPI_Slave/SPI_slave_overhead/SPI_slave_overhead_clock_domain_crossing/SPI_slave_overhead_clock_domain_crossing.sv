`ifndef _SPI_slave_overhead_clock_domain_crossing_
`define _SPI_slave_overhead_clock_domain_crossing_

`include "../interface_SPI_Slave_overhead.svh"
`include "../../SPI_Slave/SPI_Slave.sv"
`include "../../../../FIFO/FIFO6/async_fifo.v"

`include "../../../../machines/machine_header.sv"
`include "../../../../FIFO/FIFO_wrapper/FIFO_wrapper.sv"

/*
    - Прием пользовательских данных в клок домене 1
    - отправка и прием данных по SPI в клок домене 2
    - в режиме мастера выдача данных наружу в клок домене 1
*/
module SPI_slave_overhead_clock_domain_crossing (
    input 
        clk,
        clk_fast,
        ndl_Byte_to_master,
        uint8_t Byte_to_master,

    output
        logic busy,
        logic ndl_Byte_from_master,
        uint8_t Byte_from_master,

    interface_SPI_Slave_overhead o_interface_SPI_Slave_overhead
);

    // внутрь
	interface_fifo o_interface_fifo_in();
    always_comb begin
        o_interface_fifo_in.write_clk = clk;
        o_interface_fifo_in.read_clk = clk_fast;

        o_interface_fifo_in.ndl_word_in = ndl_Byte_to_master;
        o_interface_fifo_in.word_in = Byte_to_master;

        o_interface_fifo_in.ndl_get_word_out = o_interface_SPI_Slave_overhead.ndl_Byte_from_master;
        o_interface_SPI_Slave_overhead.ndl_Byte_to_master = o_interface_SPI_Slave_overhead.ndl_Byte_from_master;

        o_interface_SPI_Slave_overhead.Byte_to_master = o_interface_fifo_in.word_out;

        busy = o_interface_fifo_in.fifo_full;
    end

    FIFO_wrapper #(
		.FIFO_choice("ASINC"),
		.FIFO_depth(2) // 2^FIFO_depth байта глубина фифо
    ) o_FIFO_wrapper_in (
    	.o_interface_fifo(o_interface_fifo_in)
	);

    // наружу
	interface_fifo o_interface_fifo_out();
    always_comb begin
        o_interface_fifo_out.write_clk = clk_fast;
        o_interface_fifo_out.read_clk = clk;

        ndl_Byte_from_master = o_interface_fifo_out.ndl_get_word_out;
        Byte_from_master = o_interface_fifo_out.word_out;

        o_interface_fifo_out.ndl_word_in = o_interface_SPI_Slave_overhead.ndl_Byte_from_master;
        o_interface_fifo_out.word_in = o_interface_SPI_Slave_overhead.Byte_from_master;
    end

    FIFO_wrapper #(
		.FIFO_choice("ASINC"),
		.FIFO_depth(2) // 2^FIFO_depth байта глубина фифо
	) o_FIFO_wrapper_out (
    	.o_interface_fifo(o_interface_fifo_out)
	);

	always_ff @(posedge clk) begin
		o_interface_fifo_out.ndl_get_word_out <= 0;

		if(!o_interface_fifo_out.fifo_empty) begin
			if(o_interface_fifo_out.ndl_get_word_out)
				o_interface_fifo_out.ndl_get_word_out <= 0;
			else
				o_interface_fifo_out.ndl_get_word_out <= 1;
		end
	end

    SPI_Slave #(
		.front_detectors_is_fast(0) // для сведения слаков
    ) o_SPI_Slave (
        // Control/Data Signals,
        .clk(clk_fast),               // FPGA Clock
        .ndl_Byte_from_master    (o_interface_SPI_Slave_overhead.ndl_Byte_from_master),     // Data Valid pulse (1 clock cycle)
        .Byte_from_master  (o_interface_SPI_Slave_overhead.Byte_from_master),   // Byte received on MOSI

        // debug
        .ndl_Byte_to_master    (o_interface_SPI_Slave_overhead.ndl_Byte_to_master),      // Data Valid pulse
        .Byte_to_master  (o_interface_SPI_Slave_overhead.Byte_to_master),     // Byte to serialize to MISO (set up for loopback)

        // SPI Interface
        .i_SPI_Clk  (o_interface_SPI_Slave_overhead.o_interface_SPI.Clk),
        .MISO (o_interface_SPI_Slave_overhead.o_interface_SPI.MISO),
        .i_SPI_MOSI (o_interface_SPI_Slave_overhead.o_interface_SPI.MOSI),
        .i_SPI_CS_n (o_interface_SPI_Slave_overhead.o_interface_SPI.CS_n)
    );

endmodule

`endif // _SPI_slave_overhead_clock_domain_crossing_