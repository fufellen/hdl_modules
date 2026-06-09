`ifndef _fifo_single_clock_reg_v2_
`define _fifo_single_clock_reg_v2_

//------------------------------------------------------------------------------
// fifo_single_clock_reg_v2.sv
// published as part of https://github.com/pConst/basic_verilog
// Konstantin Pavlov, pavlovconst@gmail.com
//------------------------------------------------------------------------------

// INFO ------------------------------------------------------------------------
//  Single-clock FIFO buffer implementation, also known as "queue"
//
//  Features:
//  - single clock operation
//  - configurable depth and data width
//  - one write- and one read- port in "FWFT" or "normal" mode
//  - protected against overflow and underflow
//  - simultaneous read and write operations supported BUT:
//        only read will happen if simultaneous rw from full fifo
//        only write will happen if simultaneous rw from empty fifo
//        Always honor empty and full flags!


module fifo_single_clock_reg_v2 #( parameter
    FWFT_MODE = "TRUE",             // "TRUE"  - first word fall-trrough" mode
        // "FALSE" - normal fifo mode
    DEPTH = 8,                      // max elements count == DEPTH, DEPTH MUST be power of 2
    DEPTH_W = $clog2(DEPTH) + 1,    // elements counter width, extra bit to store // запас битности + 1, чтобы cnt мог быть сравнен с DEPTH
        // "fifo full" state, see cnt[] variable comments

    DATA_W = 8                    // data field width
)(
    input
        clk,
        nrst,                     // inverted reset
        w_req,
        r_req,

        [DATA_W-1:0]
            w_data,
    
    output
        logic
            empty,
            full,
            fail, // чтение при пустом или запись при полном

        logic [DATA_W-1:0] r_data,

        logic [DEPTH_W-1:0] cnt = 0, // helper port
        logic [DEPTH_W-1:0] w_ptr = 0, // write pointer
        logic [DEPTH_W-1:0] r_ptr = 0,  // read pointer
        logic [DEPTH_W-2:0] words_stored // размерность специально подобрана такая - работаем на циклическом переходе
);

    // todo
    // if(w_ptr > r_ptr)
    //     num_words <= w_ptr - r_ptr;
    // else
    //     num_words <= DEPTH - r_ptr +  w_ptr;
assign words_stored = w_ptr - r_ptr;

logic [DEPTH-1:0][DATA_W-1:0] data = '{default: 0}; // fifo data

// data output buffer for normal fifo mode
logic [DATA_W-1:0] data_buf = '0;

always_ff @(posedge clk) begin
    integer i;
    if (!nrst) begin
        // data <= '0; // это память, если всю разом присваивать - нет таких ресурсов
        w_ptr <= '0;
        r_ptr <= '0;
        cnt <= '0;
        data_buf <= '0;
    end
    else
        unique case ({w_req, r_req})
            2'b00: ; // nothing

            2'b01: begin  // reading out
                if(!empty) begin
                    r_ptr <= inc_ptr(r_ptr);
                    cnt <= cnt - 1;
                    data_buf <= data[r_ptr];
                end
            end

            2'b10: begin  // writing in
                if(!full) begin
                    w_ptr <= inc_ptr(w_ptr);
                    data[w_ptr] <= w_data;
                    cnt <= cnt + 1;
                end
            end

            2'b11: begin  // simultaneously reading and writing
                if(empty) begin
                    w_ptr <= inc_ptr(w_ptr);
                    data[w_ptr] <= w_data;
                    cnt <= cnt + 1;
                end 
                else 
                    if(full) begin
                        r_ptr <= inc_ptr(r_ptr);
                        cnt <= cnt - 1;

                        data_buf <= data[r_ptr];
                    end 
                    else begin
                        w_ptr <= inc_ptr(w_ptr);
                        data[w_ptr] <= w_data;
                        //cnt[DEPTH_W-1:0] <=  // data counter does not change here

                        r_ptr <= inc_ptr(r_ptr);
                        //cnt[DEPTH_W-1:0] <=  // data counter does not change here
                        data_buf <= data[r_ptr];
                    end
            end
        endcase
end

always_comb begin
    empty = !cnt;
    full = cnt == DEPTH;

    if( FWFT_MODE == "TRUE" )    // first-word fall-through mode
        r_data = (!empty) ? data[r_ptr] : '0;
    else    // normal mode
        r_data = data_buf;

    fail = ( empty && r_req ) || ( full && w_req );
end

function [DEPTH_W-1:0] inc_ptr (
    input [DEPTH_W-1:0] ptr
);
    inc_ptr = (ptr == DEPTH-1) ? '0 : ptr + 1;
endfunction

endmodule

`endif // _fifo_single_clock_reg_v2_