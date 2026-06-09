`ifndef _interface_SPI_Slave_overhead_
`define _interface_SPI_Slave_overhead_

`include "../../interface_SPI.svh"

interface interface_SPI_Slave_overhead ();
  logic ndl_Byte_from_master; // Data Valid pulse (1 clock cycle)
  logic [7:0] Byte_from_master; // // принятый байт Byte received on MOSI

  logic ndl_Byte_to_master;
  logic [7:0] Byte_to_master;

  interface_SPI #() if_spi();
endinterface


`endif //_interface_SPI_Slave_overhead_