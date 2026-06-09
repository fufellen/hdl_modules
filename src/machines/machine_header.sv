`ifndef MACHINE_HEADER
`define MACHINE_HEADER
//#MACHINE_HEADER

// перевод времени в тики системной частоты
`define CLK_FREQ_HZ 50e6 //50_142_900 // // частота тактирования системы (странное число - то, что говорит схемосинтезатор о pll)
`define ONE_SEC_TIME_IN_TICKS  $rtoi(real'(`CLK_FREQ_HZ)) // значение, которое насчитает счетчик от тактирования системы (например для установки сторожевого таймера) (явное приведение к real)
`define TIME_S_TO_TICK(TARGET_TIME_S) $rtoi(real'(`CLK_FREQ_HZ * TARGET_TIME_S)) // TARGET_TIME_S - целевое время в секундах
`define PAUSE(tick_to_wait, return_state) pause(tick_to_wait, return_state, SM_pause_counter, r_SM_Main, r_SM_Main_return)
`define PAUSE_S(s_to_wait, return_state) `PAUSE(`TIME_S_TO_TICK(real'(s_to_wait)), return_state)
`define FIFO_PUSH(data_in) fifo_push(data_in, fifo_in, ndl_word_in);
`define TRY_FIFO_PUSH(data_in, return_state) try_fifo_push(data_in, r_Byte, return_state, r_SM_Main, r_SM_Main_return);
`define SEND_BYTE_SPI(byte_to_SPI, mStateReturn) send_byte_SPI(byte_to_SPI, mStateReturn, r_Byte, r_SM_Main, r_SM_Main_return);

package package_types;
    typedef logic [7:0]  uint8_t;
    typedef logic [15:0] uint16_t;
    typedef logic [23:0] uint24_t;
    typedef logic [31:0] uint32_t;
    typedef logic [63:0] uint64_t;

    typedef logic signed [7:0]  int8_t;
    typedef logic signed [15:0] int16_t;
    typedef logic signed [23:0] int24_t;
    typedef logic signed [31:0] int32_t;
endpackage
import package_types::*;


// ниже не ставить, т.к. типы выше являються аналогом проводов, а не беззнаковых чисел
// typedef logic unsigned [7:0]  uint8_t;
// typedef logic unsigned [15:0] uint16_t;
// typedef logic unsigned [23:0] uint24_t;
// typedef logic unsigned [31:0] uint32_t;

// typedef logic [$clog2(`TIME_S_TO_TICK(4)+1)-1:0] pause_t; // максимальное время на которое можно таймером сделать задержку - 4 секунды
// typedef logic [$clog2($rtoi(216e6)+1)-1:0] pause_t; // максимальное время на которое можно таймером сделать задержку - 4 секунды
typedef logic [28-1:0] pause_t; // до 4х секунд точно можем досчитать

// typedef uint8_t [0:3-1][0:3-1] TDC_t;
// typedef uint24_t [0:3-1] TDC_raw_t;
package package_TDC_types;
    import package_types::*;

    typedef struct packed{
    // порядок важен - при обращении как к байтам - идет корректное заполнение структуры
        uint24_t time1;
        uint24_t cal1;
        uint24_t cal2;
    } TDC_raw_t;

    typedef union packed{
        TDC_raw_t o_TDC_raw_t;
        uint8_t [0:$bits(TDC_raw_t)/8-1] TDC_raw_t_as_bytes;
    } TDC_data_t;
endpackage
import package_TDC_types::*;


package package_TDC_GPX2;
    localparam
        REF_INDEX_BITWIDTH = 24, // 0-24 bits (3 байта)
        STOP_DATA_BITWIDTH = 20;	// 14-20 bits (3 байта)

    typedef struct{
        logic [REF_INDEX_BITWIDTH-1:0] ref_index; // колво периодов внешнего клока от момента сброса
	    logic [STOP_DATA_BITWIDTH-1:0] stop_result; // колво внутренних периодов согласно делителю

    } TDC_GPX2_raw_t;

endpackage
// import package_TDC_GPX2::*;


// необходимые состояния для быстрой реализации машин состояний
typedef enum { 
    s_IDLE, 
    s_GET_DATA, 
    s_WRITE_DATA,

    s_STATE_1,
    s_STATE_2,
    s_STATE_3,
    s_STATE_4,
    s_STATE_5,
    s_STATE_6,
    s_STATE_7,
    s_STATE_8,
    s_STATE_9,
    s_STATE_10,
    s_STATE_11,
    s_STATE_12,
    s_STATE_13,
    s_STATE_14,
    s_STATE_15,

    s_STATE_last,

    s_READ_TOF,

    s_SEND_REGS_OUT, 
    s_SEND_BYTE_FIFO, 
    s_SEND_ADDR,
    s_SEND_TDC_ADDR, // отправка адреса TDC на плате
    s_SEND_REG_ADDR_CONF2,
    s_SEND_BYTE_SPI,
    s_SEND_TOF_TO_UART_24,
    s_SEND_REG_ADDR_START_NEW_MEAS,
    s_SEND_DUMMY_BYTE_SPI,
    s_SEND_REG_ADDR_24,

    s_PAUSE,

    s_RECEIVE_BYTE_SPI,
    s_TOF_CALCULATION,

    s_WAIT,
    s_WAIT_FOR_TDC_WAKEUP,
    s_WAIT_BETWEEN_BYTES_CONF2,
    s_WAIT_TRANSMITTING_BYTE_SPI,
    s_WAIT_BETWEEN_BYTES_START_NEW_MEAS,

    s_DEBUG,
    s_REQUEST_SPI,
    s_RESET_TDC,

    s_SET_CONFIG,
    s_SET_REG_SET_CONFIG,
    s_SET_REG_START_NEW_MEAS,

    s_SAVE_DATA,
    s_SEND_DATA,

    s_START_NEW_MEAS,

    s_WAIT_TX_REC,
    s_MODULE_RST,
    s_MAIN_STATE,
    s_SEND_BUFFER
} mStates;


// если нет доступа к SPI - пытаемся его получить
task automatic send_byte_SPI(
    input uint8_t byte_to_SPI,
    input mStates mStateReturn,

    ref uint8_t ref_byte,
    ref mStates r_SM_Main,
    ref mStates r_SM_Main_return
); // очередной байт отправлен в фифо
    ref_byte = byte_to_SPI;
    r_SM_Main = s_SEND_BYTE_SPI;
    r_SM_Main_return = mStateReturn;
endtask



/*
e.g
    fifo_push(r_Byte, fifo_in, ndl_word_in);
*/
task automatic fifo_push(
    input uint8_t data_in,
    ref uint8_t fifo_in,
    ref reg ndl_word_in
); // очередной байт отправлен в фифо
    fifo_in = data_in;  // данные, которые пойдут в фифо
    ndl_word_in = 1;    // по игле данные попадут в фифо
endtask

// task fifo_pop( // todo
//   output uint8_t data_out,
//   ref uint8_t
// ); // очередной байт отправлен в фифо
//   data_out = w_fifo_out;    // если <= вывод будет отложен до следующего вызова функции Hello19 -> 9Hello1
//   // fifo_out connected directly on extfifo_byte_out
//   rinc <= 1;
// endtask


// формирование игл
// при формировании игл нужно учитывать,
// что присвоение должно быть блокирующим "="
task automatic ndl_handler_p( // единицу делает нулем
    ref reg ndl_var
);
    if(ndl_var) ndl_var = 0;
endtask

task automatic ndl_handler_n( // ноль делает единицей
    ref reg ndl_var
);
    if(!ndl_var) ndl_var = 1;
endtask

/*
e.g
  SM_pause_counter <= $rtoi(TDC_wait_after_EN_low_ns * 1e-9 * CLK_FREQUENCY);
  r_SM_Main <= s_PAUSE;
  r_SM_Main_return <= s_WAIT_FOR_TDC_WAKEUP;
*/

// task pause_ns(
//     input [$bits(SM_pause_counter+1)-1:0] p_ns,
//     output [$bits(SM_pause_counter)-1:0] mCounter,
//     output  mStates mState,
//     input   mStates mStateReturn,
//     output  mStates o_mStateReturn
//     );
// // простой системы в наносекундах
//     pause($rtoi(p_ns * 1e-9 * CLK_FREQUENCY), mCounter, mState, mStateReturn, o_mStateReturn);
// endtask



task automatic pause(
    input pause_t cnt_in,         // значение, которое будет установлено счетчику (тиков на ожидание)
    input mStates return_state,   // куда вернуться

    output pause_t cnt,           // счетчик определяющий паузу
    ref mStates r_SM_Main,
    ref mStates r_SM_Main_return
);
    // простой системы в тиках тактовой частоты

    // cnt_in + 2 такта тратится между состояниями машины
    // такт на вход в состояние 
    // и такт на выход (если корректно - то принятие решения будет еще на такт позже)

    // cnt = cnt_in - 2; // 0 - это лишний такт, который занимает время
    cnt = (cnt_in >= 2) ? cnt_in - 2 : '0;

    r_SM_Main = s_PAUSE;
    r_SM_Main_return = return_state;

    if(!cnt)
    r_SM_Main = return_state;
endtask


/* 
e.g
    r_Byte, s_SEND_REGS_OUT, r_SM_Main, r_SM_Main_return);
*/
task automatic try_fifo_push( // отправка байта в фифо с проверкой на то, не полон ли он
    input uint8_t data_in,
    ref uint8_t r_Byte,
    input mStates mStateReturn, // куда вернуться
    ref mStates r_SM_Main,
    ref mStates r_SM_Main_return
);
    r_Byte = data_in;

    r_SM_Main = s_SEND_BYTE_FIFO;
    r_SM_Main_return = mStateReturn;
endtask


package package_types_encoder;
    import package_types::*;

    // typedef uint24_t encoder_t;
    typedef struct packed{
        logic[5:0] max_rib_cnt;      // колво насчитанных зубов на энкодере
        logic[5:0] rib_cnt;          // счетчик текущего зуба энкодера
        logic[18:0] precise_counter;  // точный счетчик между зубами
        logic[18:0] rib_period;       // период между последующими зубами
    } ref_encoder_v4_t;
endpackage
import package_types_encoder::*; // чтобы не подключать во всех модулях

interface interface_do_busy_done;
    logic ndl_do      ;
    logic ndl_done = 0;
    logic busy        ;
endinterface


interface interface_fifo #(parameter
    BUS_SIZE = 8
);
    logic write_clk; // если выбран синхронный фифо - это общий клок
    logic ndl_word_in;
    logic [BUS_SIZE-1: 0] word_in;
    logic fifo_full;
    logic write_reset_n;

    logic read_clk;
    logic ndl_get_word_out = 0;
    logic [BUS_SIZE-1: 0] word_out;
    logic fifo_empty;
    logic read_reset_n;
endinterface


interface interface_map #( WIDTH = $size(uint24_t) );
    logic [WIDTH-1:0] value;    // value: значение для переноса
    logic [WIDTH-1:0] fromLow;  // fromLow: нижняя граница текущего диапазона
    logic [WIDTH-1:0] fromHigh; // fromHigh: верхняя граница текущего диапазона
    logic [WIDTH-1:0] toLow;    // toLow: нижняя граница нового диапазона, в который переносится значение
    logic [WIDTH-1:0] toHigh;   // toHigh: верхняя граница нового диапазона
    logic [WIDTH-1:0] mapped;   // mapped: значение после пропорционального переноса

    // modport modport_interface_map (
    //     input  value, fromLow, fromHigh, toLow, toHigh,
    //     output mapped
    // );
endinterface

interface interface_clk(
    input logic clk
);
endinterface


// Интерфейс шины записи таблиц компенсации от MCU
// tbl_sel: 0=width_list, 1=tof_list, 2=comp_matrix, 3=temp_temperature, 4=temp_comp_tdces, 5=phi, 6=delta
// Формат SPI-пакета: [0] sel (1 байт), [1:2] addr (2 байта LE), [3:6] data (4 байта LE)
interface interface_comp_tbl_wr;
    uint8_t      sel;
    uint16_t     addr;
    uint32_t     data;
    logic        en;
endinterface


`endif // MACHINE_HEADER
