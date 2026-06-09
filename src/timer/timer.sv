`ifndef _TIMER_
`define _TIMER_

/*
	todo нарисовать ascii кодом поведение таймера
	timer_event_stb		________________/\________
	cnt					0 1 2 3 4 5 6 8 9  0 1 2 3

	todo при периоде равном единице - он не считает
	оно и логично, между последовательными событиями (стробами)
	должно пройти время - период
	если период установлен в 2, то стробы будут идти через один, т.е. получится делитель входной частоты на 2
	а если период равен единице - то непонятно, что делать
	похоже, что решение - напрямую коммутировать тактовый сигнал на выход (но непонятно, как это будет синтезироваться)
*/
module timer #(parameter
	TIMER_TYPE = "SIMPLE", // "ONE_PERIOD"
	PERIOD = 1,
	SIZE_BUS = $clog2(PERIOD + 1), // до какого значения должен досчитывать таймер
	type timer_t = logic [SIZE_BUS-1:0]
)(
	input
		clk,               
		reset = 0,
		pause = 0,
		timer_t
			period, // ccr

	output 
		logic 
			timer_event_stb,
		timer_t 
			cnt = 0,
			period_q1 = 0 // замена latched_ccr
);
	timer_t period_lcl;
	logic timer_event_stb_lcl = 0; 

	always_comb begin
		period_lcl = (period < 2) ? 2 : period; // иначе таймер ловит дедлок
		// timer_event_stb = (period == 1) ? 1 : timer_event_stb_lcl; // иначе таймер держит единицу в событиях
		timer_event_stb = timer_event_stb_lcl; // иначе таймер держит единицу в событиях
	end

	always_ff @(posedge clk) begin
		timer_event_stb_lcl <= 0;
		
		if(reset) begin
			period_q1 <= period_lcl;
			cnt <= 0;
		end
		else begin
			if(!pause) begin
				if (period_q1) begin
					if(cnt < period_q1 - 1)
						cnt <= cnt + 1;
					else begin
						cnt <= 0;
						if(TIMER_TYPE == "ONE_PERIOD")
							cnt <= period_q1; // перестаем считать пока не будет сброса
					end
				end
				else
					cnt <= 0; // если период равен нулю - не считаем
			end

			
			if(timer_event_stb_lcl) begin
				period_q1 <= period_lcl;
				if(TIMER_TYPE == "ONE_PERIOD")
					cnt <= period_lcl; // перестаем считать пока не будет сброса
				else
					cnt <= 0; // начало нового периода, иначе продолжит считать если новый период больше
			end // изменение состояния только при проходе периода

			if(period_q1) begin
				if(cnt == period_q1 - 2)
					timer_event_stb_lcl <= 1; // штатное срабатывание таймера
			end
			else
				period_q1 <= period_lcl; // постоянный поиск ненулевого периода
		end
	end

endmodule //timer

`endif //_TIMER_