`ifndef _Clock_divider_ 
`define _Clock_divider_

module clock_divider #(parameter 
    DIVISOR = 2,
    INIT_VAL = 0
)(
    input clock_in,
    output logic clock_out
);
    localparam BUS_SIZE = $clog2(DIVISOR);
    logic [BUS_SIZE-1:0] cnt;

    generate
        if (DIVISOR < 2)
            assign clock_out = clock_in;
        else begin
            initial clock_out = 0;
            initial cnt = INIT_VAL;

            always @(posedge clock_in) begin
                cnt <= cnt + 1;
                if(cnt >= DIVISOR - 1) 
                    cnt <= 0;
                clock_out <= (cnt < DIVISOR/2) ? 1 : 0;
            end
        end
    endgenerate

endmodule

`endif  //_Clock_divider_