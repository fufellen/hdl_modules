`ifndef _SPI_master_wrapper_
`define _SPI_master_wrapper_

`include "../../../machines/machine_header.sv"

`include "../../interface_SPI.svh"
`include "../SPI_Master_overhead/interface_SPI_Master_overhead.svh"
`include "../SPI_Master_overhead/SPI_Master_overhead.sv"

// модуль призван быть аналогом класса с методами отправки байт по SPI
module SPI_master_wrapper (
	input clk,
	interface_SPI if_spi
);

	interface_SPI_Master_overhead o_interface_SPI_Master_overhead();

	always_comb begin
		if_spi.clk = o_interface_SPI_Master_overhead.if_spi.clk;
		o_interface_SPI_Master_overhead.if_spi.miso = if_spi.miso;
		if_spi.mosi = o_interface_SPI_Master_overhead.if_spi.mosi;
		// if_spi.CS_n = o_interface_SPI_Master_overhead.if_spi.CS_n;
	end

	SPI_Master_overhead o_SPI_Master_overhead (
		.clk(clk),
		.if_SPI_Master_oh(o_interface_SPI_Master_overhead)
	);

	task automatic SendSingleByte(input uint8_t data);
		o_interface_SPI_Master_overhead.num_bytes_to_slave <= 1; // последовательно передаваемых байт
		SendByte(data);
	endtask

	task SendMultiByte(input [7:0] data[0:255], input uint8_t length);
		integer ii;
		o_interface_SPI_Master_overhead.num_bytes_to_slave <= length; // последовательно передаваемых байт

		for (ii=0; ii<length; ii++)
			SendByte(data[ii] === 'x ? 'z : data[ii]);
			
	endtask // SendMultiByte

	task SendByte(input uint8_t data);
		o_interface_SPI_Master_overhead.Byte_to_slave <= data;
		wait(o_interface_SPI_Master_overhead.SPI_free);

		o_interface_SPI_Master_overhead.ndl_Byte_to_slave <= 1;
		@(posedge clk);
		o_interface_SPI_Master_overhead.ndl_Byte_to_slave <= 0;

		wait(o_interface_SPI_Master_overhead.SPI_free);
	endtask

	initial begin
		if_spi.clk = 0;
		if_spi.mosi = 0;

		if_spi.cs_n = 1;
	end
	
	task automatic Start_transaction();
		// force if_spi.CS_n <= 0;
		// force if_spi.CS_n = 0;
		Set_CS(0);
	endtask

	task automatic End_transaction();
		// force if_spi.CS_n = 1;
		Set_CS(1);
	endtask

	logic CS_state = 1;
	task Set_CS(input _CS_state);
		CS_state = _CS_state;
		if_spi.cs_n <= CS_state;
	endtask

	task automatic SendByte_fast(input uint8_t data);
		uint8_t bit_out_counter = 7;
		repeat(8) begin
			@(posedge clk);
			if_spi.clk <= 1;
			if_spi.mosi <= data[bit_out_counter];
			bit_out_counter = bit_out_counter - 1;

			@(posedge clk);
			if_spi.clk <= 0;
		end
	endtask

endmodule

`endif // _SPI_master_wrapper_