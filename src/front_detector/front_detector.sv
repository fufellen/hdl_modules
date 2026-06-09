`ifndef _front_detector_
`define _front_detector_

// needle generator on front and backfront signal
// может использоваться для синхронизации при пересечении сигналом тактовых доменов (e.g SPI slave) // при is_fast == 0
module front_detector #(
    parameter
        busSize = 1,
        is_fast = 1 // без регистра - синхронизатора
        //todo добавить опцию входной синхронизации (опциональный входной триггер) 
)(
    input clk,                   // тактирование модуля    
    input [busSize-1:0] i_raw_wire,                   // 

    output logic[busSize-1:0] needle_change_detected,
    output logic[busSize-1:0] needle_front_detected,
    output logic[busSize-1:0] needle_backfront_detected
);

logic [busSize-1:0] cur_state;
logic [busSize-1:0] last_state = 0;

// assign cur_state = i_raw_wire; // todo сделано, чтобы не менять внешние имена
always_ff @(posedge clk) begin
    cur_state <= i_raw_wire;
    last_state <= cur_state;
end

generate
    if(is_fast) begin // комбинационная логика (быстрее - плохие слаки (200МГц))

        always_comb begin
            needle_front_detected = ~last_state & cur_state;
            needle_backfront_detected = last_state & ~cur_state;
            needle_change_detected = last_state ^ cur_state;
        end

    end
    else begin // последовательная логика (медленнее - лучше слаки)

        always_ff @(posedge clk) begin
            needle_front_detected <= ~last_state & cur_state;
            needle_backfront_detected <= last_state & ~cur_state;
            needle_change_detected <= last_state ^ cur_state;
        end

    end
endgenerate

// assign needle_change_detected = needle_backfront_detected | needle_front_detected;

endmodule

`endif  //_front_detector_