/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache_arb_stage (
	clk,
	reset,
	l2i_request_valid,
	l2i_request,
	l2_ready,
	l2a_request_valid,
	l2a_request,
	l2a_data_from_memory,
	l2a_l2_fill,
	l2a_restarted_flush,
	l2bi_request_valid,
	l2bi_request,
	l2bi_data_from_memory,
	l2bi_stall,
	l2bi_collided_miss,
	l2_pipe_busy,
	mode_resilient,
	l2a_walk,
	l2a_walk_way,
	l2_walk_active
);
	input clk;
	input reset;
	input [0:0] l2i_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [612:0] l2i_request;
	output wire [0:0] l2_ready;
	output reg l2a_request_valid;
	output reg [612:0] l2a_request;
	output reg [255:0] l2a_data_from_memory;
	output reg l2a_l2_fill;
	output reg l2a_restarted_flush;
	input l2bi_request_valid;
	input wire [612:0] l2bi_request;
	input wire [255:0] l2bi_data_from_memory;
	input l2bi_stall;
	input l2bi_collided_miss;
	input l2_pipe_busy;
	input mode_resilient;
	output reg l2a_walk;
	output reg [1:0] l2a_walk_way;
	output wire l2_walk_active;
	wire can_accept_request;
	wire [612:0] grant_request;
	wire [0:0] grant_oh;
	wire restarted_flush;
	// FIX B1/B2: do not accept a new request while the L2 is initializing (tag stage valid walk)
	// or while an earlier request is still in the tag/read/update pipeline. The data array is a
	// multi-cycle serialized SRAM, so the pipeline handles one request at a time.
	// RESILIENT entry flush: when the core enters RESILIENT, walk every set and way of the L2 and
	// write each dirty line back to FRAM, so FRAM holds the current copy of all data. Walk requests
	// go through the normal pipeline as flushes of one specific way. Core requests wait until the
	// walk is done; fills already returning from memory (l2bi) still have priority.
	reg mode_resilient_q;
	reg walk_active;
	reg [8:0] walk_idx;
	wire walk_issue;
	assign l2_walk_active = walk_active;
	assign walk_issue = walk_active && !l2bi_request_valid && !l2bi_stall && !l2_pipe_busy;
	always @(posedge clk or posedge reset)
		if (reset) begin
			mode_resilient_q <= 1'b0;
			walk_active <= 1'b0;
			walk_idx <= 9'd0;
		end else begin
			mode_resilient_q <= mode_resilient;
			if (mode_resilient && !mode_resilient_q) begin
				walk_active <= 1'b1;
				walk_idx <= 9'd0;
			end else if (walk_issue) begin
				walk_idx <= walk_idx + 9'd1;
				if (walk_idx == 9'd511)
					walk_active <= 1'b0;
			end
		end
	assign can_accept_request = !l2bi_request_valid && !l2bi_stall && !l2_pipe_busy && !walk_active;
	localparam [2:0] L2REQ_FLUSH = 4;
	assign restarted_flush = l2bi_request[605-:3] == L2REQ_FLUSH;
	genvar request_idx;
	generate
		for (request_idx = 0; request_idx < 1; request_idx = request_idx + 1) begin : handshake_gen
			assign l2_ready[request_idx] = grant_oh[request_idx] && can_accept_request;
		end
	endgenerate
	localparam CORE_ID_WIDTH = 0;
	assign grant_oh[0] = l2i_request_valid[0];
	assign grant_request = l2i_request[0+:613];
	always @(posedge clk) begin
		l2a_data_from_memory <= l2bi_data_from_memory;
		if (l2bi_request_valid) begin
			l2a_request <= l2bi_request;
			l2a_l2_fill <= !l2bi_collided_miss && !restarted_flush;
			l2a_restarted_flush <= restarted_flush;
		end
		else if (walk_issue) begin
			l2a_request <= {4'd0, 3'd0, L2REQ_FLUSH, 1'b0, 19'd0, walk_idx[6:0], {576 {1'b0}}};
			l2a_l2_fill <= 0;
			l2a_restarted_flush <= 0;
		end
		else begin
			l2a_request <= grant_request;
			l2a_l2_fill <= 0;
			l2a_restarted_flush <= 0;
		end
		l2a_walk <= !l2bi_request_valid && walk_issue;
		l2a_walk_way <= walk_idx[8:7];
	end
	always @(posedge clk or posedge reset)
		if (reset)
			l2a_request_valid <= 0;
		else if (l2bi_request_valid)
			l2a_request_valid <= 1;
		else if (walk_issue)
			l2a_request_valid <= 1;
		else if (|l2i_request_valid && can_accept_request)
			l2a_request_valid <= 1;
		else
			l2a_request_valid <= 0;
endmodule
