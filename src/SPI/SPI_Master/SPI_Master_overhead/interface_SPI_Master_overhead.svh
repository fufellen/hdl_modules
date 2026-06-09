`ifndef _interface_SPI_Master_overhead_
`define _interface_SPI_Master_overhead_

`include "../../../SPI/interface_SPI.svh"

interface interface_SPI_Master_overhead ();

  logic ndl_Byte_to_slave = 0;
  logic [7:0] Byte_to_slave;

  logic ndl_Byte_from_slave = 0;
  logic [7:0] Byte_from_slave;

  logic SPI_free;
  logic [10:0] num_bytes_to_slave = 0;

  interface_SPI #() if_spi();

endinterface


`endif //_interface_SPI_Master_overhead_