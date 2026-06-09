`include "../interface_SPI_Slave_overhead.svh"
`include "SPI_slave_overhead.sv"

module SPI_slave_overhead_tb ();
	reg clk = 0; always #1 clk <= ~clk;

	localparam SPI_HALF_PERIOD = 5; // полупериод SPI в тактах clk (clk >= 4x SPI_clk)

	interface_SPI if_spi();
	interface_SPI_Slave_overhead if_spi_slave_oh();

	always_comb begin
		if_spi_slave_oh.if_spi.clk  = if_spi.clk;
		if_spi.miso                  = if_spi_slave_oh.if_spi.miso;
		if_spi_slave_oh.if_spi.mosi = if_spi.mosi;
		if_spi_slave_oh.if_spi.cs_n = if_spi.cs_n;
	end

	SPI_slave_overhead #(
		.front_detectors_is_fast(0)
	) o_SPI_slave_overhead (
		.clk(clk),
		.if_spi_sl_oh(if_spi_slave_oh)
	);

	initial begin
		if_spi.clk  = 0;
		if_spi.mosi = 0;
		if_spi.cs_n = 1;

		if_spi_slave_oh.ndl_Byte_to_master = 0;
		if_spi_slave_oh.Byte_to_master     = 0;
	end

	// зеркалим байты, принятые по SPI от Master
	always_ff @(posedge clk) begin
		if_spi_slave_oh.ndl_Byte_to_master <= 0;

		if (if_spi_slave_oh.ndl_Byte_from_master) begin
			$display("[%0t] RX from master: 0x%02H", $time, if_spi_slave_oh.Byte_from_master);
			if_spi_slave_oh.ndl_Byte_to_master <= 1;
			if_spi_slave_oh.Byte_to_master <= if_spi_slave_oh.Byte_from_master;
		end
	end

	// основной тестовый сценарий
	initial begin
		repeat (5) @(posedge clk);

		start_transaction();
		send_byte(8'hA5);
		send_byte(8'h3C);
		send_byte(8'hFF);
		end_transaction();

		repeat (10) @(posedge clk);

		// вторая транзакция
		start_transaction();
		send_byte(8'h01);
		send_byte(8'h02);
		end_transaction();
	end

	// SPI Mode 1: CPOL=0, CPHA=1
	// данные выставляются по фронту, читаются по спаду
	task automatic send_byte(input logic [7:0] data);
		$display("[%0t] TX to slave:   0x%02H", $time, data);
		for (int i = 7; i >= 0; i--) begin
			if_spi.clk  <= 1;
			if_spi.mosi <= data[i];
			repeat (SPI_HALF_PERIOD) @(posedge clk);

			if_spi.clk <= 0;
			repeat (SPI_HALF_PERIOD) @(posedge clk);
		end
	endtask

	task automatic start_transaction();
		$display("[%0t] === START transaction ===", $time);
		if_spi.cs_n <= 0;
		repeat (SPI_HALF_PERIOD) @(posedge clk);
	endtask

	task automatic end_transaction();
		repeat (SPI_HALF_PERIOD) @(posedge clk);
		if_spi.cs_n <= 1;
		$display("[%0t] === END transaction ===", $time);
		repeat (SPI_HALF_PERIOD) @(posedge clk);
	endtask

endmodule