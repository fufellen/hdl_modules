`ifndef _mem_byte_if_
`define _mem_byte_if_

`include "../../machines/machine_header.sv"

interface mem_byte_if (input logic clk);
    logic    data_in_vld_stb;
    uint8_t  data_in;
    logic    data_out_vld_stb;
    uint8_t  data_out;

    logic start_transaction_stb;
    logic end_transaction_stb;
endinterface

`endif // _mem_byte_if_