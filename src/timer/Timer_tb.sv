`include "../timer/timer.sv"

module timer_tb();

	reg clk = 0; always #1 clk <= ~clk;

    logic wd_tmr, timer_event_stb, reset = 0;
    logic [23:0] period = 1;
    timer #( 
        .TIMER_TYPE("ONE_PERIOD"),
        .PERIOD(100)
    ) obj_timer (
        .clk(clk),
        .reset(reset),
        // .reset(timer_event_stb),
        .pause(),
        .period(period),
        .timer_event_stb(timer_event_stb),
        .cnt(),
        .period_q1()
    );

    initial begin
        // @(posedge timer_event_stb);

        repeat(10)@(posedge clk);
        @(posedge clk);
        period <= 5;
        reset <= 1;
        @(posedge clk);
        reset <= 0;

        repeat(10)@(posedge clk);
        @(posedge clk);
        period <= 0;
        reset <= 1;
        @(posedge clk);
        reset <= 0;

        repeat(10)@(posedge clk);
        @(posedge clk);
        period <= 10;
        reset <= 1;
        @(posedge clk);
        reset <= 0;

    end

endmodule