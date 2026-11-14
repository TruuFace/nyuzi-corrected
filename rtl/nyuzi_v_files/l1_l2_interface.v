/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off PINMISSING */
/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDGENVAR */
/* verilator lint_off BLKSEQ */
/* END AUTO VERILATOR LINT WAIVERS */
module l1_l2_interface (
	clk,
	reset,
	l2_ready,
	l2_response_valid,
	l2_response,
	execution_mode,
	mode_normal,
	mode_protected,
	mode_resilient,
	l2i_request_valid,
	l2i_request,
	l2i_icache_lru_fill_en,
	l2i_icache_lru_fill_set,
	l2i_itag_update_en,
	l2i_itag_update_set,
	l2i_itag_update_tag,
	l2i_itag_update_valid,
	sq_store_sync_pending,
	ift_fill_lru,
	ifd_cache_miss,
	ifd_cache_miss_paddr,
	ifd_cache_miss_thread_idx,
	l2i_idata_update_en,
	l2i_idata_update_way,
	l2i_idata_update_set,
	l2i_idata_update_data,
	l2i_dcache_wake_bitmap,
	l2i_icache_wake_bitmap,
	dt_snoop_valid,
	dt_snoop_tag,
	dt_fill_lru,
	l2i_snoop_en,
	l2i_snoop_set,
	l2i_dtag_update_en_oh,
	l2i_dtag_update_set,
	l2i_dtag_update_tag,
	l2i_dtag_update_valid,
	l2i_dcache_lru_fill_en,
	l2i_dcache_lru_fill_set,
	dd_cache_miss,
	dd_cache_miss_addr,
	dd_cache_miss_thread_idx,
	dd_cache_miss_sync,
	dd_store_en,
	dd_flush_en,
	dd_membar_en,
	dd_iinvalidate_en,
	dd_dinvalidate_en,
	dd_store_mask,
	dd_store_addr,
	dd_store_data,
	dd_store_thread_idx,
	dd_store_sync,
	dd_store_bypass_addr,
	dd_store_bypass_thread_idx,
	l2i_ddata_update_en,
	l2i_ddata_update_way,
	l2i_ddata_update_set,
	l2i_ddata_update_data,
	sq_store_bypass_mask,
	sq_store_sync_success,
	sq_store_bypass_data,
	sq_rollback_en,
	l2i_perf_store
);
	parameter CORE_ID = 0;
	input clk;
	input reset;
	input l2_ready;
	input l2_response_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [549:0] l2_response;
	input wire [1:0] execution_mode;
	input wire mode_normal;
	input wire mode_protected;
	input wire mode_resilient;
	output reg l2i_request_valid;
	output reg [612:0] l2i_request;
	output wire l2i_icache_lru_fill_en;
	output wire [3:0] l2i_icache_lru_fill_set;
	output wire [3:0] l2i_itag_update_en;
	output wire [3:0] l2i_itag_update_set;
	localparam ICACHE_TAG_BITS = 22;
	output wire [21:0] l2i_itag_update_tag;
	output wire l2i_itag_update_valid;
	output wire [7:0] sq_store_sync_pending;
	input wire [1:0] ift_fill_lru;
	input wire ifd_cache_miss;
	input wire [25:0] ifd_cache_miss_paddr;
	input wire [2:0] ifd_cache_miss_thread_idx;
	output reg l2i_idata_update_en;
	output reg [1:0] l2i_idata_update_way;
	output reg [3:0] l2i_idata_update_set;
	output reg [255:0] l2i_idata_update_data;
	output wire [7:0] l2i_dcache_wake_bitmap;
	output wire [7:0] l2i_icache_wake_bitmap;
	input wire [0:3] dt_snoop_valid;
	localparam DCACHE_TAG_BITS = 22;
	input wire [87:0] dt_snoop_tag;
	input wire [1:0] dt_fill_lru;
	output wire l2i_snoop_en;
	output wire [3:0] l2i_snoop_set;
	output wire [3:0] l2i_dtag_update_en_oh;
	output wire [3:0] l2i_dtag_update_set;
	output wire [21:0] l2i_dtag_update_tag;
	output wire l2i_dtag_update_valid;
	output wire l2i_dcache_lru_fill_en;
	output wire [3:0] l2i_dcache_lru_fill_set;
	input dd_cache_miss;
	input wire [25:0] dd_cache_miss_addr;
	input wire [2:0] dd_cache_miss_thread_idx;
	input dd_cache_miss_sync;
	input dd_store_en;
	input dd_flush_en;
	input dd_membar_en;
	input dd_iinvalidate_en;
	input dd_dinvalidate_en;
	input [31:0] dd_store_mask;
	input wire [25:0] dd_store_addr;
	input wire [255:0] dd_store_data;
	input wire [2:0] dd_store_thread_idx;
	input dd_store_sync;
	input wire [25:0] dd_store_bypass_addr;
	input wire [2:0] dd_store_bypass_thread_idx;
	output reg l2i_ddata_update_en;
	output reg [1:0] l2i_ddata_update_way;
	output reg [3:0] l2i_ddata_update_set;
	output reg [255:0] l2i_ddata_update_data;
	output wire [31:0] sq_store_bypass_mask;
	output wire sq_store_sync_success;
	output wire [255:0] sq_store_bypass_data;
	output wire sq_rollback_en;
	output reg l2i_perf_store;
	wire [3:0] snoop_hit_way_oh;
	wire [1:0] snoop_hit_way_idx;
	wire [3:0] ifill_way_oh;
	wire [3:0] dupdate_way_oh;
	reg [1:0] dupdate_way_idx;
	wire ack_for_me;
	wire icache_update_en;
	wire dcache_update_en;
	wire dcache_refill_update_en;
	wire dcache_invalidate_update_en;
	wire dcache_refill_allowed;
	reg dcache_store_data_update_en;
	wire dcache_l2_response_valid;
	wire [2:0] dcache_l2_response_idx;
	wire icache_l2_response_valid;
	wire [2:0] icache_l2_response_idx;
	wire storebuf_l2_response_valid;
	wire [2:0] storebuf_l2_response_idx;
	wire [7:0] dcache_miss_wake_bitmap;
	reg storebuf_dequeue_ack;
	wire icache_dequeue_ready;
	reg icache_dequeue_ack;
	wire dcache_dequeue_ready;
	reg dcache_dequeue_ack;
	wire [25:0] dcache_dequeue_addr;
	wire dcache_dequeue_sync;
	wire [25:0] icache_dequeue_addr;
	wire [2:0] dcache_dequeue_idx;
	wire [2:0] icache_dequeue_idx;
	reg response_stage2_valid;
	reg [549:0] response_stage2;
	wire [3:0] dcache_set_stage1;
	wire [3:0] icache_set_stage1;
	wire [3:0] dcache_set_stage2;
	wire [3:0] icache_set_stage2;
	wire [21:0] dcache_tag_stage2;
	wire [21:0] icache_tag_stage2;
	wire storebuf_l2_sync_success;
	wire response_iinvalidate;
	wire response_dinvalidate;
	wire [25:0] sq_dequeue_addr;
	wire [255:0] sq_dequeue_data;
	wire sq_dequeue_dinvalidate;
	wire sq_dequeue_flush;
	wire [2:0] sq_dequeue_idx;
	wire sq_dequeue_iinvalidate;
	wire [31:0] sq_dequeue_mask;
	wire sq_dequeue_ready;
	wire sq_dequeue_sync;
	wire [7:0] sq_wake_bitmap;
	l1_store_queue l1_store_queue(
		.clk(clk),
		.reset(reset),
		.sq_store_sync_pending(sq_store_sync_pending),
		.dd_store_en(dd_store_en),
		.dd_flush_en(dd_flush_en),
		.dd_membar_en(dd_membar_en),
		.dd_iinvalidate_en(dd_iinvalidate_en),
		.dd_dinvalidate_en(dd_dinvalidate_en),
		.dd_store_addr(dd_store_addr),
		.dd_store_mask(dd_store_mask),
		.dd_store_data(dd_store_data),
		.dd_store_sync(dd_store_sync),
		.dd_store_thread_idx(dd_store_thread_idx),
		.dd_store_bypass_addr(dd_store_bypass_addr),
		.dd_store_bypass_thread_idx(dd_store_bypass_thread_idx),
		.sq_store_bypass_mask(sq_store_bypass_mask),
		.sq_store_bypass_data(sq_store_bypass_data),
		.sq_store_sync_success(sq_store_sync_success),
		.storebuf_dequeue_ack(storebuf_dequeue_ack),
		.storebuf_l2_response_valid(storebuf_l2_response_valid),
		.storebuf_l2_response_idx(storebuf_l2_response_idx),
		.storebuf_l2_sync_success(storebuf_l2_sync_success),
		.sq_dequeue_ready(sq_dequeue_ready),
		.sq_dequeue_addr(sq_dequeue_addr),
		.sq_dequeue_idx(sq_dequeue_idx),
		.sq_dequeue_mask(sq_dequeue_mask),
		.sq_dequeue_data(sq_dequeue_data),
		.sq_dequeue_sync(sq_dequeue_sync),
		.sq_dequeue_flush(sq_dequeue_flush),
		.sq_dequeue_iinvalidate(sq_dequeue_iinvalidate),
		.sq_dequeue_dinvalidate(sq_dequeue_dinvalidate),
		.sq_rollback_en(sq_rollback_en),
		.sq_wake_bitmap(sq_wake_bitmap)
	);
	l1_load_miss_queue l1_load_miss_queue_dcache(
		.cache_miss(dd_cache_miss),
		.cache_miss_addr(dd_cache_miss_addr),
		.cache_miss_thread_idx(dd_cache_miss_thread_idx),
		.cache_miss_sync(dd_cache_miss_sync),
		.dequeue_ready(dcache_dequeue_ready),
		.dequeue_ack(dcache_dequeue_ack),
		.dequeue_addr(dcache_dequeue_addr),
		.dequeue_idx(dcache_dequeue_idx),
		.dequeue_sync(dcache_dequeue_sync),
		.l2_response_valid(dcache_l2_response_valid),
		.l2_response_idx(dcache_l2_response_idx),
		.wake_bitmap(dcache_miss_wake_bitmap),
		.clk(clk),
		.reset(reset)
	);
	assign l2i_dcache_wake_bitmap = dcache_miss_wake_bitmap | sq_wake_bitmap;
	l1_load_miss_queue l1_load_miss_queue_icache(
		.cache_miss(ifd_cache_miss),
		.cache_miss_addr(ifd_cache_miss_paddr),
		.cache_miss_thread_idx(ifd_cache_miss_thread_idx),
		.cache_miss_sync(1'b0),
		.dequeue_ready(icache_dequeue_ready),
		.dequeue_ack(icache_dequeue_ack),
		.dequeue_addr(icache_dequeue_addr),
		.dequeue_idx(icache_dequeue_idx),
		.dequeue_sync(),
		.l2_response_valid(icache_l2_response_valid),
		.l2_response_idx(icache_l2_response_idx),
		.wake_bitmap(l2i_icache_wake_bitmap),
		.clk(clk),
		.reset(reset)
	);
	assign dcache_set_stage1 = l2_response[515:512];
	assign icache_set_stage1 = l2_response[515:512];
	// FIX R2: refills are allowed in every mode. RESILIENT relies on them to bring in a fresh copy
	// of the line for each load (see dcache_data_stage).
	assign dcache_refill_allowed = 1'b1;
	localparam [0:0] CT_DCACHE = 1;
	assign l2i_snoop_en = l2_response_valid && (l2_response[538] == CT_DCACHE);
	assign l2i_snoop_set = dcache_set_stage1;
	localparam [2:0] L2RSP_LOAD_ACK = 0;
	assign l2i_dcache_lru_fill_en = (((l2_response_valid && (l2_response[538] == CT_DCACHE)) && (l2_response[541-:3] == L2RSP_LOAD_ACK)) && (l2_response[548-:4] == CORE_ID)) && dcache_refill_allowed;
	assign l2i_dcache_lru_fill_set = dcache_set_stage1;
	localparam [0:0] CT_ICACHE = 0;
	assign l2i_icache_lru_fill_en = ((l2_response_valid && (l2_response[538] == CT_ICACHE)) && (l2_response[541-:3] == L2RSP_LOAD_ACK)) && (l2_response[548-:4] == CORE_ID);
	assign l2i_icache_lru_fill_set = icache_set_stage1;
	always @(posedge clk or posedge reset)
		if (reset)
			response_stage2_valid <= 0;
		else
			response_stage2_valid <= l2_response_valid;
	always @(posedge clk) response_stage2 <= l2_response;
	assign {icache_tag_stage2, icache_set_stage2} = response_stage2[537-:26];
	assign {dcache_tag_stage2, dcache_set_stage2} = response_stage2[537-:26];
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : snoop_hit_check_gen
			assign snoop_hit_way_oh[way_idx] = (dt_snoop_tag[(3 - way_idx) * DCACHE_TAG_BITS+:DCACHE_TAG_BITS] == dcache_tag_stage2) && dt_snoop_valid[way_idx];
		end
	endgenerate
	oh_to_idx #(.NUM_SIGNALS(4)) convert_snoop_request_pending(
		.index(snoop_hit_way_idx),
		.one_hot(snoop_hit_way_oh)
	);
	always @(*)
		if (|snoop_hit_way_oh)
			dupdate_way_idx = snoop_hit_way_idx;
		else
			dupdate_way_idx = dt_fill_lru;
	idx_to_oh #(.NUM_SIGNALS(4)) idx_to_oh_dfill_way(
		.index(dupdate_way_idx),
		.one_hot(dupdate_way_oh)
	);
	idx_to_oh #(.NUM_SIGNALS(4)) idx_to_oh_ifill_way(
		.index(ift_fill_lru),
		.one_hot(ifill_way_oh)
	);
	assign ack_for_me = response_stage2_valid && (response_stage2[548-:4] == CORE_ID);
	localparam [2:0] L2RSP_DINVALIDATE_ACK = 4;
	assign response_dinvalidate = response_stage2[541-:3] == L2RSP_DINVALIDATE_ACK;
	localparam [2:0] L2RSP_STORE_ACK = 1;
	// FIX R1: store acks used to be dropped in RESILIENT (refills were blocked), leaving the L1D
	// with pre-store data that was returned after the core dropped back to PROTECTED or NORMAL.
	// With refills allowed in every mode (FIX R2) store acks update the L1D again.
	assign dcache_refill_update_en = (ack_for_me && (((response_stage2[541-:3] == L2RSP_LOAD_ACK) && (response_stage2[538] == CT_DCACHE)) || (response_stage2[541-:3] == L2RSP_STORE_ACK))) && dcache_refill_allowed;
	assign dcache_invalidate_update_en = (response_stage2_valid && response_dinvalidate) && |snoop_hit_way_oh;
	assign dcache_update_en = dcache_refill_update_en || dcache_invalidate_update_en;
	assign l2i_dtag_update_en_oh = dupdate_way_oh & {4 {dcache_update_en}};
	assign l2i_dtag_update_tag = dcache_tag_stage2;
	assign l2i_dtag_update_set = dcache_set_stage2;
	assign l2i_dtag_update_valid = !response_dinvalidate;
	localparam [2:0] L2RSP_IINVALIDATE_ACK = 3;
	assign response_iinvalidate = response_stage2_valid && (response_stage2[541-:3] == L2RSP_IINVALIDATE_ACK);
	assign icache_update_en = (ack_for_me && (response_stage2[538] == CT_ICACHE)) || response_iinvalidate;
	assign l2i_itag_update_en = (response_iinvalidate ? {4 {1'b1}} : ifill_way_oh & {4 {icache_update_en}});
	assign l2i_itag_update_tag = icache_tag_stage2;
	assign l2i_itag_update_set = icache_set_stage2;
	assign l2i_itag_update_valid = !response_iinvalidate;
	assign icache_l2_response_valid = ack_for_me && (response_stage2[538] == CT_ICACHE);
	assign dcache_l2_response_valid = (ack_for_me && (response_stage2[541-:3] == L2RSP_LOAD_ACK)) && (response_stage2[538] == CT_DCACHE);
	localparam [2:0] L2RSP_FLUSH_ACK = 2;
	assign storebuf_l2_response_valid = ack_for_me && ((((response_stage2[541-:3] == L2RSP_STORE_ACK) || (response_stage2[541-:3] == L2RSP_FLUSH_ACK)) || (response_stage2[541-:3] == L2RSP_IINVALIDATE_ACK)) || (response_stage2[541-:3] == L2RSP_DINVALIDATE_ACK));
	assign dcache_l2_response_idx = response_stage2[544-:3];
	assign icache_l2_response_idx = response_stage2[544-:3];
	assign storebuf_l2_response_idx = response_stage2[544-:3];
	assign storebuf_l2_sync_success = response_stage2[549];
	always @(posedge clk) begin
		l2i_ddata_update_way <= dupdate_way_idx;
		l2i_ddata_update_set <= dcache_set_stage2;
		l2i_ddata_update_data <= response_stage2[511-:512];
		l2i_idata_update_way <= ift_fill_lru;
		l2i_idata_update_set <= icache_set_stage2;
		l2i_idata_update_data <= response_stage2[511-:512];
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			l2i_ddata_update_en <= 1'b0;
			l2i_idata_update_en <= 1'b0;
		end
		else begin
			dcache_store_data_update_en = ((|snoop_hit_way_oh && response_stage2_valid) && (response_stage2[541-:3] == L2RSP_STORE_ACK)) && dcache_refill_allowed;
			l2i_ddata_update_en <= dcache_refill_update_en || dcache_store_data_update_en;
			l2i_idata_update_en <= icache_update_en;
		end
	localparam [2:0] L2REQ_DINVALIDATE = 6;
	localparam [2:0] L2REQ_FLUSH = 4;
	localparam [2:0] L2REQ_IINVALIDATE = 5;
	localparam [2:0] L2REQ_LOAD = 0;
	localparam [2:0] L2REQ_LOAD_SYNC = 1;
	localparam [2:0] L2REQ_STORE = 2;
	localparam [2:0] L2REQ_STORE_SYNC = 3;
	always @(*) begin
		l2i_request_valid = 0;
		l2i_request = 0;
		storebuf_dequeue_ack = 0;
		icache_dequeue_ack = 0;
		dcache_dequeue_ack = 0;
		l2i_perf_store = 0;
		l2i_request[612-:4] = CORE_ID;
		if (dcache_dequeue_ready) begin
			l2i_request_valid = 1;
			l2i_request[605-:3] = (dcache_dequeue_sync ? L2REQ_LOAD_SYNC : L2REQ_LOAD);
			l2i_request[608-:3] = dcache_dequeue_idx;
			l2i_request[601-:26] = dcache_dequeue_addr;
			l2i_request[602] = CT_DCACHE;
			if (l2_ready)
				dcache_dequeue_ack = 1;
		end
		else if (icache_dequeue_ready) begin
			l2i_request_valid = 1;
			l2i_request[605-:3] = L2REQ_LOAD;
			l2i_request[608-:3] = icache_dequeue_idx;
			l2i_request[601-:26] = icache_dequeue_addr;
			l2i_request[602] = CT_ICACHE;
			if (l2_ready)
				icache_dequeue_ack = 1;
		end
		else if (sq_dequeue_ready) begin
			l2i_request_valid = 1;
			if (sq_dequeue_flush)
				l2i_request[605-:3] = L2REQ_FLUSH;
			else if (sq_dequeue_sync)
				l2i_request[605-:3] = L2REQ_STORE_SYNC;
			else if (sq_dequeue_iinvalidate)
				l2i_request[605-:3] = L2REQ_IINVALIDATE;
			else if (sq_dequeue_dinvalidate)
				l2i_request[605-:3] = L2REQ_DINVALIDATE;
			else
				l2i_request[605-:3] = L2REQ_STORE;
			l2i_request[608-:3] = sq_dequeue_idx;
			l2i_request[601-:26] = sq_dequeue_addr;
			l2i_request[511-:512] = sq_dequeue_data;
			l2i_request[575-:64] = sq_dequeue_mask;
			l2i_request[602] = CT_DCACHE;
			if (l2_ready) begin
				storebuf_dequeue_ack = 1;
				l2i_perf_store = l2i_request[605-:3] == L2REQ_STORE;
			end
		end
	end
endmodule
