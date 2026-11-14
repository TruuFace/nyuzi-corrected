/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module l1_load_miss_queue (
	clk,
	reset,
	cache_miss,
	cache_miss_addr,
	cache_miss_thread_idx,
	cache_miss_sync,
	dequeue_ready,
	dequeue_ack,
	dequeue_addr,
	dequeue_idx,
	dequeue_sync,
	l2_response_valid,
	l2_response_idx,
	wake_bitmap
);
	input clk;
	input reset;
	input cache_miss;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [25:0] cache_miss_addr;
	input wire [2:0] cache_miss_thread_idx;
	input cache_miss_sync;
	output wire dequeue_ready;
	input dequeue_ack;
	output wire [25:0] dequeue_addr;
	output wire [2:0] dequeue_idx;
	output wire dequeue_sync;
	input l2_response_valid;
	input wire [2:0] l2_response_idx;
	output wire [7:0] wake_bitmap;
	reg [7:0] valid;
	reg [7:0] request_sent;
	reg [7:0] waiting_threads [0:7];
	reg [25:0] address [0:7];
	reg [7:0] sync;
	wire [7:0] collided_miss_oh;
	wire [7:0] miss_thread_oh;
	wire request_unique;
	wire [7:0] send_grant_oh;
	wire [7:0] arbiter_request;
	wire [2:0] send_grant_idx;
	idx_to_oh #(.NUM_SIGNALS(8)) idx_to_oh_miss_thread(
		.index(cache_miss_thread_idx),
		.one_hot(miss_thread_oh)
	);
	rr_arbiter #(.NUM_REQUESTERS(8)) request_arbiter(
		.request(arbiter_request),
		.update_lru(1'b1),
		.grant_oh(send_grant_oh),
		.clk(clk),
		.reset(reset)
	);
	oh_to_idx #(.NUM_SIGNALS(8)) oh_to_idx_send_grant(
		.index(send_grant_idx),
		.one_hot(send_grant_oh)
	);
	assign dequeue_ready = |arbiter_request;
	assign dequeue_addr = address[send_grant_idx];
	assign dequeue_idx = send_grant_idx;
	assign dequeue_sync = sync[send_grant_idx];
	assign request_unique = !(|collided_miss_oh);
	assign wake_bitmap = (l2_response_valid ? waiting_threads[l2_response_idx] : 8'd0);
	genvar wait_entry;
	generate
		for (wait_entry = 0; wait_entry < 8; wait_entry = wait_entry + 1) begin : wait_logic_gen
			assign collided_miss_oh[wait_entry] = ((valid[wait_entry] && (address[wait_entry] == cache_miss_addr)) && !sync[wait_entry]) && !cache_miss_sync;
			assign arbiter_request[wait_entry] = valid[wait_entry] && !request_sent[wait_entry];
			function automatic [2:0] sv2v_cast_3;
				input reg [2:0] inp;
				sv2v_cast_3 = inp;
			endfunction
			always @(posedge clk or posedge reset)
				if (reset) begin
					valid[wait_entry] <= 0;
					request_sent[wait_entry] <= 0;
					waiting_threads[wait_entry] <= 0;
					address[wait_entry] <= 0;
					sync[wait_entry] <= 0;
				end
				else begin
					if (dequeue_ack && send_grant_oh[wait_entry])
						request_sent[wait_entry] <= 1;
					else if ((cache_miss && miss_thread_oh[wait_entry]) && request_unique) begin
						waiting_threads[wait_entry] <= miss_thread_oh;
						valid[wait_entry] <= 1;
						address[wait_entry] <= cache_miss_addr;
						request_sent[wait_entry] <= 0;
						sync[wait_entry] <= cache_miss_sync;
					end
					else if (l2_response_valid && (l2_response_idx == sv2v_cast_3(wait_entry)))
						valid[wait_entry] <= 0;
					if (cache_miss && collided_miss_oh[wait_entry])
						waiting_threads[wait_entry] <= waiting_threads[wait_entry] | miss_thread_oh;
				end
		end
	endgenerate
endmodule
