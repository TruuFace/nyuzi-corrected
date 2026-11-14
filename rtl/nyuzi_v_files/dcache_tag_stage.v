/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module dcache_tag_stage (
	dd_inval_en,
	dd_inval_way_oh,
	dd_inval_set,
	clk,
	reset,
	of_operand1,
	of_mask_value,
	of_store_value,
	of_instruction_valid,
	of_instruction,
	of_thread_idx,
	of_subcycle,
	execution_mode,
	mode_normal,
	mode_protected,
	mode_resilient,
	dd_update_lru_en,
	dd_update_lru_way,
	dt_instruction_valid,
	dt_instruction,
	dt_mask_value,
	dt_thread_idx,
	dt_request_vaddr,
	dt_request_paddr,
	dt_tlb_hit,
	dt_tlb_writable,
	dt_store_value,
	dt_subcycle,
	dt_valid,
	dt_tag,
	dt_tlb_supervisor,
	dt_tlb_present,
	dt_invalidate_tlb_en,
	dt_invalidate_tlb_all_en,
	dt_update_itlb_en,
	dt_update_itlb_asid,
	dt_update_itlb_vpage_idx,
	dt_update_itlb_ppage_idx,
	dt_update_itlb_present,
	dt_update_itlb_supervisor,
	dt_update_itlb_global,
	dt_update_itlb_executable,
	l2i_dcache_lru_fill_en,
	l2i_dcache_lru_fill_set,
	l2i_dtag_update_en_oh,
	l2i_dtag_update_set,
	l2i_dtag_update_tag,
	l2i_dtag_update_valid,
	l2i_snoop_en,
	l2i_snoop_set,
	dt_snoop_valid,
	dt_snoop_tag,
	dt_fill_lru,
	cr_mmu_en,
	cr_supervisor_en,
	cr_current_asid,
	wb_rollback_en,
	wb_rollback_thread_idx
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 8;
	input wire [255:0] of_operand1;
	input wire [7:0] of_mask_value;
	input wire [255:0] of_store_value;
	input of_instruction_valid;
	input wire [141:0] of_instruction;
	input wire [2:0] of_thread_idx;
	input wire [2:0] of_subcycle;
	input wire [1:0] execution_mode;
	input wire mode_normal;
	input wire mode_protected;
	input wire mode_resilient;
	input dd_update_lru_en;
	input wire [1:0] dd_update_lru_way;
	output reg dt_instruction_valid;
	output reg [141:0] dt_instruction;
	output reg [7:0] dt_mask_value;
	output reg [2:0] dt_thread_idx;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	localparam DCACHE_TAG_BITS = 22;
	output wire [31:0] dt_request_vaddr;
	output wire [31:0] dt_request_paddr;
	output reg dt_tlb_hit;
	output reg dt_tlb_writable;
	output reg [255:0] dt_store_value;
	output reg [2:0] dt_subcycle;
	output wire [0:3] dt_valid;
	output wire [87:0] dt_tag;
	output reg dt_tlb_supervisor;
	output reg dt_tlb_present;
	output wire dt_invalidate_tlb_en;
	output wire dt_invalidate_tlb_all_en;
	output wire dt_update_itlb_en;
	localparam ASID_WIDTH = 8;
	output [7:0] dt_update_itlb_asid;
	localparam PAGE_SIZE = 'h1000;
	localparam PAGE_NUM_BITS = 32 - $clog2('h1000);
	output wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_vpage_idx;
	output wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_ppage_idx;
	output wire dt_update_itlb_present;
	output wire dt_update_itlb_supervisor;
	output wire dt_update_itlb_global;
	output wire dt_update_itlb_executable;
	input l2i_dcache_lru_fill_en;
	input wire [3:0] l2i_dcache_lru_fill_set;
	input [3:0] l2i_dtag_update_en_oh;
	input wire [3:0] l2i_dtag_update_set;
	input wire [21:0] l2i_dtag_update_tag;
	input l2i_dtag_update_valid;
	input dd_inval_en;
	input [3:0] dd_inval_way_oh;
	input [3:0] dd_inval_set;
	input l2i_snoop_en;
	input wire [3:0] l2i_snoop_set;
	output wire [0:3] dt_snoop_valid;
	output wire [87:0] dt_snoop_tag;
	output wire [1:0] dt_fill_lru;
	input [0:7] cr_mmu_en;
	input wire [0:7] cr_supervisor_en;
	input [63:0] cr_current_asid;
	input wire wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	wire [31:0] request_addr_nxt;
	wire cache_load_en;
	wire instruction_valid;
	wire [3:0] scgath_lane;
	wire [PAGE_NUM_BITS - 1:0] tlb_ppage_idx;
	wire tlb_hit;
	reg [PAGE_NUM_BITS - 1:0] ppage_idx;
	reg [31:0] fetched_addr;
	wire tlb_lookup_en;
	wire valid_cache_control;
	wire update_dtlb_en;
	wire tlb_writable;
	wire tlb_present;
	wire tlb_supervisor;
	wire [(PAGE_NUM_BITS + (32 - (PAGE_NUM_BITS + 5))) + 4:0] new_tlb_value;
	wire lru_access_en;
	reg dt_valid_r [0:3];
	reg dt_snoop_valid_r [0:3];
	genvar port_way;
	generate
		for (port_way = 0; port_way < 4; port_way = port_way + 1) begin : port_drive_gen
			assign dt_valid[port_way] = dt_valid_r[port_way];
			assign dt_snoop_valid[port_way] = dt_snoop_valid_r[port_way];
		end
	endgenerate
	localparam [1:0] PIPE_MEM = 0;
	assign instruction_valid = (of_instruction_valid && (!wb_rollback_en || (wb_rollback_thread_idx != of_thread_idx))) && (of_instruction[21-:2] == PIPE_MEM);
	assign valid_cache_control = instruction_valid && of_instruction[3];
	localparam [3:0] MEM_CONTROL_REG = 4'b0110;
	assign cache_load_en = ((instruction_valid && (of_instruction[18-:4] != MEM_CONTROL_REG)) && of_instruction[19]) && of_instruction[14];
	assign scgath_lane = ~of_subcycle;
	assign request_addr_nxt = of_operand1[scgath_lane * 32+:32] + of_instruction[58-:32];
	assign new_tlb_value = of_store_value[0+:32];
	localparam [2:0] CACHE_TLB_INVAL = 3'b101;
	assign dt_invalidate_tlb_en = (valid_cache_control && (of_instruction[2-:3] == CACHE_TLB_INVAL)) && cr_supervisor_en[of_thread_idx];
	localparam [2:0] CACHE_TLB_INVAL_ALL = 3'b110;
	assign dt_invalidate_tlb_all_en = (valid_cache_control && (of_instruction[2-:3] == CACHE_TLB_INVAL_ALL)) && cr_supervisor_en[of_thread_idx];
	localparam [2:0] CACHE_DTLB_INSERT = 3'b000;
	assign update_dtlb_en = (valid_cache_control && (of_instruction[2-:3] == CACHE_DTLB_INSERT)) && cr_supervisor_en[of_thread_idx];
	localparam [2:0] CACHE_ITLB_INSERT = 3'b111;
	assign dt_update_itlb_en = (valid_cache_control && (of_instruction[2-:3] == CACHE_ITLB_INSERT)) && cr_supervisor_en[of_thread_idx];
	assign dt_update_itlb_supervisor = new_tlb_value[3];
	assign dt_update_itlb_global = new_tlb_value[4];
	assign dt_update_itlb_present = new_tlb_value[0];
	assign tlb_lookup_en = (((instruction_valid && (of_instruction[18-:4] != MEM_CONTROL_REG)) && !update_dtlb_en) && !dt_invalidate_tlb_en) && !dt_invalidate_tlb_all_en;
	assign dt_update_itlb_vpage_idx = of_operand1[31-:PAGE_NUM_BITS];
	assign dt_update_itlb_ppage_idx = new_tlb_value[PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))-:((PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))) >= (37 - (PAGE_NUM_BITS + 5)) ? ((PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))) - (37 - (PAGE_NUM_BITS + 5))) + 1 : ((37 - (PAGE_NUM_BITS + 5)) - (PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5)))) + 1)];
	assign dt_update_itlb_executable = new_tlb_value[2];
	assign dt_update_itlb_asid = cr_current_asid[(7 - of_thread_idx) * 8+:8];
	assign lru_access_en = instruction_valid && !mode_resilient;
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : way_tag_gen
			reg [15:0] line_valid;
			sram_2r1w #(
				.DATA_WIDTH(22),
				.SIZE(16),
				._sv2v_width_READ_DURING_WRITE(64),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_tags(
				.read1_en(cache_load_en),
				.read1_addr(request_addr_nxt[8-:4]),
				.read1_data(dt_tag[(3 - way_idx) * DCACHE_TAG_BITS+:DCACHE_TAG_BITS]),
				.read2_en(l2i_snoop_en),
				.read2_addr(l2i_snoop_set),
				.read2_data(dt_snoop_tag[(3 - way_idx) * DCACHE_TAG_BITS+:DCACHE_TAG_BITS]),
				.write_en(l2i_dtag_update_en_oh[way_idx]),
				.write_addr(l2i_dtag_update_set),
				.write_data(l2i_dtag_update_tag),
				.clk(clk)
			);
			always @(posedge clk or posedge reset)
				if (reset)
					line_valid <= {16 {1'sb0}};
				else begin
					// FIX E3: invalidate a line flagged by the data stage (uncorrectable ECC error or
					// multi-way hit). A refill in the same cycle wins, since it writes fresh data.
					if (dd_inval_en && dd_inval_way_oh[way_idx])
						line_valid[dd_inval_set] <= 1'b0;
					if (l2i_dtag_update_en_oh[way_idx])
						line_valid[l2i_dtag_update_set] <= l2i_dtag_update_valid;
				end
			always @(posedge clk) begin
				if (cache_load_en)
					if (l2i_dtag_update_en_oh[way_idx] && (l2i_dtag_update_set == request_addr_nxt[8-:4]))
						dt_valid_r[way_idx] <= l2i_dtag_update_valid;
					else if (dd_inval_en && dd_inval_way_oh[way_idx] && (dd_inval_set == request_addr_nxt[8-:4]))
						dt_valid_r[way_idx] <= 1'b0;
					else
						dt_valid_r[way_idx] <= line_valid[request_addr_nxt[8-:4]];
				if (l2i_snoop_en)
					if (l2i_dtag_update_en_oh[way_idx] && (l2i_dtag_update_set == l2i_snoop_set))
						dt_snoop_valid_r[way_idx] <= l2i_dtag_update_valid;
					else
						dt_snoop_valid_r[way_idx] <= line_valid[l2i_snoop_set];
			end
		end
	endgenerate
	tlb #(
		.NUM_ENTRIES(16),
		.NUM_WAYS(4)
	) dtlb(
		.lookup_en(tlb_lookup_en),
		.update_en(update_dtlb_en),
		.invalidate_en(dt_invalidate_tlb_en),
		.invalidate_all_en(dt_invalidate_tlb_all_en),
		.request_vpage_idx(request_addr_nxt[31-:PAGE_NUM_BITS]),
		.request_asid(cr_current_asid[(7 - of_thread_idx) * 8+:8]),
		.update_ppage_idx(new_tlb_value[PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))-:((PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))) >= (37 - (PAGE_NUM_BITS + 5)) ? ((PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5))) - (37 - (PAGE_NUM_BITS + 5))) + 1 : ((37 - (PAGE_NUM_BITS + 5)) - (PAGE_NUM_BITS + (36 - (PAGE_NUM_BITS + 5)))) + 1)]),
		.update_present(new_tlb_value[0]),
		.update_exe_writable(new_tlb_value[1]),
		.update_supervisor(new_tlb_value[3]),
		.update_global(new_tlb_value[4]),
		.lookup_ppage_idx(tlb_ppage_idx),
		.lookup_hit(tlb_hit),
		.lookup_present(tlb_present),
		.lookup_exe_writable(tlb_writable),
		.lookup_supervisor(tlb_supervisor),
		.clk(clk),
		.reset(reset)
	);
	always @(*)
		if (cr_mmu_en[dt_thread_idx]) begin
			dt_tlb_hit = tlb_hit;
			dt_tlb_writable = tlb_writable;
			dt_tlb_present = tlb_present;
			dt_tlb_supervisor = tlb_supervisor;
			ppage_idx = tlb_ppage_idx;
		end
		else begin
			dt_tlb_hit = 1;
			dt_tlb_writable = 1;
			dt_tlb_present = 1;
			dt_tlb_supervisor = 0;
			ppage_idx = fetched_addr[31-:PAGE_NUM_BITS];
		end
	cache_lru #(
		.NUM_WAYS(4),
		.NUM_SETS(16)
	) lru(
		.fill_en(l2i_dcache_lru_fill_en),
		.fill_set(l2i_dcache_lru_fill_set[3:0]),
		.fill_way(dt_fill_lru[1:0]),
		.access_en(lru_access_en),
		.access_set(request_addr_nxt[8-:4]),
		.update_en(dd_update_lru_en),
		.update_way(dd_update_lru_way[1:0]),
		.clk(clk),
		.reset(reset)
	);
	always @(posedge clk) begin
		dt_instruction <= of_instruction;
		dt_mask_value <= of_mask_value;
		dt_thread_idx <= of_thread_idx;
		dt_store_value <= of_store_value;
		dt_subcycle <= of_subcycle;
		fetched_addr <= request_addr_nxt;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			dt_instruction_valid <= 1'b0;
		else
			dt_instruction_valid <= instruction_valid;
	assign dt_request_paddr = {ppage_idx, fetched_addr[31 - PAGE_NUM_BITS:0]};
	assign dt_request_vaddr = fetched_addr;
endmodule
