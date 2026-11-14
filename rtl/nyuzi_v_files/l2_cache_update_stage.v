/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off WIDTHEXPAND */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache_update_stage (
	clk,
	reset,
	mode_resilient,
	l2r_request_valid,
	l2r_request,
	l2r_data,
	l2r_cache_hit,
	l2r_hit_cache_idx,
	l2r_l2_fill,
	l2r_restarted_flush,
	l2r_data_from_memory,
	l2r_store_sync_success,
	l2r_needs_writeback,
	l2r_walk,
	l2r_bypass_fill,
	l2r_probe_check,
	l2u_probe_error,
	l2u_writethrough,
	l2u_write_en,
	l2u_write_addr,
	l2u_write_data,
	l2_response_valid,
	l2_response
);
	input clk;
	input reset;
	input wire mode_resilient;
	input l2r_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [612:0] l2r_request;
	input wire [255:0] l2r_data;
	input l2r_cache_hit;
	input wire [8:0] l2r_hit_cache_idx;
	input l2r_l2_fill;
	input l2r_restarted_flush;
	input wire [255:0] l2r_data_from_memory;
	input l2r_store_sync_success;
	input l2r_needs_writeback;
	input l2r_walk;
	input l2r_bypass_fill;
	input l2r_probe_check;
	output wire l2u_probe_error;
	output wire l2u_writethrough;
	output wire l2u_write_en;
	output wire [8:0] l2u_write_addr;
	output wire [255:0] l2u_write_data;
	output reg l2_response_valid;
	output reg [549:0] l2_response;
	wire [255:0] original_data;
	wire update_data;
	reg [2:0] response_type;
	wire completed_flush;
	assign original_data = (l2r_l2_fill ? l2r_data_from_memory : l2r_data);
	localparam [2:0] L2REQ_STORE = 2;
	localparam [2:0] L2REQ_STORE_SYNC = 3;
	assign update_data = (l2r_request[605-:3] == L2REQ_STORE) || ((l2r_request[605-:3] == L2REQ_STORE_SYNC) && l2r_store_sync_success);
	genvar byte_lane;
	generate
		for (byte_lane = 0; byte_lane < CACHE_LINE_BYTES; byte_lane = byte_lane + 1) begin : lane_mask_gen
			assign l2u_write_data[byte_lane * 8+:8] = (l2r_request[512 + byte_lane] && update_data ? l2r_request[byte_lane * 8+:8] : original_data[byte_lane * 8+:8]);
		end
	endgenerate
	// FIX R3: fills and store hits are written in every mode (RESILIENT dropped them, losing stores).
	// A RESILIENT bypass fill returns FRAM data to the core without allocating it in the L2.
	// A probe also rewrites the L2 copy with the FRAM data, so a mismatched (corrupted) L2 line is
	// repaired and is not served after the core leaves RESILIENT. With no mismatch it rewrites the same data.
	assign l2u_write_en = l2r_request_valid && ((l2r_l2_fill && !l2r_bypass_fill) || l2r_probe_check || (l2r_cache_hit && ((l2r_request[605-:3] == L2REQ_STORE) || (l2r_request[605-:3] == L2REQ_STORE_SYNC))));
	// RESILIENT probe: the L2 copy of a line that was just read from FRAM must match it.
	assign l2u_probe_error = l2r_request_valid && l2r_probe_check && (l2r_data != l2r_data_from_memory);
	// RESILIENT write-through: a store that updates the L2 is also written to FRAM right away.
	assign l2u_writethrough = l2u_write_en && mode_resilient && update_data;
	assign l2u_write_addr = l2r_hit_cache_idx;
	localparam [2:0] L2REQ_DINVALIDATE = 6;
	localparam [2:0] L2REQ_FLUSH = 4;
	localparam [2:0] L2REQ_IINVALIDATE = 5;
	localparam [2:0] L2REQ_LOAD = 0;
	localparam [2:0] L2REQ_LOAD_SYNC = 1;
	localparam [2:0] L2RSP_DINVALIDATE_ACK = 4;
	localparam [2:0] L2RSP_FLUSH_ACK = 2;
	localparam [2:0] L2RSP_IINVALIDATE_ACK = 3;
	localparam [2:0] L2RSP_LOAD_ACK = 0;
	localparam [2:0] L2RSP_STORE_ACK = 1;
	always @(*)
		case (l2r_request[605-:3])
			L2REQ_LOAD, L2REQ_LOAD_SYNC: response_type = L2RSP_LOAD_ACK;
			L2REQ_STORE, L2REQ_STORE_SYNC: response_type = L2RSP_STORE_ACK;
			L2REQ_FLUSH: response_type = L2RSP_FLUSH_ACK;
			L2REQ_IINVALIDATE: response_type = L2RSP_IINVALIDATE_ACK;
			L2REQ_DINVALIDATE: response_type = L2RSP_DINVALIDATE_ACK;
			default: response_type = L2RSP_LOAD_ACK;
		endcase
	assign completed_flush = (l2r_request[605-:3] == L2REQ_FLUSH) && ((l2r_restarted_flush || !l2r_cache_hit) || !l2r_needs_writeback);
	always @(posedge clk or posedge reset)
		if (reset)
			l2_response_valid <= 0;
		else if (l2r_request_valid && !l2r_walk && (((((l2r_cache_hit && (l2r_request[605-:3] != L2REQ_FLUSH)) || l2r_l2_fill) || completed_flush) || (l2r_request[605-:3] == L2REQ_DINVALIDATE)) || (l2r_request[605-:3] == L2REQ_IINVALIDATE)))
			l2_response_valid <= 1;
		else
			l2_response_valid <= 0;
	always @(posedge clk) begin
		l2_response[549] <= (l2r_request[605-:3] == L2REQ_STORE_SYNC ? l2r_store_sync_success : 1'b1);
		l2_response[548-:4] <= l2r_request[612-:4];
		l2_response[544-:3] <= l2r_request[608-:3];
		l2_response[541-:3] <= response_type;
		l2_response[538] <= l2r_request[602];
		l2_response[511-:512] <= l2u_write_data;
		l2_response[537-:26] <= l2r_request[601-:26];
	end
endmodule
