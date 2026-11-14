/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module ifetch_data_stage (
	clk,
	reset,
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
	ifd_update_lru_en,
	ifd_update_lru_way,
	ifd_near_miss,
	l2i_idata_update_en,
	l2i_idata_update_way,
	l2i_idata_update_set,
	l2i_idata_update_data,
	l2i_itag_update_en,
	l2i_itag_update_set,
	l2i_itag_update_tag,
	ifd_cache_miss,
	ifd_cache_miss_paddr,
	ifd_cache_miss_thread_idx,
	cr_supervisor_en,
	ifd_instruction,
	ifd_instruction_valid,
	ifd_pc,
	ifd_thread_idx,
	ifd_alignment_fault,
	ifd_tlb_miss,
	ifd_supervisor_fault,
	ifd_page_fault,
	ifd_executable_fault,
	ifd_inst_injected,
	wb_rollback_en,
	wb_rollback_thread_idx,
	ifd_perf_icache_hit,
	ifd_perf_icache_miss,
	ifd_perf_itlb_miss,
	core_selected_debug,
	ocd_halt,
	ocd_inject_inst,
	ocd_inject_en,
	ocd_thread
);
	input clk;
	input reset;
	input ift_instruction_requested;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	localparam ICACHE_TAG_BITS = 22;
	input wire [31:0] ift_pc_paddr;
	input wire [31:0] ift_pc_vaddr;
	input wire [2:0] ift_thread_idx;
	input ift_tlb_hit;
	input ift_tlb_present;
	input ift_tlb_executable;
	input ift_tlb_supervisor;
	input wire [87:0] ift_tag;
	input [0:3] ift_valid;
	output wire ifd_update_lru_en;
	output wire [1:0] ifd_update_lru_way;
	output wire ifd_near_miss;
	input l2i_idata_update_en;
	input wire [1:0] l2i_idata_update_way;
	input wire [3:0] l2i_idata_update_set;
	localparam CACHE_LINE_BITS = 256;
	input wire [255:0] l2i_idata_update_data;
	input [3:0] l2i_itag_update_en;
	input wire [3:0] l2i_itag_update_set;
	input wire [21:0] l2i_itag_update_tag;
	output wire ifd_cache_miss;
	output wire [25:0] ifd_cache_miss_paddr;
	output wire [2:0] ifd_cache_miss_thread_idx;
	input wire [0:7] cr_supervisor_en;
	output wire [31:0] ifd_instruction;
	output reg ifd_instruction_valid;
	output reg [31:0] ifd_pc;
	output reg [2:0] ifd_thread_idx;
	output reg ifd_alignment_fault;
	output reg ifd_tlb_miss;
	output reg ifd_supervisor_fault;
	output reg ifd_page_fault;
	output reg ifd_executable_fault;
	output reg ifd_inst_injected;
	input wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	output reg ifd_perf_icache_hit;
	output reg ifd_perf_icache_miss;
	output reg ifd_perf_itlb_miss;
	input core_selected_debug;
	input ocd_halt;
	input wire [31:0] ocd_inject_inst;
	input wire ocd_inject_en;
	input wire [2:0] ocd_thread;
	wire cache_hit;
	wire [3:0] way_hit_oh;
	wire [1:0] way_hit_idx;
	wire [255:0] fetched_cache_line;
	wire [31:0] fetched_word;
	localparam CACHE_LINE_WORDS = 8;
	wire [2:0] cache_lane_idx;
	wire alignment_fault;
	wire squash_instruction;
	reg ocd_halt_latched;
	assign squash_instruction = wb_rollback_en && (wb_rollback_thread_idx == ift_thread_idx);
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : hit_check_gen
			assign way_hit_oh[way_idx] = (ift_pc_paddr[30-:22] == ift_tag[(3 - way_idx) * ICACHE_TAG_BITS+:ICACHE_TAG_BITS]) && ift_valid[way_idx];
		end
	endgenerate
	assign cache_hit = |way_hit_oh && ift_tlb_hit;
	oh_to_idx #(.NUM_SIGNALS(4)) oh_to_idx_hit_way(
		.one_hot(way_hit_oh),
		.index(way_hit_idx)
	);
	assign ifd_near_miss = ((((!cache_hit && ift_tlb_hit) && ift_instruction_requested) && |l2i_itag_update_en) && (l2i_itag_update_set == ift_pc_paddr[8-:4])) && (l2i_itag_update_tag == ift_pc_paddr[30-:22]);
	assign ifd_cache_miss = (((!cache_hit && ift_tlb_hit) && ift_instruction_requested) && !ifd_near_miss) && !squash_instruction;
	assign ifd_cache_miss_paddr = {ift_pc_paddr[30-:22], ift_pc_paddr[8-:4]};
	assign ifd_cache_miss_thread_idx = ift_thread_idx;
	assign alignment_fault = ift_pc_paddr[1:0] != 0;
	sram_1r1w #(
		.DATA_WIDTH(CACHE_LINE_BITS),
		.SIZE(64),
		._sv2v_width_READ_DURING_WRITE(64),
		.READ_DURING_WRITE("NEW_DATA")
	) sram_l1i_data(
		.read_en(cache_hit && ift_instruction_requested),
		.read_addr({way_hit_idx, ift_pc_paddr[8-:4]}),
		.read_data(fetched_cache_line),
		.write_en(l2i_idata_update_en),
		.write_addr({l2i_idata_update_way, l2i_idata_update_set}),
		.write_data(l2i_idata_update_data),
		.clk(clk)
	);
	assign cache_lane_idx = ~ifd_pc[4:2];
	assign fetched_word = fetched_cache_line[32 * cache_lane_idx+:32];
	assign ifd_instruction = (ocd_halt_latched ? ocd_inject_inst : {fetched_word[7:0], fetched_word[15:8], fetched_word[23:16], fetched_word[31:24]});
	assign ifd_update_lru_en = cache_hit && ift_instruction_requested;
	assign ifd_update_lru_way = way_hit_idx;
	always @(posedge clk) begin
		ifd_pc <= ift_pc_vaddr;
		ifd_thread_idx <= (ocd_halt ? ocd_thread : ift_thread_idx);
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			ifd_alignment_fault <= 1'b0;
			ifd_executable_fault <= 1'b0;
			ifd_inst_injected <= 1'b0;
			ifd_instruction_valid <= 1'b0;
			ifd_page_fault <= 1'b0;
			ifd_perf_icache_hit <= 1'b0;
			ifd_perf_icache_miss <= 1'b0;
			ifd_perf_itlb_miss <= 1'b0;
			ifd_supervisor_fault <= 1'b0;
			ifd_tlb_miss <= 1'b0;
			ocd_halt_latched <= 1'b0;
		end
		else begin
			ocd_halt_latched <= ocd_halt;
			if (ocd_halt) begin
				ifd_instruction_valid <= ocd_inject_en && core_selected_debug;
				ifd_inst_injected <= 1;
				ifd_alignment_fault <= 0;
				ifd_supervisor_fault <= 0;
				ifd_tlb_miss <= 0;
				ifd_page_fault <= 0;
				ifd_executable_fault <= 0;
			end
			else begin
				ifd_instruction_valid <= ((ift_instruction_requested && !squash_instruction) && cache_hit) && ift_tlb_hit;
				ifd_inst_injected <= 0;
				ifd_alignment_fault <= (ift_instruction_requested && !squash_instruction) && alignment_fault;
				ifd_supervisor_fault <= ((((ift_instruction_requested && !squash_instruction) && ift_tlb_hit) && ift_tlb_present) && ift_tlb_supervisor) && !cr_supervisor_en[ift_thread_idx];
				ifd_tlb_miss <= (ift_instruction_requested && !squash_instruction) && !ift_tlb_hit;
				ifd_page_fault <= ((ift_instruction_requested && !squash_instruction) && ift_tlb_hit) && !ift_tlb_present;
				ifd_executable_fault <= (((ift_instruction_requested && !squash_instruction) && ift_tlb_hit) && ift_tlb_present) && !ift_tlb_executable;
				ifd_perf_icache_hit <= cache_hit && ift_instruction_requested;
				ifd_perf_icache_miss <= ((!cache_hit && ift_tlb_hit) && ift_instruction_requested) && !squash_instruction;
				ifd_perf_itlb_miss <= ift_instruction_requested && !ift_tlb_hit;
			end
		end
endmodule
