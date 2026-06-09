`include "../../../../machines/machine_header.sv"
`include "../interface_SPI_Slave_overhead.svh"
`include "SPI_slave_overhead_clock_domain_crossing.sv"
`include "../../../SPI_master/SPI_master_wrapper/SPI_master_wrapper.sv"
`include "../../../../machines/general_tester.sv"


module SPI_slave_overhead_clock_domain_crossing_tb ();
	reg clk = 0; 	  always #4 clk <= ~clk;
	reg clk_SPI = 0;  always #4 clk_SPI <= ~clk_SPI;
	reg clk_fast = 0; always #1 clk_fast <= ~clk_fast;

    interface_SPI o_interface_SPI();
    interface_SPI_Slave_overhead o_interface_SPI_Slave_overhead();
	general_tester o_general_tester( .clk(clk) );

	always_comb begin
		o_interface_SPI_Slave_overhead.o_interface_SPI.Clk = o_interface_SPI.Clk;
		o_interface_SPI.MISO = o_interface_SPI_Slave_overhead.o_interface_SPI.MISO;
		o_interface_SPI_Slave_overhead.o_interface_SPI.MOSI = o_interface_SPI.MOSI;
		o_interface_SPI_Slave_overhead.o_interface_SPI.CS_n = o_interface_SPI.CS_n;
	end

	uint8_t word_in = 0;
	logic ndl_word_in = 0;

    SPI_slave_overhead_clock_domain_crossing o_SPI_slave_overhead_clock_domain_crossing (
        .clk(clk),
		.clk_fast(clk_fast),
		.ndl_Byte_to_master(ndl_word_in),
		.Byte_to_master(word_in),

		.busy(busy),
		.ndl_Byte_from_master(ndl_word_out),
		.Byte_from_master(word_out),
		
        .o_interface_SPI_Slave_overhead(o_interface_SPI_Slave_overhead)
    );

	SPI_master_wrapper o_SPI_master_wrapper(
		.clk(clk_SPI),
		.o_interface_SPI(o_interface_SPI)
	);

	task automatic SendSingleByte(input uint8_t data);
		word_in <= data;
		o_general_tester.make_ndl(ndl_word_in);
	endtask

	uint8_t word = 1;
    logic [7:0] dataPayload[0:255];
	uint8_t dataLength = 0;
	initial begin

		repeat(4) begin // накачка пользовательскими данными
			SendSingleByte(word);
			word ++;
		end

		repeat(1)@(posedge clk);
		o_SPI_master_wrapper.Start_transaction();
		repeat(4)@(posedge clk);

		word = 3;
		repeat(3) begin
			o_SPI_master_wrapper.SendByte_fast(word);
			// o_SPI_master_wrapper.SendSingleByte(word);
			word ++;
		end

		repeat(3)@(posedge clk);
		o_SPI_master_wrapper.End_transaction();
	end
endmodule