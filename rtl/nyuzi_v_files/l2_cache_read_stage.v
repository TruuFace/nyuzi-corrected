/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off WIDTHTRUNC */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache_read_stage (
        mode_resilient,
	clk,
	reset,
	l2t_request_valid,
	l2t_request,
	l2t_valid,
	l2t_tag,
	l2t_dirty,
	l2t_l2_fill,
	l2t_restarted_flush,
	l2t_fill_way,
	l2t_data_from_memory,
	l2t_walk,
	l2t_walk_way,
	l2r_walk,
	l2r_bypass_fill,
	l2r_probe_check,
	l2r_fill_done,
	l2r_update_dirty_en,
	l2r_update_dirty_set,
	l2r_update_dirty_value,
	l2r_update_tag_en,
	l2r_update_tag_set,
	l2r_update_tag_valid,
	l2r_update_tag_value,
	l2r_update_lru_en,
	l2r_update_lru_hit_way,
	l2u_write_en,
	l2u_write_addr,
	l2u_write_data,
	l2r_request_valid,
	l2r_request,
	l2r_data,
	l2r_cache_hit,
	l2r_hit_cache_idx,
	l2r_l2_fill,
	l2r_restarted_flush,
	l2r_data_from_memory,
	l2r_store_sync_success,
	l2r_writeback_tag,
	l2r_needs_writeback,
	l2r_perf_l2_miss,
	l2r_perf_l2_hit,
	l2r_data_stall
);
	input clk;
	input reset;
	input l2t_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [612:0] l2t_request;
	input [0:3] l2t_valid;
	input wire [75:0] l2t_tag;
	input [0:3] l2t_dirty;
	input l2t_l2_fill;
	input l2t_restarted_flush;
	input wire [1:0] l2t_fill_way;
	input wire [255:0] l2t_data_from_memory;
	input l2t_walk;
	input wire [1:0] l2t_walk_way;
	output reg l2r_walk;
	output reg l2r_bypass_fill;
	output reg l2r_probe_check;
	output reg l2r_fill_done;
	output wire [3:0] l2r_update_dirty_en;
	output wire [6:0] l2r_update_dirty_set;
	output wire l2r_update_dirty_value;
	output wire [3:0] l2r_update_tag_en;
	output wire [6:0] l2r_update_tag_set;
	output wire l2r_update_tag_valid;
	output wire [18:0] l2r_update_tag_value;
	output wire l2r_update_lru_en;
	output wire [1:0] l2r_update_lru_hit_way;
	input l2u_write_en;
	input [8:0] l2u_write_addr;
	input wire [255:0] l2u_write_data;
	output wire l2r_request_valid;
	output reg [612:0] l2r_request;
	output wire [255:0] l2r_data;
	output reg l2r_cache_hit;
    input wire mode_resilient;
	output reg [8:0] l2r_hit_cache_idx;
	output reg l2r_l2_fill;
	output reg l2r_restarted_flush;
	output reg [255:0] l2r_data_from_memory;
	output reg l2r_store_sync_success;
	output reg [18:0] l2r_writeback_tag;
	output reg l2r_needs_writeback;
	output reg l2r_perf_l2_miss;
	output reg l2r_perf_l2_hit;
	output wire l2r_data_stall;
	localparam TOTAL_THREADS = 8;
	localparam GLOBAL_THREAD_IDX_WIDTH = 3;
	reg [25:0] load_sync_address [0:7];
	reg load_sync_address_valid [0:7];
	wire can_store_sync;
	wire [3:0] hit_way_oh;
	wire cache_hit;
	wire [1:0] hit_way_idx;
	wire [8:0]   read_address;
	wire [255:0] sram_read_data;
	wire         sram_read_valid;
	wire         sram_busy;
	reg          valid_no_data_r;
	wire load;
	wire store;
	wire update_dirty;
	wire update_tag;
	wire flush_first_pass;
	wire [1:0] writeback_way;
	wire hit_or_miss;
	wire dinvalidate;
	wire [1:0] tag_update_way;
	wire [2:0] request_sync_slot;
	localparam [2:0] L2REQ_LOAD = 0;
	localparam [2:0] L2REQ_LOAD_SYNC = 1;
	assign load = (l2t_request[605-:3] == L2REQ_LOAD) || (l2t_request[605-:3] == L2REQ_LOAD_SYNC);
	localparam [2:0] L2REQ_STORE = 2;
	localparam [2:0] L2REQ_STORE_SYNC = 3;
	assign store = (l2t_request[605-:3] == L2REQ_STORE) || (l2t_request[605-:3] == L2REQ_STORE_SYNC);
	localparam [2:0] L2REQ_FLUSH = 4;
	assign writeback_way = (l2t_request[605-:3] == L2REQ_FLUSH ? hit_way_idx : l2t_fill_way);
	localparam [2:0] L2REQ_DINVALIDATE = 6;
	assign dinvalidate = l2t_request[605-:3] == L2REQ_DINVALIDATE;
	genvar way_idx;
	// RESILIENT, Austin's design (FIX R3 replaced; see FIXES.md):
	//  - walk: a flush of one specific way (entry flush), addressed by set and way, not by tag.
	//  - bypass: a data-cache load in RESILIENT always misses, so its data comes from FRAM. When the
	//    FRAM data returns (fill pass) it is not allocated in the L2. If the L2 also holds that line,
	//    the L2 copy is read and compared with the FRAM copy (probe); a mismatch is an error.
	//  - fill_dup: a fill whose line is already in the L2 (possible when a bypass fill outlives the
	//    mode) is served from the L2 copy, which may be newer, and does not allocate a second way.
	wire [3:0] tag_match_oh;
	wire raw_hit;
	wire dload;
	wire bypass;
	wire bypass_fill;
	wire fill_dup;
	wire alloc_fill;
	localparam [0:0] CT_DCACHE = 1'b1;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : hit_way_gen
			assign tag_match_oh[way_idx] = (l2t_request[601-:19] == l2t_tag[(3 - way_idx) * 19+:19]) && l2t_valid[way_idx];
			assign hit_way_oh[way_idx] = l2t_walk ? ((l2t_walk_way == way_idx) && l2t_valid[way_idx]) : tag_match_oh[way_idx];
		end
	endgenerate
	assign raw_hit = |hit_way_oh;
	assign dload = (l2t_request[605-:3] == L2REQ_LOAD) && (l2t_request[602] == CT_DCACHE);
	assign bypass = mode_resilient && dload && !l2t_walk;
	assign bypass_fill = l2t_l2_fill && bypass;
	assign fill_dup = l2t_l2_fill && !bypass && raw_hit;
	assign alloc_fill = l2t_l2_fill && !bypass && !raw_hit;
	assign cache_hit = l2t_request_valid && ((raw_hit && !bypass && !l2t_l2_fill) || fill_dup);
	oh_to_idx #(.NUM_SIGNALS(4)) oh_to_idx_hit_way(
		.one_hot(hit_way_oh),
		.index(hit_way_idx)
	);
	assign read_address = {(alloc_fill ? l2t_fill_way : hit_way_idx), l2t_request[582-:7]};
	l2_data_1024x32_quad sram_l2_data(
		.clk       (clk),
		.reset     (reset),
		.read_en   (l2t_request_valid && (cache_hit || alloc_fill || (bypass_fill && raw_hit))),
		.read_addr (read_address),
		.read_data (sram_read_data),
		.read_valid(sram_read_valid),
		.write_en  (l2u_write_en),
		.write_addr(l2u_write_addr),
		.write_data(l2u_write_data),
		.busy      (sram_busy)
	);
	assign l2r_data          = sram_read_data;
	assign l2r_request_valid = sram_read_valid || valid_no_data_r;
	assign l2r_data_stall    = sram_busy;
	assign flush_first_pass = (l2t_request[605-:3] == L2REQ_FLUSH) && !l2t_restarted_flush;
	assign update_dirty = l2t_request_valid && (alloc_fill || (cache_hit && (store || flush_first_pass)));
	assign l2r_update_dirty_set = l2t_request[582-:7];
	// Stores in RESILIENT are written through to FRAM, so the line stays clean.
	assign l2r_update_dirty_value = store && !mode_resilient;
	genvar dirty_update_idx;
	generate
		for (dirty_update_idx = 0; dirty_update_idx < 4; dirty_update_idx = dirty_update_idx + 1) begin : dirty_update_gen
			function automatic [1:0] sv2v_cast_2;
				input reg [1:0] inp;
				sv2v_cast_2 = inp;
			endfunction
			assign l2r_update_dirty_en[dirty_update_idx] = update_dirty && (alloc_fill ? l2t_fill_way == sv2v_cast_2(dirty_update_idx) : hit_way_oh[dirty_update_idx]);
		end
	endgenerate
	assign update_tag = l2t_request_valid && (alloc_fill || (cache_hit && dinvalidate));
	assign tag_update_way = (alloc_fill ? l2t_fill_way : hit_way_idx);
	genvar tag_idx;
	generate
		for (tag_idx = 0; tag_idx < 4; tag_idx = tag_idx + 1) begin : tag_update_gen
			function automatic [1:0] sv2v_cast_2;
				input reg [1:0] inp;
				sv2v_cast_2 = inp;
			endfunction
			assign l2r_update_tag_en[tag_idx] = update_tag && (tag_update_way == sv2v_cast_2(tag_idx));
		end
	endgenerate
	assign l2r_update_tag_set = l2t_request[582-:7];
	assign l2r_update_tag_valid = !dinvalidate;
	assign l2r_update_tag_value = l2t_request[601-:19];
	assign l2r_update_lru_en = cache_hit && (load || store);
	assign l2r_update_lru_hit_way = hit_way_idx;
	function automatic [2:0] sv2v_cast_3;
		input reg [2:0] inp;
		sv2v_cast_3 = inp;
	endfunction
	assign request_sync_slot = sv2v_cast_3({l2t_request[612-:4], l2t_request[608-:3]});
	assign can_store_sync = ((load_sync_address[request_sync_slot] == {l2t_request[601-:19], l2t_request[582-:7]}) && load_sync_address_valid[request_sync_slot]) && (l2t_request[605-:3] == L2REQ_STORE_SYNC);
	assign hit_or_miss = (l2t_request_valid && (((l2t_request[605-:3] == L2REQ_STORE) || can_store_sync) || (l2t_request[605-:3] == L2REQ_LOAD))) && !l2t_l2_fill && !l2t_walk;
	// FIX B2: the L2 data array is a serialized SRAM that returns data several cycles after
	// read_en. The request metadata used to be re-registered every cycle, so by the time
	// read_valid arrived l2r_l2_fill/l2r_cache_hit/l2r_request described a different (idle)
	// cycle and the fill was never written or answered. Capture the metadata once, when the
	// request is accepted, and hold it until the next request (the arbiter only lets one
	// request into the pipeline at a time).
	always @(posedge clk)
		if (l2t_request_valid) begin
			l2r_request <= l2t_request;
			l2r_cache_hit <= cache_hit;
			l2r_l2_fill <= alloc_fill || bypass_fill;
			l2r_fill_done <= l2t_l2_fill;
			l2r_bypass_fill <= bypass_fill;
			l2r_probe_check <= bypass_fill && raw_hit;
			l2r_walk <= l2t_walk;
			l2r_writeback_tag <= l2t_tag[(3 - writeback_way) * 19+:19];
			l2r_needs_writeback <= l2t_dirty[writeback_way] && l2t_valid[writeback_way] && !bypass_fill && !fill_dup;
			l2r_data_from_memory <= l2t_data_from_memory;
			l2r_hit_cache_idx <= read_address;
			l2r_restarted_flush <= l2t_restarted_flush;
		end
	always @(posedge clk or posedge reset)
		if (reset) begin
			begin : sv2v_autoblock_14
				reg signed [31:0] i;
				for (i = 0; i < TOTAL_THREADS; i = i + 1)
					begin
						load_sync_address_valid[i] <= 1'b0;
						load_sync_address[i] <= {26 {1'sb0}};
					end
			end
			l2r_perf_l2_hit <= 1'b0;
			l2r_perf_l2_miss <= 1'b0;
			valid_no_data_r <= 1'b0;
			l2r_store_sync_success <= 1'b0;
		end
		else begin
			valid_no_data_r <= l2t_request_valid && !(cache_hit || alloc_fill || (bypass_fill && raw_hit));
			if (l2t_request_valid && (cache_hit || l2t_l2_fill)) begin
				case (l2t_request[605-:3])
					L2REQ_LOAD_SYNC: begin
						load_sync_address[request_sync_slot] <= {l2t_request[601-:19], l2t_request[582-:7]};
						load_sync_address_valid[request_sync_slot] <= 1;
					end
					L2REQ_STORE, L2REQ_STORE_SYNC:
						if ((l2t_request[605-:3] == L2REQ_STORE) || can_store_sync) begin : sv2v_autoblock_15
							reg signed [31:0] entry_idx;
							for (entry_idx = 0; entry_idx < TOTAL_THREADS; entry_idx = entry_idx + 1)
								if (load_sync_address[entry_idx] == {l2t_request[601-:19], l2t_request[582-:7]})
									load_sync_address_valid[entry_idx] <= 0;
						end
					default:
						;
				endcase
				l2r_store_sync_success <= can_store_sync;
			end
			else
				l2r_store_sync_success <= 0;
			l2r_perf_l2_miss <= hit_or_miss && !(|hit_way_oh);
			l2r_perf_l2_hit <= hit_or_miss && |hit_way_oh;
		end
endmodule
