/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module ifetch_tag_stage (
	clk,
	reset,
	ifd_update_lru_en,
	ifd_update_lru_way,
	ifd_cache_miss,
	ifd_near_miss,
	ifd_cache_miss_thread_idx,
	ift_instruction_requested,
	ift_pc_paddr,
	ift_pc_vaddr,
	ift_thread_idx,
	ift_tlb_hit,
	ift_tlb_present,
	ift_tlb_executable,
	ift_tlb_supervisor,
	ift_tag,
	ift_valid,
	l2i_icache_lru_fill_en,
	l2i_icache_lru_fill_set,
	l2i_itag_update_en,
	l2i_itag_update_set,
	l2i_itag_update_tag,
	l2i_itag_update_valid,
	l2i_icache_wake_bitmap,
	ift_fill_lru,
	cr_mmu_en,
	cr_current_asid,
	dt_invalidate_tlb_en,
	dt_invalidate_tlb_all_en,
	dt_update_itlb_asid,
	dt_update_itlb_vpage_idx,
	dt_update_itlb_en,
	dt_update_itlb_supervisor,
	dt_update_itlb_global,
	dt_update_itlb_present,
	dt_update_itlb_executable,
	dt_update_itlb_ppage_idx,
	wb_rollback_en,
	wb_rollback_thread_idx,
	wb_rollback_pc,
	ts_fetch_en,
	ocd_halt,
	ocd_thread
);
	parameter RESET_PC = 0;
	input clk;
	input reset;
	input ifd_update_lru_en;
	input wire [1:0] ifd_update_lru_way;
	input ifd_cache_miss;
	input ifd_near_miss;
	input wire [2:0] ifd_cache_miss_thread_idx;
	output reg ift_instruction_requested;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	localparam ICACHE_TAG_BITS = 22;
	output wire [31:0] ift_pc_paddr;
	output wire [31:0] ift_pc_vaddr;
	output reg [2:0] ift_thread_idx;
	output reg ift_tlb_hit;
	output reg ift_tlb_present;
	output reg ift_tlb_executable;
	output reg ift_tlb_supervisor;
	output wire [87:0] ift_tag;
	output wire [0:3] ift_valid;
	input l2i_icache_lru_fill_en;
	input wire [3:0] l2i_icache_lru_fill_set;
	input [3:0] l2i_itag_update_en;
	input wire [3:0] l2i_itag_update_set;
	input wire [21:0] l2i_itag_update_tag;
	input l2i_itag_update_valid;
	input wire [7:0] l2i_icache_wake_bitmap;
	output wire [1:0] ift_fill_lru;
	input [0:7] cr_mmu_en;
	localparam ASID_WIDTH = 8;
	input [63:0] cr_current_asid;
	input dt_invalidate_tlb_en;
	input dt_invalidate_tlb_all_en;
	input [7:0] dt_update_itlb_asid;
	localparam PAGE_SIZE = 'h1000;
	localparam PAGE_NUM_BITS = 32 - $clog2('h1000);
	input wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_vpage_idx;
	input dt_update_itlb_en;
	input dt_update_itlb_supervisor;
	input dt_update_itlb_global;
	input dt_update_itlb_present;
	input dt_update_itlb_executable;
	input wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_ppage_idx;
	input wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	input wire [31:0] wb_rollback_pc;
	input wire [7:0] ts_fetch_en;
	input ocd_halt;
	input wire [2:0] ocd_thread;

	// ---------------------------------------------------------------------------
	// PATCH: Flattened next_program_counter (was reg [31:0] next_program_counter [0:3])
	// Reason: dynamic array index causes Yosys mux explosion; also fixes 4→8 threads
	// ---------------------------------------------------------------------------
	reg [31:0] next_program_counter_0, next_program_counter_1,
	           next_program_counter_2, next_program_counter_3,
	           next_program_counter_4, next_program_counter_5,
	           next_program_counter_6, next_program_counter_7;

	wire [2:0] selected_thread_idx;
	reg [31:0] last_selected_pc;
	wire [31:0] pc_to_fetch;
	wire [7:0] can_fetch_thread_bitmap;
	wire [7:0] selected_thread_oh;
	reg [7:0] last_selected_thread_oh;
	reg [7:0] icache_wait_threads;
	wire [7:0] icache_wait_threads_nxt;
	wire [7:0] cache_miss_thread_oh;
	wire [7:0] thread_sleep_mask_oh;
	wire cache_fetch_en;
	wire [PAGE_NUM_BITS - 1:0] tlb_ppage_idx;
	reg [PAGE_NUM_BITS - 1:0] ppage_idx;
	wire tlb_hit;
	wire tlb_supervisor;
	wire tlb_present;
	wire tlb_executable;
	reg [PAGE_NUM_BITS - 1:0] request_vpage_idx;
	reg [7:0] request_asid;

	// Reset sequencer for valid SRAMs (L1I_SETS=8, clog2=3, +1 done flag = 5 bits)
	localparam VALID_RESET_BITS = 5;
	reg [4:0] valid_reset_ctr;
	wire valid_reset_active;
	wire [3:0] valid_reset_set;
	assign valid_reset_active = ~valid_reset_ctr[4];
	assign valid_reset_set    = valid_reset_ctr[3:0];

	always @(posedge clk or posedge reset)
		if (reset)
			valid_reset_ctr <= {5 {1'sb0}};
		else if (valid_reset_active)
			valid_reset_ctr <= valid_reset_ctr + 1'b1;

	assign can_fetch_thread_bitmap = ts_fetch_en & ~icache_wait_threads;

	assign cache_fetch_en = ((((|can_fetch_thread_bitmap && !dt_update_itlb_en) && !dt_invalidate_tlb_en) && !dt_invalidate_tlb_all_en) && !ocd_halt) && !valid_reset_active;

	// PATCH: NUM_REQUESTERS 4→8 (THREADS_PER_CORE=8)
	rr_arbiter #(.NUM_REQUESTERS(8)) thread_select_arbiter(
		.request(can_fetch_thread_bitmap),
		.update_lru(cache_fetch_en),
		.grant_oh(selected_thread_oh),
		.*
	);

	// PATCH: NUM_SIGNALS 4→8 (THREADS_PER_CORE=8)
	oh_to_idx #(.NUM_SIGNALS(8)) oh_to_idx_selected_thread(
		.one_hot(selected_thread_oh),
		.index(selected_thread_idx)
	);

	// ---------------------------------------------------------------------------
	// PATCH: PC update — replaced for loop (0..3) with explicit 8-thread blocks.
	// Reason: for loops with dynamic array index create huge Yosys process trees.
	// Each thread gets its own independent if/else chain.
	// ---------------------------------------------------------------------------
	always @(posedge clk or posedge reset)
		if (reset) begin
			next_program_counter_0 <= RESET_PC;
			next_program_counter_1 <= RESET_PC;
			next_program_counter_2 <= RESET_PC;
			next_program_counter_3 <= RESET_PC;
			next_program_counter_4 <= RESET_PC;
			next_program_counter_5 <= RESET_PC;
			next_program_counter_6 <= RESET_PC;
			next_program_counter_7 <= RESET_PC;
		end
		else begin
			// Thread 0
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd0)              next_program_counter_0 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[0]) next_program_counter_0 <= next_program_counter_0 - 32'd4;
			else if (selected_thread_oh[0] && cache_fetch_en)                       next_program_counter_0 <= next_program_counter_0 + 32'd4;
			// Thread 1
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd1)              next_program_counter_1 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[1]) next_program_counter_1 <= next_program_counter_1 - 32'd4;
			else if (selected_thread_oh[1] && cache_fetch_en)                       next_program_counter_1 <= next_program_counter_1 + 32'd4;
			// Thread 2
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd2)              next_program_counter_2 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[2]) next_program_counter_2 <= next_program_counter_2 - 32'd4;
			else if (selected_thread_oh[2] && cache_fetch_en)                       next_program_counter_2 <= next_program_counter_2 + 32'd4;
			// Thread 3
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd3)              next_program_counter_3 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[3]) next_program_counter_3 <= next_program_counter_3 - 32'd4;
			else if (selected_thread_oh[3] && cache_fetch_en)                       next_program_counter_3 <= next_program_counter_3 + 32'd4;
			// Thread 4
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd4)              next_program_counter_4 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[4]) next_program_counter_4 <= next_program_counter_4 - 32'd4;
			else if (selected_thread_oh[4] && cache_fetch_en)                       next_program_counter_4 <= next_program_counter_4 + 32'd4;
			// Thread 5
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd5)              next_program_counter_5 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[5]) next_program_counter_5 <= next_program_counter_5 - 32'd4;
			else if (selected_thread_oh[5] && cache_fetch_en)                       next_program_counter_5 <= next_program_counter_5 + 32'd4;
			// Thread 6
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd6)              next_program_counter_6 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[6]) next_program_counter_6 <= next_program_counter_6 - 32'd4;
			else if (selected_thread_oh[6] && cache_fetch_en)                       next_program_counter_6 <= next_program_counter_6 + 32'd4;
			// Thread 7
			if      (wb_rollback_en && wb_rollback_thread_idx == 3'd7)              next_program_counter_7 <= wb_rollback_pc;
			else if ((ifd_cache_miss || ifd_near_miss) && last_selected_thread_oh[7]) next_program_counter_7 <= next_program_counter_7 - 32'd4;
			else if (selected_thread_oh[7] && cache_fetch_en)                       next_program_counter_7 <= next_program_counter_7 + 32'd4;
		end

	// ---------------------------------------------------------------------------
	// PATCH: pc_to_fetch mux — replaced dynamic array index with ternary chain.
	// was: assign pc_to_fetch = next_program_counter[(ocd_halt ? ocd_thread : selected_thread_idx)];
	// ---------------------------------------------------------------------------
	wire [2:0] pc_sel = ocd_halt ? ocd_thread : selected_thread_idx;
	assign pc_to_fetch =
		(pc_sel == 3'd0) ? next_program_counter_0 :
		(pc_sel == 3'd1) ? next_program_counter_1 :
		(pc_sel == 3'd2) ? next_program_counter_2 :
		(pc_sel == 3'd3) ? next_program_counter_3 :
		(pc_sel == 3'd4) ? next_program_counter_4 :
		(pc_sel == 3'd5) ? next_program_counter_5 :
		(pc_sel == 3'd6) ? next_program_counter_6 :
		                   next_program_counter_7;

	//
	// Cache way metadata (L1I_WAYS=2, L1I_SETS=8 — unchanged)
	//
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : way_tag_gen

			sram_1r1w #(
				.DATA_WIDTH(22),
				.SIZE(16),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_tags(
				.read_en(cache_fetch_en),
				.read_addr(pc_to_fetch[8-:4]),
				.read_data(ift_tag[(3 - way_idx) * ICACHE_TAG_BITS+:ICACHE_TAG_BITS]),
				.write_en(l2i_itag_update_en[way_idx]),
				.write_addr(l2i_itag_update_set),
				.write_data(l2i_itag_update_tag),
				.*
			);

			wire valid_write_en;
			wire [3:0] valid_write_addr;
			wire valid_write_data;
			wire valid_read_data;
			assign valid_write_en   = (valid_reset_active ? 1'b1 : l2i_itag_update_en[way_idx]);
			assign valid_write_addr = (valid_reset_active ? valid_reset_set : l2i_itag_update_set);
			assign valid_write_data = (valid_reset_active ? 1'b0 : l2i_itag_update_valid);

			sram_1r1w #(
				.DATA_WIDTH(1),
				.SIZE(16),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_valid(
				.read_en(cache_fetch_en),
				.read_addr(pc_to_fetch[8-:4]),
				.read_data(valid_read_data),
				.write_en(valid_write_en),
				.write_addr(valid_write_addr),
				.write_data(valid_write_data),
				.*
			);

			// FIX L1V: sram_valid registers its output in the same cycle as ift_tag. The extra
			// register made ift_valid one lookup late (it described the previous fetch), so lines
			// looked invalid right after a fill and refetches looped. Same-cycle updates are
			// covered by the NEW_DATA bypass in sram_1r1w.
			assign ift_valid[way_idx] = valid_read_data;
		end
	endgenerate

	// TLB inputs
	always @(*)
		if (cache_fetch_en) begin
			request_vpage_idx = pc_to_fetch[31-:PAGE_NUM_BITS];
			request_asid = cr_current_asid[(7 - selected_thread_idx) * 8+:8];
		end
		else begin
			request_vpage_idx = dt_update_itlb_vpage_idx;
			request_asid = dt_update_itlb_asid;
		end

	tlb #(
		.NUM_ENTRIES(16),
		.NUM_WAYS(4)
	) itlb(
		.lookup_en(cache_fetch_en),
		.update_en(dt_update_itlb_en),
		.update_present(dt_update_itlb_present),
		.update_exe_writable(dt_update_itlb_executable),
		.update_supervisor(dt_update_itlb_supervisor),
		.update_global(dt_update_itlb_global),
		.invalidate_en(dt_invalidate_tlb_en),
		.invalidate_all_en(dt_invalidate_tlb_all_en),
		.update_ppage_idx(dt_update_itlb_ppage_idx),
		.lookup_ppage_idx(tlb_ppage_idx),
		.lookup_hit(tlb_hit),
		.lookup_exe_writable(tlb_executable),
		.lookup_present(tlb_present),
		.lookup_supervisor(tlb_supervisor),
		.*
	);

	always @(*)
		if (cr_mmu_en[ift_thread_idx]) begin
			ift_tlb_hit = tlb_hit;
			ift_tlb_present = tlb_present;
			ift_tlb_executable = tlb_executable;
			ift_tlb_supervisor = tlb_supervisor;
			ppage_idx = tlb_ppage_idx;
		end
		else begin
			ift_tlb_hit = 1;
			ift_tlb_present = 1;
			ift_tlb_executable = 1;
			ift_tlb_supervisor = 0;
			ppage_idx = last_selected_pc[31-:PAGE_NUM_BITS];
		end

	cache_lru #(
		.NUM_WAYS(4),
		.NUM_SETS(16)
	) cache_lru(
		.fill_en(l2i_icache_lru_fill_en),
		.fill_set(l2i_icache_lru_fill_set[3:0]),
		.fill_way(ift_fill_lru[1:0]),
		.access_en(cache_fetch_en),
		.access_set(pc_to_fetch[8-:4]),
		.update_en(ifd_update_lru_en),
		.update_way(ifd_update_lru_way[1:0]),
		.*
	);

	// PATCH: NUM_SIGNALS 4→8 (THREADS_PER_CORE=8)
	idx_to_oh #(.NUM_SIGNALS(8)) idx_to_oh_miss_thread(
		.one_hot(cache_miss_thread_oh),
		.index(ifd_cache_miss_thread_idx)
	);

	// PATCH: {4 {ifd_cache_miss}} → {8 {ifd_cache_miss}} (was wrong replication width)
	assign thread_sleep_mask_oh = cache_miss_thread_oh & {8 {ifd_cache_miss}};
	assign icache_wait_threads_nxt = (icache_wait_threads | thread_sleep_mask_oh) & ~l2i_icache_wake_bitmap;

	always @(posedge clk or posedge reset)
		if (reset) begin
			icache_wait_threads <= {8 {1'sb0}};
			ift_instruction_requested <= 1'b0;
		end
		else begin
			icache_wait_threads <= icache_wait_threads_nxt;
			ift_instruction_requested <= (cache_fetch_en && !((ifd_cache_miss || ifd_near_miss) && (ifd_cache_miss_thread_idx == selected_thread_idx))) && !(wb_rollback_en && (wb_rollback_thread_idx == selected_thread_idx));
		end

	always @(posedge clk) begin
		last_selected_pc <= pc_to_fetch;
		ift_thread_idx <= selected_thread_idx;
		last_selected_thread_oh <= selected_thread_oh;
	end

	assign ift_pc_paddr = {ppage_idx, last_selected_pc[31 - PAGE_NUM_BITS:0]};
	assign ift_pc_vaddr = last_selected_pc;
endmodule
