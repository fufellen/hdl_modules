/*
  модуль имитирует прием пакета из 18 байт через последовательный порт
  проверяется модуль, принимающий байты и кладущий их в память с порта
*/

module packet_parsing_tb ();
  parameter CLK_FREQUENCY = 27_000_000;         // fpga clock frequency

  parameter c_CLOCK_PERIOD_NS = 1000/(CLK_FREQUENCY/1_000_000);
  parameter UART_BOD_RATE = 921_600;//921_600;            // UART clock frequency

  parameter c_BIT_PERIOD = c_CLOCK_PERIOD_NS * (CLK_FREQUENCY / UART_BOD_RATE);  
  parameter BIT_PER_BYTE = 8;

  parameter BYTE_PER_PACKET   = 18;

  reg r_Clock           = 0;
  reg r_Rx_Serial       = 1;
  wire packet_validated;
  reg [BIT_PER_BYTE-1:0] data = 0;

  always
    #(c_CLOCK_PERIOD_NS/2) r_Clock <= !r_Clock;

  // Takes in input byte and serializes it 
  // task automatic EMULATE_REC_BYTE;

  // task EMULATE_REC_BYTE;
  task EMULATE_REC_BYTE(input byte unsigned i_Data);
    begin
      // Send Start Bit
      r_Rx_Serial <= 0;
      #(c_BIT_PERIOD);

      // Send Data Byte
      for (int ii=0; ii < BIT_PER_BYTE; ii=ii+1)
        begin
          r_Rx_Serial <= i_Data[ii];
          #(c_BIT_PERIOD);
        end
       
      // Send Stop Bit
      r_Rx_Serial <= 1;
      #(c_BIT_PERIOD);
     end
  endtask // EMULATE_REC_BYTE

  machine_parse_pack_from_UART #(
    .UART_BOD_RATE (UART_BOD_RATE),
    .BYTE_PER_PACKET(BYTE_PER_PACKET)
  ) o_machine_parse_pack_from_UART (
    .clk(r_Clock),

    // .w_packet_written(w_packet_written),// пакет принят и записан в память
    // .rec_pack(), // пакет, принятый по порту

    .r_packet_fields(),
    .packet_validated(packet_validated),
    .UART_Rx_wire(r_Rx_Serial)
  );
   
  integer numBytesInPack  = BYTE_PER_PACKET;
  integer num_cur_Byte    = 0;

  initial
    begin
      fork
        begin
          @(posedge r_Clock);

          // Little Endian
          EMULATE_REC_BYTE('hFE);
          EMULATE_REC_BYTE('hFF);

          EMULATE_REC_BYTE('hA2);
          EMULATE_REC_BYTE('hA1);

          EMULATE_REC_BYTE('hB2);
          EMULATE_REC_BYTE('hB1);

          EMULATE_REC_BYTE('hC2);
          EMULATE_REC_BYTE('hC1);

          EMULATE_REC_BYTE('hD2);
          EMULATE_REC_BYTE('hD1);

          EMULATE_REC_BYTE('hE2);
          EMULATE_REC_BYTE('hE1);

          EMULATE_REC_BYTE('hF2);
          EMULATE_REC_BYTE('hF1);

          EMULATE_REC_BYTE('hA4);
          EMULATE_REC_BYTE('hA3);

          EMULATE_REC_BYTE('h9B);
          EMULATE_REC_BYTE('hFF);
        end

        begin
        //   repeat(numBytesInPack)@(negedge (w_mem_written));
          // repeat(1)@(posedge (w_packet_written));
          
          repeat(100)@(posedge (r_Clock));
            // repeat(100000/2)@(posedge (r_Clock));

          // $finish;
        end
      join
    end
endmodule