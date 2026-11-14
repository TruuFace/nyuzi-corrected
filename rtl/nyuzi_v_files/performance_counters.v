/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module performance_counters (
	clk,
	reset,
	perf_events,
	perf_event_select,
	perf_event_count
);
	parameter NUM_EVENTS = 1;
	parameter EVENT_IDX_WIDTH = $clog2(NUM_EVENTS);
	parameter NUM_COUNTERS = 2;
	parameter COUNTER_IDX_WIDTH = $clog2(NUM_COUNTERS);
	input clk;
	input reset;
	input [NUM_EVENTS - 1:0] perf_events;
	input [(NUM_COUNTERS * EVENT_IDX_WIDTH) - 1:0] perf_event_select;
	output reg [(NUM_COUNTERS * 64) - 1:0] perf_event_count;
	always @(posedge clk or posedge reset) begin : update
		if (reset) begin : sv2v_autoblock_19
			reg signed [31:0] i;
			for (i = 0; i < NUM_COUNTERS; i = i + 1)
				perf_event_count[i * 64+:64] <= 0;
		end
		else begin : sv2v_autoblock_20
			reg signed [31:0] i;
			for (i = 0; i < NUM_COUNTERS; i = i + 1)
				if (perf_events[perf_event_select[i * EVENT_IDX_WIDTH+:EVENT_IDX_WIDTH]])
					perf_event_count[i * 64+:64] <= perf_event_count[i * 64+:64] + 1;
		end
	end
endmodule
