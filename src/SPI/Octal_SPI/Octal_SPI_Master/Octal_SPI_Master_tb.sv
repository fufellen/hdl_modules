`include "../../SPI_Slave/SPI_slave_overhead/interface_SPI_Slave_overhead.svh"
`include "../../SPI_Slave/SPI_slave_overhead/SPI_slave_overhead/SPI_slave_overhead.sv"
`include "../../SPI_Master/SPI_master_wrapper/SPI_master_wrapper.sv"

module Octal_SPI_Master_tb ();
	reg clk = 0; always #1 clk <= ~clk;
	reg clk_SPI = 0; always #2 clk_SPI <= ~clk_SPI;

    interface_SPI o_interface_SPI();
    interface_SPI_Slave_overhead o_interface_SPI_Slave_overhead();

	always_comb begin
		o_interface_SPI_Slave_overhead.o_interface_SPI.Clk = o_interface_SPI.Clk;
		o_interface_SPI.MISO = o_interface_SPI_Slave_overhead.o_interface_SPI.MISO;
		o_interface_SPI_Slave_overhead.o_interface_SPI.MOSI = o_interface_SPI.MOSI;
		o_interface_SPI_Slave_overhead.o_interface_SPI.CS_n = o_interface_SPI.CS_n;
	end

    SPI_slave_overhead #(
		.front_detectors_is_fast(0)
	) o_SPI_slave_overhead (
        .clk(clk),
        .o_interface_SPI_Slave_overhead(o_interface_SPI_Slave_overhead)
    );

	SPI_master_wrapper o_SPI_master_wrapper(
		.clk(clk_SPI),
		.o_interface_SPI(o_interface_SPI)
	);

    logic [7:0] dataPayload[0:255];
	uint8_t dataLength = 0;
	initial begin
		// repeat(10)@(posedge clk);
		repeat(1)@(posedge clk);
		o_SPI_master_wrapper.Start_transaction();

		// o_SPI_master_wrapper.SendByte_fast('hAA);
		o_SPI_master_wrapper.SendByte_fast(1);

		repeat(3)@(posedge clk);

		o_SPI_master_wrapper.SendByte_fast(2);

		o_SPI_master_wrapper.End_transaction();

		// repeat(10)@(posedge clk);
		// dataLength      = 6;		
		
		// dataPayload[0]  = 8'h00;
		// dataPayload[1]  = 8'h01;
		// dataPayload[2]  = 8'h80;
		// dataPayload[3]  = 8'hFF;
		// dataPayload[4]  = 8'h55;
		// dataPayload[5]  = 8'hAA;
		// o_SPI_master_wrapper.SendMultiByte(dataPayload, dataLength);
	end


	// зеркалим байты, принятые по SPI от Master
    always_ff @(posedge clk) begin
        if(o_interface_SPI_Slave_overhead.ndl_Byte_to_master) o_interface_SPI_Slave_overhead.ndl_Byte_to_master <= 0;

        if(o_interface_SPI_Slave_overhead.ndl_Byte_from_master) begin
            o_interface_SPI_Slave_overhead.ndl_Byte_to_master <= 1;
            o_interface_SPI_Slave_overhead.Byte_to_master <= o_interface_SPI_Slave_overhead.Byte_from_master;
        end
    end

endmodule
