/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module l1_store_queue (
	clk,
	reset,
	sq_store_sync_pending,
	dd_store_en,
	dd_flush_en,
	dd_membar_en,
	dd_iinvalidate_en,
	dd_dinvalidate_en,
	dd_store_addr,
	dd_store_mask,
	dd_store_data,
	dd_store_sync,
	dd_store_thread_idx,
	dd_store_bypass_addr,
	dd_store_bypass_thread_idx,
	sq_store_bypass_mask,
	sq_store_bypass_data,
	sq_store_sync_success,
	storebuf_dequeue_ack,
	storebuf_l2_response_valid,
	storebuf_l2_response_idx,
	storebuf_l2_sync_success,
	sq_dequeue_ready,
	sq_dequeue_addr,
	sq_dequeue_idx,
	sq_dequeue_mask,
	sq_dequeue_data,
	sq_dequeue_sync,
	sq_dequeue_flush,
	sq_dequeue_iinvalidate,
	sq_dequeue_dinvalidate,
	sq_rollback_en,
	sq_wake_bitmap
);
	input clk;
	input reset;
	output wire [7:0] sq_store_sync_pending;
	input dd_store_en;
	input dd_flush_en;
	input dd_membar_en;
	input dd_iinvalidate_en;
	input dd_dinvalidate_en;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [25:0] dd_store_addr;
	input [31:0] dd_store_mask;
	localparam CACHE_LINE_BITS = 256;
	input wire [255:0] dd_store_data;
	input dd_store_sync;
	input wire [2:0] dd_store_thread_idx;
	input wire [25:0] dd_store_bypass_addr;
	input wire [2:0] dd_store_bypass_thread_idx;
	output reg [31:0] sq_store_bypass_mask;
	output reg [255:0] sq_store_bypass_data;
	output reg sq_store_sync_success;
	input storebuf_dequeue_ack;
	input storebuf_l2_response_valid;
	input wire [2:0] storebuf_l2_response_idx;
	input storebuf_l2_sync_success;
	output wire sq_dequeue_ready;
	output wire [25:0] sq_dequeue_addr;
	output wire [2:0] sq_dequeue_idx;
	output wire [31:0] sq_dequeue_mask;
	output wire [255:0] sq_dequeue_data;
	output wire sq_dequeue_sync;
	output wire sq_dequeue_flush;
	output wire sq_dequeue_iinvalidate;
	output wire sq_dequeue_dinvalidate;
	output reg sq_rollback_en;
	output wire [7:0] sq_wake_bitmap;
	reg [7:0] pending_sync;
	reg [7:0] pending_flush;
	reg [7:0] pending_iinvalidate;
	reg [7:0] pending_dinvalidate;
	reg [7:0] pending_request_sent;
	reg [7:0] pending_response_received;
	reg [7:0] pending_sync_success;
	reg [7:0] pending_thread_waiting;
	reg [7:0] pending_valid;
	reg [255:0] pending_data [0:7];
	reg [31:0] pending_mask [0:7];
	reg [25:0] pending_address [0:7];
	reg [7:0] rollback;
	wire [7:0] send_request;
	wire [2:0] send_grant_idx;
	wire [7:0] send_grant_oh;
	wire [255:0] store_write_mask;
	rr_arbiter #(.NUM_REQUESTERS(8)) request_arbiter(
		.request(send_request),
		.update_lru(1'b1),
		.grant_oh(send_grant_oh),
		.clk(clk),
		.reset(reset)
	);
	oh_to_idx #(.NUM_SIGNALS(8)) oh_to_idx_send_grant(
		.index(send_grant_idx),
		.one_hot(send_grant_oh)
	);
	generate
		genvar byte_lane_mask;
		for (byte_lane_mask = 0; byte_lane_mask < CACHE_LINE_BYTES; byte_lane_mask = byte_lane_mask + 1) begin : gen_store_write_mask
			assign store_write_mask[byte_lane_mask * 8+:8] = {8 {dd_store_mask[byte_lane_mask]}};
		end
	endgenerate
	genvar thread_idx;
	generate
		for (thread_idx = 0; thread_idx < 8; thread_idx = thread_idx + 1) begin : thread_store_buf_gen
			wire update_store_entry;
			wire can_write_combine;
			wire store_requested_this_entry;
			wire send_this_cycle;
			wire restarted_sync_request;
			wire got_response_this_entry;
			wire membar_requested_this_entry;
			wire enqueue_cache_control;
			assign send_request[thread_idx] = pending_valid[thread_idx] && !pending_request_sent[thread_idx];
			function automatic [2:0] sv2v_cast_3;
				input reg [2:0] inp;
				sv2v_cast_3 = inp;
			endfunction
			assign store_requested_this_entry = dd_store_en && (dd_store_thread_idx == sv2v_cast_3(thread_idx));
			assign membar_requested_this_entry = dd_membar_en && (dd_store_thread_idx == sv2v_cast_3(thread_idx));
			assign send_this_cycle = send_grant_oh[thread_idx] && storebuf_dequeue_ack;
			assign can_write_combine = (((((((((pending_valid[thread_idx] && (pending_address[thread_idx] == dd_store_addr)) && !pending_flush[thread_idx]) && !pending_iinvalidate[thread_idx]) && !pending_dinvalidate[thread_idx]) && !dd_store_sync) && !pending_request_sent[thread_idx]) && !send_this_cycle) && !dd_flush_en) && !dd_iinvalidate_en) && !dd_dinvalidate_en;
			assign restarted_sync_request = (pending_valid[thread_idx] && pending_response_received[thread_idx]) && pending_sync[thread_idx];
			assign update_store_entry = (store_requested_this_entry && ((!pending_valid[thread_idx] || can_write_combine) || got_response_this_entry)) && !restarted_sync_request;
			assign got_response_this_entry = storebuf_l2_response_valid && (storebuf_l2_response_idx == sv2v_cast_3(thread_idx));
			assign sq_wake_bitmap[thread_idx] = got_response_this_entry && pending_thread_waiting[thread_idx];
			assign enqueue_cache_control = ((dd_store_thread_idx == sv2v_cast_3(thread_idx)) && (!pending_valid[thread_idx] || got_response_this_entry)) && ((dd_flush_en || dd_dinvalidate_en) || dd_iinvalidate_en);
			assign sq_store_sync_pending[thread_idx] = pending_valid[thread_idx] && pending_sync[thread_idx];
			always @(*) begin
				rollback[thread_idx] = 0;
				if ((dd_store_thread_idx == sv2v_cast_3(thread_idx)) && (((dd_flush_en || dd_dinvalidate_en) || dd_iinvalidate_en) || dd_store_en)) begin
					if (dd_store_sync)
						rollback[thread_idx] = !restarted_sync_request;
					else if ((pending_valid[thread_idx] && !can_write_combine) && !got_response_this_entry)
						rollback[thread_idx] = 1;
				end
				else if ((membar_requested_this_entry && pending_valid[thread_idx]) && !got_response_this_entry)
					rollback[thread_idx] = 1;
			end
			always @(posedge clk or posedge reset)
				if (reset) begin
					pending_sync[thread_idx] <= 0;
					pending_flush[thread_idx] <= 0;
					pending_iinvalidate[thread_idx] <= 0;
					pending_dinvalidate[thread_idx] <= 0;
					pending_request_sent[thread_idx] <= 0;
					pending_response_received[thread_idx] <= 0;
					pending_sync_success[thread_idx] <= 0;
					pending_thread_waiting[thread_idx] <= 0;
					pending_valid[thread_idx] <= 0;
					pending_data[thread_idx] <= 0;
					pending_mask[thread_idx] <= 0;
					pending_address[thread_idx] <= 0;
				end
				else begin
					if (((((dd_store_en || dd_flush_en) || dd_membar_en) || dd_iinvalidate_en) || dd_dinvalidate_en) && (dd_store_thread_idx == thread_idx))
						;
					if (((dd_store_en && (dd_store_thread_idx == thread_idx)) && pending_sync[thread_idx]) && pending_valid[thread_idx])
						;
					if (send_this_cycle)
						pending_request_sent[thread_idx] <= 1;
					if (update_store_entry) begin
						pending_data[thread_idx] <= (pending_data[thread_idx] & ~store_write_mask) | (dd_store_data & store_write_mask);
						if (can_write_combine)
							pending_mask[thread_idx] <= pending_mask[thread_idx] | dd_store_mask;
						else
							pending_mask[thread_idx] <= dd_store_mask;
					end
					if (sq_wake_bitmap[thread_idx])
						pending_thread_waiting[thread_idx] <= 0;
					else if (rollback[thread_idx])
						pending_thread_waiting[thread_idx] <= 1;
					if (store_requested_this_entry) begin
						if (restarted_sync_request)
							pending_valid[thread_idx] <= 0;
						else if (update_store_entry && !can_write_combine) begin
							pending_valid[thread_idx] <= 1;
							pending_address[thread_idx] <= dd_store_addr;
							pending_sync[thread_idx] <= dd_store_sync;
							pending_flush[thread_idx] <= 0;
							pending_iinvalidate[thread_idx] <= 0;
							pending_dinvalidate[thread_idx] <= 0;
							pending_request_sent[thread_idx] <= 0;
							pending_response_received[thread_idx] <= 0;
						end
					end
					else if (enqueue_cache_control) begin
						pending_valid[thread_idx] <= 1;
						pending_address[thread_idx] <= dd_store_addr;
						pending_sync[thread_idx] <= 0;
						pending_flush[thread_idx] <= dd_flush_en;
						pending_iinvalidate[thread_idx] <= dd_iinvalidate_en;
						pending_dinvalidate[thread_idx] <= dd_dinvalidate_en;
						pending_request_sent[thread_idx] <= 0;
						pending_response_received[thread_idx] <= 0;
					end
					if ((got_response_this_entry && (!store_requested_this_entry || !update_store_entry)) && !enqueue_cache_control)
						if (pending_sync[thread_idx]) begin
							pending_response_received[thread_idx] <= 1;
							pending_sync_success[thread_idx] <= storebuf_l2_sync_success;
						end
						else
							pending_valid[thread_idx] <= 0;
				end
		end
	endgenerate
	assign sq_dequeue_ready = |send_grant_oh;
	assign sq_dequeue_idx = send_grant_idx;
	assign sq_dequeue_addr = pending_address[send_grant_idx];
	assign sq_dequeue_mask = pending_mask[send_grant_idx];
	assign sq_dequeue_data = pending_data[send_grant_idx];
	assign sq_dequeue_sync = pending_sync[send_grant_idx];
	assign sq_dequeue_flush = pending_flush[send_grant_idx];
	assign sq_dequeue_iinvalidate = pending_iinvalidate[send_grant_idx];
	assign sq_dequeue_dinvalidate = pending_dinvalidate[send_grant_idx];
	always @(posedge clk) begin
		sq_store_bypass_data <= pending_data[dd_store_bypass_thread_idx];
		if (((((dd_store_bypass_addr == pending_address[dd_store_bypass_thread_idx]) && pending_valid[dd_store_bypass_thread_idx]) && !pending_flush[dd_store_bypass_thread_idx]) && !pending_iinvalidate[dd_store_bypass_thread_idx]) && !pending_dinvalidate[dd_store_bypass_thread_idx])
			sq_store_bypass_mask <= pending_mask[dd_store_bypass_thread_idx];
		else
			sq_store_bypass_mask <= 0;
		sq_store_sync_success <= pending_sync_success[dd_store_thread_idx];
	end
	always @(posedge clk or posedge reset)
		if (reset)
			sq_rollback_en <= 1'b0;
		else
			sq_rollback_en <= |rollback;
endmodule
