/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache_pending_miss_cam (
	clk,
	reset,
	request_valid,
	request_addr,
	enqueue_fill_request,
	l2r_l2_fill,
	duplicate_request
);
	parameter QUEUE_SIZE = 16;
	parameter QUEUE_ADDR_WIDTH = $clog2(QUEUE_SIZE);
	input clk;
	input reset;
	input request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 6;
	input wire [25:0] request_addr;
	input enqueue_fill_request;
	input l2r_l2_fill;
	output wire duplicate_request;
	wire [QUEUE_ADDR_WIDTH - 1:0] cam_hit_entry;
	wire cam_hit;
	reg [QUEUE_SIZE - 1:0] empty_entries;
	wire [QUEUE_SIZE - 1:0] next_empty_oh;
	wire [QUEUE_ADDR_WIDTH - 1:0] next_empty;
	function automatic signed [QUEUE_SIZE - 1:0] sv2v_cast_6D909_signed;
		input reg signed [QUEUE_SIZE - 1:0] inp;
		sv2v_cast_6D909_signed = inp;
	endfunction
	assign next_empty_oh = empty_entries & ~(empty_entries - sv2v_cast_6D909_signed(1));
	oh_to_idx #(.NUM_SIGNALS(QUEUE_SIZE)) oh_to_idx_next_empty(
		.one_hot(next_empty_oh),
		.index(next_empty)
	);
	assign duplicate_request = cam_hit && !l2r_l2_fill;
	cam #(
		.NUM_ENTRIES(QUEUE_SIZE),
		.KEY_WIDTH(26)
	) cam_pending_miss(
		.clk(clk),
		.reset(reset),
		.lookup_key(request_addr),
		.lookup_idx(cam_hit_entry),
		.lookup_hit(cam_hit),
		.update_en(request_valid && (cam_hit ? l2r_l2_fill : enqueue_fill_request)),
		.update_key(request_addr),
		.update_idx((cam_hit ? cam_hit_entry : next_empty)),
		.update_valid((cam_hit ? !l2r_l2_fill : enqueue_fill_request))
	);
	always @(posedge clk or posedge reset)
		if (reset)
			empty_entries <= {QUEUE_SIZE {1'b1}};
		else if (cam_hit & l2r_l2_fill)
			empty_entries[cam_hit_entry] <= 1'b1;
		else if (!cam_hit && enqueue_fill_request)
			empty_entries[next_empty] <= 1'b0;
endmodule
