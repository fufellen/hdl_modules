// Code your testbench here
// or browse Examples
module async_fifo1_tb;

  parameter DSIZE = 8;
  parameter ASIZE = 4;

  wire [DSIZE-1:0] rdata; // данные, которые по фронту rinc выдаст фифо
  wire wfull;             // буфер полный (активный 1)
  wire rempty;            // буфер считается пустым, с него нельзя читать данные
  reg [DSIZE-1:0] wdata;  // данные, которые по фронту winc попадут в фифо
  reg winc = 0, wclk; // по фронту winc данные кладутся в фифо
  reg rinc = 0, rclk; // по фронту rinc данные идут на выход фифо

  // Model a queue for checking data
  reg [DSIZE-1:0] verif_data_q[$];
  reg [DSIZE-1:0] verif_wdata;


  // Instantiate the FIFO
  // async_fifo1 #(DSIZE, ASIZE) dut (.*);




  initial begin
    wclk = 1'b0;
    rclk = 1'b0;

    fork // разные клок домены
      forever #10ns wclk = ~wclk;
      // forever #35ns rclk = ~rclk;
      forever #10ns rclk = ~rclk;
    join
  end

  initial begin
    winc = 1'b0;    // фронт для записи данных
    wdata = '0;     // данные на запись
    repeat(5) @(posedge wclk);

    for (int iter=0; iter<100; iter++) begin
      for (int i=0; i<32*8; i++) begin // будет сгенерировано 32/2 = 16 фронтов для записи в FIFO
        @(posedge wclk iff !wfull);
        winc = (i%2 == 0)? 1'b1 : 1'b0; // запись в FIFO по фронту
        if (winc) begin
          wdata = $urandom;
          verif_data_q.push_front(wdata); // запись в динамический массив
        end
      end
      #1us;
    end
  end

  // // теперь выполняем этот блок
  // initial begin
  //   rinc = 1'b0;

  //   repeat(80) @(posedge rclk);

  //   for (int iter=0; iter<2; iter++) begin
  //     for (int i=0; i<32*8; i++) begin
  //       @(posedge rclk iff !rempty)
  //       rinc = (i%2 == 0)? 1'b1 : 1'b0; // генерация фронтов для чтения из FIFO
  //       if (rinc) begin
  //         verif_wdata = verif_data_q.pop_back();
  //         // Check the rdata against modeled wdata
  //         $display("Checking rdata: expected wdata = %h, rdata = %h", verif_wdata, rdata);
  //         assert(rdata === verif_wdata) else $error("Checking failed: expected wdata = %h, rdata = %h", verif_wdata, rdata);
  //       end
  //     end
  //     #1us;
  //   end
  // end



byte unsigned r_Byte_to_UART = 0;
byte unsigned r_Tx_Byte_UART = 0;

// byte unsigned fifo_in = 0;
task automatic fifo_push(input byte unsigned data); // очередной байт отправлен в фифо
    // пока нет проверки, что фифо не полный (сделать состояние в машине?)
    wdata <= data;
    winc <= 1;
endtask

// logic [7:0] fifo_out; // байт подключен в выходу машины, так можно?
task fifo_pop(output byte unsigned data); // очередной байт отправлен в фифо
    // пока нет проверки, что фифо пуст (сделать состояние в машине?)
    data <= rdata;
    rinc <= 1;
endtask

typedef enum {
    sm_IDLE,
    sm_TRANSFER_DATA, // передача пользовательских данных, из которых сформировать пакет на передачу
    sm_SEND_PACK,
    sm_SEND_BYTE_UART,
    sm_WAIT_TRANSMITTING_BYTE_UART,
    sm_PAUSE
} mStates;

mStates SM_STATE_1 = sm_IDLE;
mStates SM_STATE_return_1 = sm_IDLE;


always_ff @(posedge wclk) begin : sm_FIFO_to_UART
        if(rinc) rinc <= 0; // генерация иглы на чтение байта из фифо
        // if(r_Tx_DV_UART) r_Tx_DV_UART <= 0;// игла на передачу UART

        case (SM_STATE_1)
        sm_IDLE: begin
            if(!rempty) begin // если фифо не пуст
                fifo_pop(.data(r_Byte_to_UART)); // забрали байт с конца фифо

                SM_STATE_1 <= sm_SEND_BYTE_UART;
                SM_STATE_return_1 <= sm_IDLE;
            end
        end

        sm_SEND_BYTE_UART: begin
            r_Tx_Byte_UART <= r_Byte_to_UART;
                SM_STATE_1 <= sm_WAIT_TRANSMITTING_BYTE_UART;
        end

        sm_WAIT_TRANSMITTING_BYTE_UART: begin
            SM_STATE_1 <= SM_STATE_return_1;
        end

        default:
            SM_STATE_1 <= sm_IDLE;
    endcase
end


async_fifo1#(
  // .DSIZE(8),            // работаем с байтами
  .DSIZE(DSIZE),            // работаем с байтами
  .ASIZE(ASIZE)  // глубина фифо
  // .ASIZE($clog2(4))  // глубина фифо
 ) async_fifo (
  .winc(winc), .wclk(wclk),//winc write enable signal
  .rinc(rinc), .rclk(wclk),//rinc read enable signal

  // .wdata(fifo_in), //[DSIZE-1:0]
  .wdata(wdata), //[DSIZE-1:0]

  // .rdata(fifo_out), // [DSIZE-1:0] 
  .rdata(rdata), // [DSIZE-1:0] 
  
  .wfull(wfull), // ==1 если фифо полный - нельзя в него писать
  .rempty(rempty) // ==1 если фифо пустой - нельзя из него читать
);


endmodule
