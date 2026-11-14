/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module core (
	clk,
	reset,
	thread_en,
	interrupt_req,
	l2_ready,
	l2_response_valid,
	l2_response,
	l2i_request_valid,
	l2i_request,
	ii_ready,
	ii_response_valid,
	ii_response,
	ior_request_valid,
	ior_request,
	ocd_halt,
	ocd_thread,
	ocd_core,
	ocd_inject_inst,
	ocd_inject_en,
	injected_complete,
	injected_rollback,
	ocd_data_from_host,
	ocd_data_update,
	cr_data_to_host,
	execution_mode,
	mode_normal,
	mode_protected,
	mode_resilient,
	adaptive_dcache_hit_event,
	adaptive_dcache_miss_event,
	adaptive_dcache_corr_error_event,
	adaptive_dcache_uncorr_error_event,
	cr_suspend_thread,
	cr_resume_thread,
	ts_instruction_valid_out,
	ts_instruction_out,
	ts_thread_idx_out,
	ts_subcycle_out,
	of_operand1_in,
	of_operand2_in,
	of_mask_value_in,
	of_store_value_in,
	of_instruction_in,
	of_instruction_valid_in,
	of_thread_idx_in,
	of_subcycle_in,
	wb_rollback_en_out,
	wb_rollback_thread_idx_out,
	wb_writeback_en_out,
	wb_writeback_thread_idx_out,
	wb_writeback_vector_out,
	wb_writeback_value_out,
	wb_writeback_mask_out,
	wb_writeback_reg_out
);
	parameter CORE_ID = 1'sb0;
	parameter RESET_PC = 1'sb0;
	parameter NUM_INTERRUPTS = 16;
	input clk;
	input reset;
	input wire [7:0] thread_en;
	input [NUM_INTERRUPTS - 1:0] interrupt_req;
	input l2_ready;
	input l2_response_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [549:0] l2_response;
	output wire l2i_request_valid;
	output wire [612:0] l2i_request;
	input ii_ready;
	input ii_response_valid;
	input wire [38:0] ii_response;
	output wire ior_request_valid;
	output wire [67:0] ior_request;
	input ocd_halt;
	input wire [2:0] ocd_thread;
	input wire [3:0] ocd_core;
	input wire [31:0] ocd_inject_inst;
	input ocd_inject_en;
	output reg injected_complete;
	output reg injected_rollback;
	input wire [31:0] ocd_data_from_host;
	input ocd_data_update;
	output wire [31:0] cr_data_to_host;
	input wire [1:0] execution_mode;
	input wire mode_normal;
	input wire mode_protected;
	input wire mode_resilient;
	output wire adaptive_dcache_hit_event;
	output wire adaptive_dcache_miss_event;
	output wire adaptive_dcache_corr_error_event;
	output wire adaptive_dcache_uncorr_error_event;
	localparam TOTAL_THREADS = 8;
	output wire [7:0] cr_suspend_thread;
	output wire [7:0] cr_resume_thread;
	output wire ts_instruction_valid_out;
	output wire [141:0] ts_instruction_out;
	output wire [2:0] ts_thread_idx_out;
	output wire [2:0] ts_subcycle_out;
	input wire [255:0] of_operand1_in;
	input wire [255:0] of_operand2_in;
	input wire [7:0] of_mask_value_in;
	input wire [255:0] of_store_value_in;
	input wire [141:0] of_instruction_in;
	input wire of_instruction_valid_in;
	input wire [2:0] of_thread_idx_in;
	input wire [2:0] of_subcycle_in;
	output wire wb_rollback_en_out;
	output wire [2:0] wb_rollback_thread_idx_out;
	output wire wb_writeback_en_out;
	output wire [2:0] wb_writeback_thread_idx_out;
	output wire wb_writeback_vector_out;
	output wire [255:0] wb_writeback_value_out;
	output wire [7:0] wb_writeback_mask_out;
	output wire [4:0] wb_writeback_reg_out;
	localparam CORE_PERF_EVENTS = 14;
	localparam EVENT_IDX_WIDTH = 4;
	localparam NUM_PERF_COUNTERS = 2;
	wire core_selected_debug;
	wire [13:0] perf_events;
	wire [7:0] perf_event_select;
	wire [31:0] cr_creg_read_val;
	localparam ASID_WIDTH = 8;
	wire [63:0] cr_current_asid;
	wire [255:0] cr_eret_address;
	wire [31:0] cr_eret_subcycle;
	wire [7:0] cr_interrupt_en;
	wire [7:0] cr_interrupt_pending;
	wire [0:7] cr_mmu_en;
	wire [0:7] cr_supervisor_en;
	wire [31:0] cr_tlb_miss_handler;
	wire [31:0] cr_trap_handler;
	wire dd_cache_miss;
	wire [25:0] dd_cache_miss_addr;
	wire dd_cache_miss_sync;
	wire [2:0] dd_cache_miss_thread_idx;
	wire [4:0] dd_creg_index;
	wire dd_creg_read_en;
	wire dd_creg_write_en;
	wire [31:0] dd_creg_write_val;
	wire dd_dinvalidate_en;
	wire dd_flush_en;
	wire dd_iinvalidate_en;
	wire [141:0] dd_instruction;
	wire dd_instruction_valid;
	wire dd_io_access;
	wire [31:0] dd_io_addr;
	wire dd_io_read_en;
	wire [2:0] dd_io_thread_idx;
	wire dd_io_write_en;
	wire [31:0] dd_io_write_value;
	wire [7:0] dd_lane_mask;
	wire [255:0] dd_load_data;
	wire [7:0] dd_load_sync_pending;
	wire dd_membar_en;
	wire dd_perf_dcache_hit;
	wire dd_perf_dcache_miss;
	wire dd_perf_dcache_corr_error;
	wire dd_perf_dcache_uncorr_error;
	wire dd_perf_dtlb_miss;
	localparam DCACHE_TAG_BITS = 22;
	wire [31:0] dd_request_vaddr;
	wire dd_rollback_en;
	wire [31:0] dd_rollback_pc;
	wire [25:0] dd_store_addr;
	wire [25:0] dd_store_bypass_addr;
	wire [2:0] dd_store_bypass_thread_idx;
	wire [255:0] dd_store_data;
	wire dd_store_en;
	wire dd_inval_en;
	wire [3:0] dd_inval_way_oh;
	wire [3:0] dd_inval_set;
	wire [31:0] dd_store_mask;
	wire dd_store_sync;
	wire [2:0] dd_store_thread_idx;
	wire [2:0] dd_subcycle;
	wire dd_suspend_thread;
	wire [2:0] dd_thread_idx;
	wire dd_trap;
	wire [5:0] dd_trap_cause;
	wire dd_update_lru_en;
	wire [1:0] dd_update_lru_way;
	wire [1:0] dt_fill_lru;
	wire [141:0] dt_instruction;
	wire dt_instruction_valid;
	wire dt_invalidate_tlb_all_en;
	wire dt_invalidate_tlb_en;
	wire [7:0] dt_mask_value;
	wire [31:0] dt_request_paddr;
	wire [31:0] dt_request_vaddr;
	wire [87:0] dt_snoop_tag;
	wire [0:3] dt_snoop_valid;
	wire [255:0] dt_store_value;
	wire [2:0] dt_subcycle;
	wire [87:0] dt_tag;
	wire [2:0] dt_thread_idx;
	wire dt_tlb_hit;
	wire dt_tlb_present;
	wire dt_tlb_supervisor;
	wire dt_tlb_writable;
	wire [7:0] dt_update_itlb_asid;
	wire dt_update_itlb_en;
	wire dt_update_itlb_executable;
	wire dt_update_itlb_global;
	localparam PAGE_SIZE = 'h1000;
	localparam PAGE_NUM_BITS = 32 - $clog2('h1000);
	wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_ppage_idx;
	wire dt_update_itlb_present;
	wire dt_update_itlb_supervisor;
	wire [PAGE_NUM_BITS - 1:0] dt_update_itlb_vpage_idx;
	wire [0:3] dt_valid;
	wire [31:0] fx1_add_exponent;
	wire [3:0] fx1_add_result_sign;
	wire [3:0] fx1_equal;
	wire [23:0] fx1_ftoi_lshift;
	wire [141:0] fx1_instruction;
	wire fx1_instruction_valid;
	wire [3:0] fx1_logical_subtract;
	wire [3:0] fx1_mask_value;
	wire [31:0] fx1_mul_exponent;
	wire [3:0] fx1_mul_sign;
	wire [3:0] fx1_mul_underflow;
	wire [127:0] fx1_multiplicand;
	wire [127:0] fx1_multiplier;
	wire [3:0] fx1_result_inf;
	wire [3:0] fx1_result_nan;
	wire [23:0] fx1_se_align_shift;
	wire [127:0] fx1_significand_le;
	wire [127:0] fx1_significand_se;
	wire [2:0] fx1_subcycle;
	wire [2:0] fx1_thread_idx;
	wire [31:0] fx2_add_exponent;
	wire [3:0] fx2_add_result_sign;
	wire [3:0] fx2_equal;
	wire [23:0] fx2_ftoi_lshift;
	wire [3:0] fx2_guard;
	wire [141:0] fx2_instruction;
	wire fx2_instruction_valid;
	wire [3:0] fx2_logical_subtract;
	wire [3:0] fx2_mask_value;
	wire [31:0] fx2_mul_exponent;
	wire [3:0] fx2_mul_sign;
	wire [3:0] fx2_mul_underflow;
	wire [3:0] fx2_result_inf;
	wire [3:0] fx2_result_nan;
	wire [3:0] fx2_round;
	wire [127:0] fx2_significand_le;
	wire [255:0] fx2_significand_product;
	wire [127:0] fx2_significand_se;
	wire [3:0] fx2_sticky;
	wire [2:0] fx2_subcycle;
	wire [2:0] fx2_thread_idx;
	wire [31:0] fx3_add_exponent;
	wire [3:0] fx3_add_result_sign;
	wire [127:0] fx3_add_significand;
	wire [3:0] fx3_equal;
	wire [23:0] fx3_ftoi_lshift;
	wire [141:0] fx3_instruction;
	wire fx3_instruction_valid;
	wire [3:0] fx3_logical_subtract;
	wire [3:0] fx3_mask_value;
	wire [31:0] fx3_mul_exponent;
	wire [3:0] fx3_mul_sign;
	wire [3:0] fx3_mul_underflow;
	wire [3:0] fx3_result_inf;
	wire [3:0] fx3_result_nan;
	wire [255:0] fx3_significand_product;
	wire [2:0] fx3_subcycle;
	wire [2:0] fx3_thread_idx;
	wire [31:0] fx4_add_exponent;
	wire [3:0] fx4_add_result_sign;
	wire [127:0] fx4_add_significand;
	wire [3:0] fx4_equal;
	wire [141:0] fx4_instruction;
	wire fx4_instruction_valid;
	wire [3:0] fx4_logical_subtract;
	wire [3:0] fx4_mask_value;
	wire [31:0] fx4_mul_exponent;
	wire [3:0] fx4_mul_sign;
	wire [3:0] fx4_mul_underflow;
	wire [23:0] fx4_norm_shift;
	wire [3:0] fx4_result_inf;
	wire [3:0] fx4_result_nan;
	wire [255:0] fx4_significand_product;
	wire [2:0] fx4_subcycle;
	wire [2:0] fx4_thread_idx;
	wire [141:0] fx5_instruction;
	wire fx5_instruction_valid;
	wire [3:0] fx5_mask_value;
	wire [127:0] fx5_result;
	wire [2:0] fx5_subcycle;
	wire [2:0] fx5_thread_idx;
	wire [141:0] id_instruction;
	wire id_instruction_valid;
	wire [2:0] id_thread_idx;
	wire ifd_alignment_fault;
	wire ifd_cache_miss;
	wire [25:0] ifd_cache_miss_paddr;
	wire [2:0] ifd_cache_miss_thread_idx;
	wire ifd_executable_fault;
	wire ifd_inst_injected;
	wire [31:0] ifd_instruction;
	wire ifd_instruction_valid;
	wire ifd_near_miss;
	wire ifd_page_fault;
	wire [31:0] ifd_pc;
	wire ifd_perf_icache_hit;
	wire ifd_perf_icache_miss;
	wire ifd_perf_itlb_miss;
	wire ifd_supervisor_fault;
	wire [2:0] ifd_thread_idx;
	wire ifd_tlb_miss;
	wire ifd_update_lru_en;
	wire [1:0] ifd_update_lru_way;
	wire [1:0] ift_fill_lru;
	wire ift_instruction_requested;
	localparam ICACHE_TAG_BITS = 22;
	wire [31:0] ift_pc_paddr;
	wire [31:0] ift_pc_vaddr;
	wire [87:0] ift_tag;
	wire [2:0] ift_thread_idx;
	wire ift_tlb_executable;
	wire ift_tlb_hit;
	wire ift_tlb_present;
	wire ift_tlb_supervisor;
	wire [0:3] ift_valid;
	wire [7:0] ior_pending;
	wire [31:0] ior_read_value;
	wire ior_rollback_en;
	wire [7:0] ior_wake_bitmap;
	wire [141:0] ix_instruction;
	wire ix_instruction_valid;
	wire [7:0] ix_mask_value;
	wire ix_perf_cond_branch_not_taken;
	wire ix_perf_cond_branch_taken;
	wire ix_perf_uncond_branch;
	wire ix_privileged_op_fault;
	wire [255:0] ix_result;
	wire ix_rollback_en;
	wire [31:0] ix_rollback_pc;
	wire [2:0] ix_subcycle;
	wire [2:0] ix_thread_idx;
	wire l2i_dcache_lru_fill_en;
	wire [3:0] l2i_dcache_lru_fill_set;
	wire [7:0] l2i_dcache_wake_bitmap;
	wire [255:0] l2i_ddata_update_data;
	wire l2i_ddata_update_en;
	wire [3:0] l2i_ddata_update_set;
	wire [1:0] l2i_ddata_update_way;
	wire [3:0] l2i_dtag_update_en_oh;
	wire [3:0] l2i_dtag_update_set;
	wire [21:0] l2i_dtag_update_tag;
	wire l2i_dtag_update_valid;
	wire l2i_icache_lru_fill_en;
	wire [3:0] l2i_icache_lru_fill_set;
	wire [7:0] l2i_icache_wake_bitmap;
	wire [255:0] l2i_idata_update_data;
	wire l2i_idata_update_en;
	wire [3:0] l2i_idata_update_set;
	wire [1:0] l2i_idata_update_way;
	wire [3:0] l2i_itag_update_en;
	wire [3:0] l2i_itag_update_set;
	wire [21:0] l2i_itag_update_tag;
	wire l2i_itag_update_valid;
	wire l2i_perf_store;
	wire l2i_snoop_en;
	wire [3:0] l2i_snoop_set;
	wire [141:0] of_instruction;
	assign of_instruction = of_instruction_in;
	wire of_instruction_valid;
	assign of_instruction_valid = of_instruction_valid_in;
	wire [7:0] of_mask_value;
	assign of_mask_value = of_mask_value_in;
	wire [255:0] of_operand1;
	assign of_operand1 = of_operand1_in;
	wire [255:0] of_operand2;
	assign of_operand2 = of_operand2_in;
	wire [255:0] of_store_value;
	assign of_store_value = of_store_value_in;
	wire [2:0] of_subcycle;
	assign of_subcycle = of_subcycle_in;
	wire [2:0] of_thread_idx;
	assign of_thread_idx = of_thread_idx_in;
	wire [127:0] perf_event_count;
	wire sq_rollback_en;
	wire [255:0] sq_store_bypass_data;
	wire [31:0] sq_store_bypass_mask;
	wire [7:0] sq_store_sync_pending;
	wire sq_store_sync_success;
	wire [7:0] ts_fetch_en;
	wire [141:0] ts_instruction;
	assign ts_instruction_out = ts_instruction;
	wire ts_instruction_valid;
	assign ts_instruction_valid_out = ts_instruction_valid;
	wire ts_perf_instruction_issue;
	wire [2:0] ts_subcycle;
	assign ts_subcycle_out = ts_subcycle;
	wire [2:0] ts_thread_idx;
	assign ts_thread_idx_out = ts_thread_idx;
	wire wb_eret;
	wire wb_inst_injected;
	wire wb_perf_instruction_retire;
	wire wb_perf_interrupt;
	wire wb_perf_store_rollback;
	wire wb_rollback_en;
	wire [31:0] wb_rollback_pc;
	wire [1:0] wb_rollback_pipeline;
	wire [3:0] wb_rollback_subcycle;
	wire [2:0] wb_rollback_thread_idx;
	wire [7:0] wb_suspend_thread_oh;
	wire [14:0] wb_syscall_index;
	wire wb_trap;
	wire [31:0] wb_trap_access_vaddr;
	wire [5:0] wb_trap_cause;
	wire [31:0] wb_trap_pc;
	wire [3:0] wb_trap_subcycle;
	wire wb_writeback_en;
	wire wb_writeback_last_subcycle;
	wire [7:0] wb_writeback_mask;
	wire [4:0] wb_writeback_reg;
	wire [2:0] wb_writeback_thread_idx;
	wire [255:0] wb_writeback_value;
	wire wb_writeback_vector;
	assign wb_rollback_en_out = wb_rollback_en;
	assign wb_rollback_thread_idx_out = wb_rollback_thread_idx;
	assign wb_writeback_en_out = wb_writeback_en;
	assign wb_writeback_thread_idx_out = wb_writeback_thread_idx;
	assign wb_writeback_vector_out = wb_writeback_vector;
	assign wb_writeback_value_out = wb_writeback_value;
	assign wb_writeback_mask_out = wb_writeback_mask;
	assign wb_writeback_reg_out = wb_writeback_reg;
	ifetch_tag_stage #(.RESET_PC(RESET_PC)) ifetch_tag_stage(
		.clk(clk),
		.reset(reset),
		.ifd_update_lru_en(ifd_update_lru_en),
		.ifd_update_lru_way(ifd_update_lru_way),
		.ifd_cache_miss(ifd_cache_miss),
		.ifd_near_miss(ifd_near_miss),
		.ifd_cache_miss_thread_idx(ifd_cache_miss_thread_idx),
		.ift_instruction_requested(ift_instruction_requested),
		.ift_pc_paddr(ift_pc_paddr),
		.ift_pc_vaddr(ift_pc_vaddr),
		.ift_thread_idx(ift_thread_idx),
		.ift_tlb_hit(ift_tlb_hit),
		.ift_tlb_present(ift_tlb_present),
		.ift_tlb_executable(ift_tlb_executable),
		.ift_tlb_supervisor(ift_tlb_supervisor),
		.ift_tag(ift_tag),
		.ift_valid(ift_valid),
		.l2i_icache_lru_fill_en(l2i_icache_lru_fill_en),
		.l2i_icache_lru_fill_set(l2i_icache_lru_fill_set),
		.l2i_itag_update_en(l2i_itag_update_en),
		.l2i_itag_update_set(l2i_itag_update_set),
		.l2i_itag_update_tag(l2i_itag_update_tag),
		.l2i_itag_update_valid(l2i_itag_update_valid),
		.l2i_icache_wake_bitmap(l2i_icache_wake_bitmap),
		.ift_fill_lru(ift_fill_lru),
		.cr_mmu_en(cr_mmu_en),
		.cr_current_asid(cr_current_asid),
		.dt_invalidate_tlb_en(dt_invalidate_tlb_en),
		.dt_invalidate_tlb_all_en(dt_invalidate_tlb_all_en),
		.dt_update_itlb_asid(dt_update_itlb_asid),
		.dt_update_itlb_vpage_idx(dt_update_itlb_vpage_idx),
		.dt_update_itlb_en(dt_update_itlb_en),
		.dt_update_itlb_supervisor(dt_update_itlb_supervisor),
		.dt_update_itlb_global(dt_update_itlb_global),
		.dt_update_itlb_present(dt_update_itlb_present),
		.dt_update_itlb_executable(dt_update_itlb_executable),
		.dt_update_itlb_ppage_idx(dt_update_itlb_ppage_idx),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_rollback_pc(wb_rollback_pc),
		.ts_fetch_en(ts_fetch_en),
		.ocd_halt(ocd_halt),
		.ocd_thread(ocd_thread)
	);
	ifetch_data_stage ifetch_data_stage(
		.clk(clk),
		.reset(reset),
		.ift_instruction_requested(ift_instruction_requested),
		.ift_pc_paddr(ift_pc_paddr),
		.ift_pc_vaddr(ift_pc_vaddr),
		.ift_thread_idx(ift_thread_idx),
		.ift_tlb_hit(ift_tlb_hit),
		.ift_tlb_present(ift_tlb_present),
		.ift_tlb_executable(ift_tlb_executable),
		.ift_tlb_supervisor(ift_tlb_supervisor),
		.ift_tag(ift_tag),
		.ift_valid(ift_valid),
		.ifd_update_lru_en(ifd_update_lru_en),
		.ifd_update_lru_way(ifd_update_lru_way),
		.ifd_near_miss(ifd_near_miss),
		.l2i_idata_update_en(l2i_idata_update_en),
		.l2i_idata_update_way(l2i_idata_update_way),
		.l2i_idata_update_set(l2i_idata_update_set),
		.l2i_idata_update_data(l2i_idata_update_data),
		.l2i_itag_update_en(l2i_itag_update_en),
		.l2i_itag_update_set(l2i_itag_update_set),
		.l2i_itag_update_tag(l2i_itag_update_tag),
		.ifd_cache_miss(ifd_cache_miss),
		.ifd_cache_miss_paddr(ifd_cache_miss_paddr),
		.ifd_cache_miss_thread_idx(ifd_cache_miss_thread_idx),
		.cr_supervisor_en(cr_supervisor_en),
		.ifd_instruction(ifd_instruction),
		.ifd_instruction_valid(ifd_instruction_valid),
		.ifd_pc(ifd_pc),
		.ifd_thread_idx(ifd_thread_idx),
		.ifd_alignment_fault(ifd_alignment_fault),
		.ifd_tlb_miss(ifd_tlb_miss),
		.ifd_supervisor_fault(ifd_supervisor_fault),
		.ifd_page_fault(ifd_page_fault),
		.ifd_executable_fault(ifd_executable_fault),
		.ifd_inst_injected(ifd_inst_injected),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.ifd_perf_icache_hit(ifd_perf_icache_hit),
		.ifd_perf_icache_miss(ifd_perf_icache_miss),
		.ifd_perf_itlb_miss(ifd_perf_itlb_miss),
		.core_selected_debug(core_selected_debug),
		.ocd_halt(ocd_halt),
		.ocd_inject_inst(ocd_inject_inst),
		.ocd_inject_en(ocd_inject_en),
		.ocd_thread(ocd_thread)
	);
	instruction_decode_stage instruction_decode_stage(
		.clk(clk),
		.reset(reset),
		.ifd_instruction_valid(ifd_instruction_valid),
		.ifd_instruction(ifd_instruction),
		.ifd_inst_injected(ifd_inst_injected),
		.ifd_pc(ifd_pc),
		.ifd_thread_idx(ifd_thread_idx),
		.ifd_alignment_fault(ifd_alignment_fault),
		.ifd_supervisor_fault(ifd_supervisor_fault),
		.ifd_page_fault(ifd_page_fault),
		.ifd_executable_fault(ifd_executable_fault),
		.ifd_tlb_miss(ifd_tlb_miss),
		.dd_load_sync_pending(dd_load_sync_pending),
		.sq_store_sync_pending(sq_store_sync_pending),
		.id_instruction(id_instruction),
		.id_instruction_valid(id_instruction_valid),
		.id_thread_idx(id_thread_idx),
		.ior_pending(ior_pending),
		.cr_interrupt_en(cr_interrupt_en),
		.cr_interrupt_pending(cr_interrupt_pending),
		.ocd_halt(ocd_halt),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx)
	);
	thread_select_stage thread_select_stage(
		.clk(clk),
		.reset(reset),
		.id_instruction(id_instruction),
		.id_instruction_valid(id_instruction_valid),
		.id_thread_idx(id_thread_idx),
		.ts_fetch_en(ts_fetch_en),
		.ts_instruction_valid(ts_instruction_valid),
		.ts_instruction(ts_instruction),
		.ts_thread_idx(ts_thread_idx),
		.ts_subcycle(ts_subcycle),
		.wb_writeback_en(wb_writeback_en),
		.wb_writeback_thread_idx(wb_writeback_thread_idx),
		.wb_writeback_vector(wb_writeback_vector),
		.wb_writeback_reg(wb_writeback_reg),
		.wb_writeback_last_subcycle(wb_writeback_last_subcycle),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_pipeline(wb_rollback_pipeline),
		.wb_rollback_subcycle(wb_rollback_subcycle),
		.thread_en(thread_en),
		.wb_suspend_thread_oh(wb_suspend_thread_oh),
		.l2i_dcache_wake_bitmap(l2i_dcache_wake_bitmap),
		.ior_wake_bitmap(ior_wake_bitmap),
		.ts_perf_instruction_issue(ts_perf_instruction_issue)
	);
	// operand_fetch_stage instantiated at nyuzi.v level (Option A)
	dcache_data_stage dcache_data_stage(
		.dd_inval_en(dd_inval_en),
		.dd_inval_way_oh(dd_inval_way_oh),
		.dd_inval_set(dd_inval_set),
		.clk(clk),
		.reset(reset),
		.dd_load_sync_pending(dd_load_sync_pending),
		.dt_instruction_valid(dt_instruction_valid),
		.dt_instruction(dt_instruction),
		.dt_mask_value(dt_mask_value),
		.dt_thread_idx(dt_thread_idx),
		.dt_request_vaddr(dt_request_vaddr),
		.dt_request_paddr(dt_request_paddr),
		.dt_tlb_hit(dt_tlb_hit),
		.dt_tlb_present(dt_tlb_present),
		.dt_tlb_supervisor(dt_tlb_supervisor),
		.dt_tlb_writable(dt_tlb_writable),
		.dt_store_value(dt_store_value),
		.dt_subcycle(dt_subcycle),
		.dt_valid(dt_valid),
		.dt_tag(dt_tag),
		.mode_normal(mode_normal),
		.mode_protected(mode_protected),
		.mode_resilient(mode_resilient),
		.dd_update_lru_en(dd_update_lru_en),
		.dd_update_lru_way(dd_update_lru_way),
		.dd_io_write_en(dd_io_write_en),
		.dd_io_read_en(dd_io_read_en),
		.dd_io_thread_idx(dd_io_thread_idx),
		.dd_io_addr(dd_io_addr),
		.dd_io_write_value(dd_io_write_value),
		.dd_instruction_valid(dd_instruction_valid),
		.dd_instruction(dd_instruction),
		.dd_lane_mask(dd_lane_mask),
		.dd_thread_idx(dd_thread_idx),
		.dd_request_vaddr(dd_request_vaddr),
		.dd_subcycle(dd_subcycle),
		.dd_rollback_en(dd_rollback_en),
		.dd_rollback_pc(dd_rollback_pc),
		.dd_load_data(dd_load_data),
		.dd_suspend_thread(dd_suspend_thread),
		.dd_io_access(dd_io_access),
		.dd_trap(dd_trap),
		.dd_trap_cause(dd_trap_cause),
		.cr_supervisor_en(cr_supervisor_en),
		.dd_creg_write_en(dd_creg_write_en),
		.dd_creg_read_en(dd_creg_read_en),
		.dd_creg_index(dd_creg_index),
		.dd_creg_write_val(dd_creg_write_val),
		.l2i_ddata_update_en(l2i_ddata_update_en),
		.l2i_ddata_update_way(l2i_ddata_update_way),
		.l2i_ddata_update_set(l2i_ddata_update_set),
		.l2i_ddata_update_data(l2i_ddata_update_data),
		.l2i_dtag_update_en_oh(l2i_dtag_update_en_oh),
		.l2i_dtag_update_set(l2i_dtag_update_set),
		.l2i_dtag_update_tag(l2i_dtag_update_tag),
		.dd_cache_miss(dd_cache_miss),
		.dd_cache_miss_addr(dd_cache_miss_addr),
		.dd_cache_miss_thread_idx(dd_cache_miss_thread_idx),
		.dd_cache_miss_sync(dd_cache_miss_sync),
		.dd_store_en(dd_store_en),
		.dd_flush_en(dd_flush_en),
		.dd_membar_en(dd_membar_en),
		.dd_iinvalidate_en(dd_iinvalidate_en),
		.dd_dinvalidate_en(dd_dinvalidate_en),
		.dd_store_mask(dd_store_mask),
		.dd_store_addr(dd_store_addr),
		.dd_store_data(dd_store_data),
		.dd_store_thread_idx(dd_store_thread_idx),
		.dd_store_sync(dd_store_sync),
		.dd_store_bypass_addr(dd_store_bypass_addr),
		.dd_store_bypass_thread_idx(dd_store_bypass_thread_idx),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_rollback_pipeline(wb_rollback_pipeline),
		.dd_perf_dcache_hit(dd_perf_dcache_hit),
		.dd_perf_dcache_miss(dd_perf_dcache_miss),
		.dd_perf_dcache_corr_error(dd_perf_dcache_corr_error),
		.dd_perf_dcache_uncorr_error(dd_perf_dcache_uncorr_error),
		.dd_perf_dtlb_miss(dd_perf_dtlb_miss)
	);
	dcache_tag_stage dcache_tag_stage(
		.dd_inval_en(dd_inval_en),
		.dd_inval_way_oh(dd_inval_way_oh),
		.dd_inval_set(dd_inval_set),
		.clk(clk),
		.reset(reset),
		.of_operand1(of_operand1),
		.of_mask_value(of_mask_value),
		.of_store_value(of_store_value),
		.of_instruction_valid(of_instruction_valid),
		.of_instruction(of_instruction),
		.of_thread_idx(of_thread_idx),
		.of_subcycle(of_subcycle),
		.execution_mode(execution_mode),
		.mode_normal(mode_normal),
		.mode_protected(mode_protected),
		.mode_resilient(mode_resilient),
		.dd_update_lru_en(dd_update_lru_en),
		.dd_update_lru_way(dd_update_lru_way),
		.dt_instruction_valid(dt_instruction_valid),
		.dt_instruction(dt_instruction),
		.dt_mask_value(dt_mask_value),
		.dt_thread_idx(dt_thread_idx),
		.dt_request_vaddr(dt_request_vaddr),
		.dt_request_paddr(dt_request_paddr),
		.dt_tlb_hit(dt_tlb_hit),
		.dt_tlb_writable(dt_tlb_writable),
		.dt_store_value(dt_store_value),
		.dt_subcycle(dt_subcycle),
		.dt_valid(dt_valid),
		.dt_tag(dt_tag),
		.dt_tlb_supervisor(dt_tlb_supervisor),
		.dt_tlb_present(dt_tlb_present),
		.dt_invalidate_tlb_en(dt_invalidate_tlb_en),
		.dt_invalidate_tlb_all_en(dt_invalidate_tlb_all_en),
		.dt_update_itlb_en(dt_update_itlb_en),
		.dt_update_itlb_asid(dt_update_itlb_asid),
		.dt_update_itlb_vpage_idx(dt_update_itlb_vpage_idx),
		.dt_update_itlb_ppage_idx(dt_update_itlb_ppage_idx),
		.dt_update_itlb_present(dt_update_itlb_present),
		.dt_update_itlb_supervisor(dt_update_itlb_supervisor),
		.dt_update_itlb_global(dt_update_itlb_global),
		.dt_update_itlb_executable(dt_update_itlb_executable),
		.l2i_dcache_lru_fill_en(l2i_dcache_lru_fill_en),
		.l2i_dcache_lru_fill_set(l2i_dcache_lru_fill_set),
		.l2i_dtag_update_en_oh(l2i_dtag_update_en_oh),
		.l2i_dtag_update_set(l2i_dtag_update_set),
		.l2i_dtag_update_tag(l2i_dtag_update_tag),
		.l2i_dtag_update_valid(l2i_dtag_update_valid),
		.l2i_snoop_en(l2i_snoop_en),
		.l2i_snoop_set(l2i_snoop_set),
		.dt_snoop_valid(dt_snoop_valid),
		.dt_snoop_tag(dt_snoop_tag),
		.dt_fill_lru(dt_fill_lru),
		.cr_mmu_en(cr_mmu_en),
		.cr_supervisor_en(cr_supervisor_en),
		.cr_current_asid(cr_current_asid),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx)
	);
	int_execute_stage int_execute_stage(
		.clk(clk),
		.reset(reset),
		.of_operand1(of_operand1),
		.of_operand2(of_operand2),
		.of_mask_value(of_mask_value),
		.of_instruction_valid(of_instruction_valid),
		.of_instruction(of_instruction),
		.of_thread_idx(of_thread_idx),
		.of_subcycle(of_subcycle),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.ix_instruction_valid(ix_instruction_valid),
		.ix_instruction(ix_instruction),
		.ix_result(ix_result),
		.ix_mask_value(ix_mask_value),
		.ix_thread_idx(ix_thread_idx),
		.ix_rollback_en(ix_rollback_en),
		.ix_rollback_pc(ix_rollback_pc),
		.ix_subcycle(ix_subcycle),
		.ix_privileged_op_fault(ix_privileged_op_fault),
		.cr_eret_address(cr_eret_address),
		.cr_supervisor_en(cr_supervisor_en),
		.ix_perf_uncond_branch(ix_perf_uncond_branch),
		.ix_perf_cond_branch_taken(ix_perf_cond_branch_taken),
		.ix_perf_cond_branch_not_taken(ix_perf_cond_branch_not_taken)
	);
	fp_execute_stage1 fp_execute_stage1(
		.clk(clk),
		.reset(reset),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.of_operand1(of_operand1),
		.of_operand2(of_operand2),
		.of_mask_value(of_mask_value),
		.of_instruction_valid(of_instruction_valid),
		.of_instruction(of_instruction),
		.of_thread_idx(of_thread_idx),
		.of_subcycle(of_subcycle),
		.fx1_instruction_valid(fx1_instruction_valid),
		.fx1_instruction(fx1_instruction),
		.fx1_mask_value(fx1_mask_value),
		.fx1_thread_idx(fx1_thread_idx),
		.fx1_subcycle(fx1_subcycle),
		.fx1_result_inf(fx1_result_inf),
		.fx1_result_nan(fx1_result_nan),
		.fx1_equal(fx1_equal),
		.fx1_ftoi_lshift(fx1_ftoi_lshift),
		.fx1_significand_le(fx1_significand_le),
		.fx1_significand_se(fx1_significand_se),
		.fx1_se_align_shift(fx1_se_align_shift),
		.fx1_add_exponent(fx1_add_exponent),
		.fx1_logical_subtract(fx1_logical_subtract),
		.fx1_add_result_sign(fx1_add_result_sign),
		.fx1_multiplicand(fx1_multiplicand),
		.fx1_multiplier(fx1_multiplier),
		.fx1_mul_exponent(fx1_mul_exponent),
		.fx1_mul_underflow(fx1_mul_underflow),
		.fx1_mul_sign(fx1_mul_sign)
	);
	fp_execute_stage2 fp_execute_stage2(
		.clk(clk),
		.reset(reset),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_rollback_pipeline(wb_rollback_pipeline),
		.fx1_mask_value(fx1_mask_value),
		.fx1_instruction_valid(fx1_instruction_valid),
		.fx1_instruction(fx1_instruction),
		.fx1_thread_idx(fx1_thread_idx),
		.fx1_subcycle(fx1_subcycle),
		.fx1_result_inf(fx1_result_inf),
		.fx1_result_nan(fx1_result_nan),
		.fx1_equal(fx1_equal),
		.fx1_ftoi_lshift(fx1_ftoi_lshift),
		.fx1_significand_le(fx1_significand_le),
		.fx1_significand_se(fx1_significand_se),
		.fx1_logical_subtract(fx1_logical_subtract),
		.fx1_se_align_shift(fx1_se_align_shift),
		.fx1_add_exponent(fx1_add_exponent),
		.fx1_add_result_sign(fx1_add_result_sign),
		.fx1_mul_exponent(fx1_mul_exponent),
		.fx1_mul_sign(fx1_mul_sign),
		.fx1_multiplicand(fx1_multiplicand),
		.fx1_multiplier(fx1_multiplier),
		.fx1_mul_underflow(fx1_mul_underflow),
		.fx2_instruction_valid(fx2_instruction_valid),
		.fx2_instruction(fx2_instruction),
		.fx2_mask_value(fx2_mask_value),
		.fx2_thread_idx(fx2_thread_idx),
		.fx2_subcycle(fx2_subcycle),
		.fx2_result_inf(fx2_result_inf),
		.fx2_result_nan(fx2_result_nan),
		.fx2_equal(fx2_equal),
		.fx2_ftoi_lshift(fx2_ftoi_lshift),
		.fx2_logical_subtract(fx2_logical_subtract),
		.fx2_add_result_sign(fx2_add_result_sign),
		.fx2_significand_le(fx2_significand_le),
		.fx2_significand_se(fx2_significand_se),
		.fx2_add_exponent(fx2_add_exponent),
		.fx2_guard(fx2_guard),
		.fx2_round(fx2_round),
		.fx2_sticky(fx2_sticky),
		.fx2_significand_product(fx2_significand_product),
		.fx2_mul_exponent(fx2_mul_exponent),
		.fx2_mul_underflow(fx2_mul_underflow),
		.fx2_mul_sign(fx2_mul_sign)
	);
	fp_execute_stage3 fp_execute_stage3(
		.clk(clk),
		.reset(reset),
		.fx2_mask_value(fx2_mask_value),
		.fx2_instruction_valid(fx2_instruction_valid),
		.fx2_instruction(fx2_instruction),
		.fx2_thread_idx(fx2_thread_idx),
		.fx2_subcycle(fx2_subcycle),
		.fx2_result_inf(fx2_result_inf),
		.fx2_result_nan(fx2_result_nan),
		.fx2_equal(fx2_equal),
		.fx2_ftoi_lshift(fx2_ftoi_lshift),
		.fx2_significand_le(fx2_significand_le),
		.fx2_significand_se(fx2_significand_se),
		.fx2_logical_subtract(fx2_logical_subtract),
		.fx2_add_exponent(fx2_add_exponent),
		.fx2_add_result_sign(fx2_add_result_sign),
		.fx2_guard(fx2_guard),
		.fx2_round(fx2_round),
		.fx2_sticky(fx2_sticky),
		.fx2_significand_product(fx2_significand_product),
		.fx2_mul_exponent(fx2_mul_exponent),
		.fx2_mul_underflow(fx2_mul_underflow),
		.fx2_mul_sign(fx2_mul_sign),
		.fx3_instruction_valid(fx3_instruction_valid),
		.fx3_instruction(fx3_instruction),
		.fx3_mask_value(fx3_mask_value),
		.fx3_thread_idx(fx3_thread_idx),
		.fx3_subcycle(fx3_subcycle),
		.fx3_result_inf(fx3_result_inf),
		.fx3_result_nan(fx3_result_nan),
		.fx3_equal(fx3_equal),
		.fx3_ftoi_lshift(fx3_ftoi_lshift),
		.fx3_add_significand(fx3_add_significand),
		.fx3_add_exponent(fx3_add_exponent),
		.fx3_add_result_sign(fx3_add_result_sign),
		.fx3_logical_subtract(fx3_logical_subtract),
		.fx3_significand_product(fx3_significand_product),
		.fx3_mul_exponent(fx3_mul_exponent),
		.fx3_mul_underflow(fx3_mul_underflow),
		.fx3_mul_sign(fx3_mul_sign)
	);
	fp_execute_stage4 fp_execute_stage4(
		.clk(clk),
		.reset(reset),
		.fx3_mask_value(fx3_mask_value),
		.fx3_instruction_valid(fx3_instruction_valid),
		.fx3_instruction(fx3_instruction),
		.fx3_thread_idx(fx3_thread_idx),
		.fx3_subcycle(fx3_subcycle),
		.fx3_result_inf(fx3_result_inf),
		.fx3_result_nan(fx3_result_nan),
		.fx3_equal(fx3_equal),
		.fx3_ftoi_lshift(fx3_ftoi_lshift),
		.fx3_add_significand(fx3_add_significand),
		.fx3_add_exponent(fx3_add_exponent),
		.fx3_add_result_sign(fx3_add_result_sign),
		.fx3_logical_subtract(fx3_logical_subtract),
		.fx3_significand_product(fx3_significand_product),
		.fx3_mul_exponent(fx3_mul_exponent),
		.fx3_mul_underflow(fx3_mul_underflow),
		.fx3_mul_sign(fx3_mul_sign),
		.fx4_instruction_valid(fx4_instruction_valid),
		.fx4_instruction(fx4_instruction),
		.fx4_mask_value(fx4_mask_value),
		.fx4_thread_idx(fx4_thread_idx),
		.fx4_subcycle(fx4_subcycle),
		.fx4_result_inf(fx4_result_inf),
		.fx4_result_nan(fx4_result_nan),
		.fx4_equal(fx4_equal),
		.fx4_add_exponent(fx4_add_exponent),
		.fx4_add_significand(fx4_add_significand),
		.fx4_add_result_sign(fx4_add_result_sign),
		.fx4_logical_subtract(fx4_logical_subtract),
		.fx4_norm_shift(fx4_norm_shift),
		.fx4_significand_product(fx4_significand_product),
		.fx4_mul_exponent(fx4_mul_exponent),
		.fx4_mul_underflow(fx4_mul_underflow),
		.fx4_mul_sign(fx4_mul_sign)
	);
	fp_execute_stage5 fp_execute_stage5(
		.clk(clk),
		.reset(reset),
		.fx4_mask_value(fx4_mask_value),
		.fx4_instruction_valid(fx4_instruction_valid),
		.fx4_instruction(fx4_instruction),
		.fx4_thread_idx(fx4_thread_idx),
		.fx4_subcycle(fx4_subcycle),
		.fx4_result_inf(fx4_result_inf),
		.fx4_result_nan(fx4_result_nan),
		.fx4_equal(fx4_equal),
		.fx4_add_exponent(fx4_add_exponent),
		.fx4_add_significand(fx4_add_significand),
		.fx4_add_result_sign(fx4_add_result_sign),
		.fx4_logical_subtract(fx4_logical_subtract),
		.fx4_norm_shift(fx4_norm_shift),
		.fx4_significand_product(fx4_significand_product),
		.fx4_mul_exponent(fx4_mul_exponent),
		.fx4_mul_underflow(fx4_mul_underflow),
		.fx4_mul_sign(fx4_mul_sign),
		.fx5_instruction_valid(fx5_instruction_valid),
		.fx5_instruction(fx5_instruction),
		.fx5_mask_value(fx5_mask_value),
		.fx5_thread_idx(fx5_thread_idx),
		.fx5_subcycle(fx5_subcycle),
		.fx5_result(fx5_result)
	);
	writeback_stage writeback_stage(
		.clk(clk),
		.reset(reset),
		.fx5_instruction_valid(fx5_instruction_valid),
		.fx5_instruction(fx5_instruction),
		.fx5_result(fx5_result),
		.fx5_mask_value(fx5_mask_value),
		.fx5_thread_idx(fx5_thread_idx),
		.fx5_subcycle(fx5_subcycle),
		.ix_instruction_valid(ix_instruction_valid),
		.ix_instruction(ix_instruction),
		.ix_result(ix_result),
		.ix_thread_idx(ix_thread_idx),
		.ix_mask_value(ix_mask_value),
		.ix_rollback_en(ix_rollback_en),
		.ix_rollback_pc(ix_rollback_pc),
		.ix_subcycle(ix_subcycle),
		.ix_privileged_op_fault(ix_privileged_op_fault),
		.dd_instruction_valid(dd_instruction_valid),
		.dd_instruction(dd_instruction),
		.dd_lane_mask(dd_lane_mask),
		.dd_thread_idx(dd_thread_idx),
		.dd_request_vaddr(dd_request_vaddr),
		.dd_subcycle(dd_subcycle),
		.dd_rollback_en(dd_rollback_en),
		.dd_rollback_pc(dd_rollback_pc),
		.dd_load_data(dd_load_data),
		.dd_suspend_thread(dd_suspend_thread),
		.dd_io_access(dd_io_access),
		.dd_trap(dd_trap),
		.dd_trap_cause(dd_trap_cause),
		.sq_store_bypass_mask(sq_store_bypass_mask),
		.sq_store_bypass_data(sq_store_bypass_data),
		.sq_store_sync_success(sq_store_sync_success),
		.sq_rollback_en(sq_rollback_en),
		.ior_read_value(ior_read_value),
		.ior_rollback_en(ior_rollback_en),
		.cr_creg_read_val(cr_creg_read_val),
		.cr_trap_handler(cr_trap_handler),
		.cr_tlb_miss_handler(cr_tlb_miss_handler),
		.cr_eret_subcycle(cr_eret_subcycle),
		.wb_trap(wb_trap),
		.wb_trap_cause(wb_trap_cause),
		.wb_trap_pc(wb_trap_pc),
		.wb_trap_access_vaddr(wb_trap_access_vaddr),
		.wb_trap_subcycle(wb_trap_subcycle),
		.wb_syscall_index(wb_syscall_index),
		.wb_eret(wb_eret),
		.wb_rollback_en(wb_rollback_en),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_rollback_pc(wb_rollback_pc),
		.wb_rollback_pipeline(wb_rollback_pipeline),
		.wb_rollback_subcycle(wb_rollback_subcycle),
		.wb_writeback_en(wb_writeback_en),
		.wb_writeback_thread_idx(wb_writeback_thread_idx),
		.wb_writeback_vector(wb_writeback_vector),
		.wb_writeback_value(wb_writeback_value),
		.wb_writeback_mask(wb_writeback_mask),
		.wb_writeback_reg(wb_writeback_reg),
		.wb_writeback_last_subcycle(wb_writeback_last_subcycle),
		.wb_suspend_thread_oh(wb_suspend_thread_oh),
		.wb_inst_injected(wb_inst_injected),
		.wb_perf_instruction_retire(wb_perf_instruction_retire),
		.wb_perf_store_rollback(wb_perf_store_rollback),
		.wb_perf_interrupt(wb_perf_interrupt)
	);
	control_registers #(
		.CORE_ID(CORE_ID),
		.NUM_INTERRUPTS(NUM_INTERRUPTS),
		.NUM_PERF_EVENTS(CORE_PERF_EVENTS)
	) control_registers(
		.cr_perf_event_select0(perf_event_select[0+:4]),
		.cr_perf_event_select1(perf_event_select[4+:4]),
		.perf_event_count0(perf_event_count[0+:64]),
		.perf_event_count1(perf_event_count[64+:64]),
		.clk(clk),
		.reset(reset),
		.interrupt_req(interrupt_req),
		.cr_eret_address(cr_eret_address),
		.cr_mmu_en(cr_mmu_en),
		.cr_supervisor_en(cr_supervisor_en),
		.cr_current_asid(cr_current_asid),
		.cr_suspend_thread(cr_suspend_thread),
		.cr_resume_thread(cr_resume_thread),
		.cr_interrupt_pending(cr_interrupt_pending),
		.cr_interrupt_en(cr_interrupt_en),
		.dt_thread_idx(dt_thread_idx),
		.dd_creg_write_en(dd_creg_write_en),
		.dd_creg_read_en(dd_creg_read_en),
		.dd_creg_index(dd_creg_index),
		.dd_creg_write_val(dd_creg_write_val),
		.wb_trap(wb_trap),
		.wb_eret(wb_eret),
		.wb_trap_cause(wb_trap_cause),
		.wb_trap_pc(wb_trap_pc),
		.wb_trap_access_vaddr(wb_trap_access_vaddr),
		.wb_rollback_thread_idx(wb_rollback_thread_idx),
		.wb_trap_subcycle(wb_trap_subcycle),
		.wb_syscall_index(wb_syscall_index),
		.cr_creg_read_val(cr_creg_read_val),
		.cr_eret_subcycle(cr_eret_subcycle),
		.cr_trap_handler(cr_trap_handler),
		.cr_tlb_miss_handler(cr_tlb_miss_handler),
		.ocd_data_from_host(ocd_data_from_host),
		.ocd_data_update(ocd_data_update),
		.cr_data_to_host(cr_data_to_host)
	);
	l1_l2_interface #(.CORE_ID(CORE_ID)) l1_l2_interface(
		.clk(clk),
		.reset(reset),
		.l2_ready(l2_ready),
		.l2_response_valid(l2_response_valid),
		.l2_response(l2_response),
		.execution_mode(execution_mode),
		.mode_normal(mode_normal),
		.mode_protected(mode_protected),
		.mode_resilient(mode_resilient),
		.l2i_request_valid(l2i_request_valid),
		.l2i_request(l2i_request),
		.l2i_icache_lru_fill_en(l2i_icache_lru_fill_en),
		.l2i_icache_lru_fill_set(l2i_icache_lru_fill_set),
		.l2i_itag_update_en(l2i_itag_update_en),
		.l2i_itag_update_set(l2i_itag_update_set),
		.l2i_itag_update_tag(l2i_itag_update_tag),
		.l2i_itag_update_valid(l2i_itag_update_valid),
		.sq_store_sync_pending(sq_store_sync_pending),
		.ift_fill_lru(ift_fill_lru),
		.ifd_cache_miss(ifd_cache_miss),
		.ifd_cache_miss_paddr(ifd_cache_miss_paddr),
		.ifd_cache_miss_thread_idx(ifd_cache_miss_thread_idx),
		.l2i_idata_update_en(l2i_idata_update_en),
		.l2i_idata_update_way(l2i_idata_update_way),
		.l2i_idata_update_set(l2i_idata_update_set),
		.l2i_idata_update_data(l2i_idata_update_data),
		.l2i_dcache_wake_bitmap(l2i_dcache_wake_bitmap),
		.l2i_icache_wake_bitmap(l2i_icache_wake_bitmap),
		.dt_snoop_valid(dt_snoop_valid),
		.dt_snoop_tag(dt_snoop_tag),
		.dt_fill_lru(dt_fill_lru),
		.l2i_snoop_en(l2i_snoop_en),
		.l2i_snoop_set(l2i_snoop_set),
		.l2i_dtag_update_en_oh(l2i_dtag_update_en_oh),
		.l2i_dtag_update_set(l2i_dtag_update_set),
		.l2i_dtag_update_tag(l2i_dtag_update_tag),
		.l2i_dtag_update_valid(l2i_dtag_update_valid),
		.l2i_dcache_lru_fill_en(l2i_dcache_lru_fill_en),
		.l2i_dcache_lru_fill_set(l2i_dcache_lru_fill_set),
		.dd_cache_miss(dd_cache_miss),
		.dd_cache_miss_addr(dd_cache_miss_addr),
		.dd_cache_miss_thread_idx(dd_cache_miss_thread_idx),
		.dd_cache_miss_sync(dd_cache_miss_sync),
		.dd_store_en(dd_store_en),
		.dd_flush_en(dd_flush_en),
		.dd_membar_en(dd_membar_en),
		.dd_iinvalidate_en(dd_iinvalidate_en),
		.dd_dinvalidate_en(dd_dinvalidate_en),
		.dd_store_mask(dd_store_mask),
		.dd_store_addr(dd_store_addr),
		.dd_store_data(dd_store_data),
		.dd_store_thread_idx(dd_store_thread_idx),
		.dd_store_sync(dd_store_sync),
		.dd_store_bypass_addr(dd_store_bypass_addr),
		.dd_store_bypass_thread_idx(dd_store_bypass_thread_idx),
		.l2i_ddata_update_en(l2i_ddata_update_en),
		.l2i_ddata_update_way(l2i_ddata_update_way),
		.l2i_ddata_update_set(l2i_ddata_update_set),
		.l2i_ddata_update_data(l2i_ddata_update_data),
		.sq_store_bypass_mask(sq_store_bypass_mask),
		.sq_store_sync_success(sq_store_sync_success),
		.sq_store_bypass_data(sq_store_bypass_data),
		.sq_rollback_en(sq_rollback_en),
		.l2i_perf_store(l2i_perf_store)
	);
	io_request_queue #(.CORE_ID(CORE_ID)) io_request_queue(
		.clk(clk),
		.reset(reset),
		.dd_io_write_en(dd_io_write_en),
		.dd_io_read_en(dd_io_read_en),
		.dd_io_thread_idx(dd_io_thread_idx),
		.dd_io_addr(dd_io_addr),
		.dd_io_write_value(dd_io_write_value),
		.ior_read_value(ior_read_value),
		.ior_rollback_en(ior_rollback_en),
		.ior_pending(ior_pending),
		.ior_wake_bitmap(ior_wake_bitmap),
		.ii_ready(ii_ready),
		.ii_response_valid(ii_response_valid),
		.ii_response(ii_response),
		.ior_request_valid(ior_request_valid),
		.ior_request(ior_request)
	);
	assign core_selected_debug = CORE_ID == ocd_core;
	reg ecc_corr_event_q;
	reg ecc_uncorr_event_q;
	always @(posedge clk or posedge reset)
		if (reset) begin
			ecc_corr_event_q <= 1'b0;
			ecc_uncorr_event_q <= 1'b0;
		end
		else begin
			ecc_corr_event_q <= dd_perf_dcache_corr_error;
			ecc_uncorr_event_q <= dd_perf_dcache_uncorr_error;
		end
	always @(posedge clk) begin
		injected_complete <= wb_inst_injected & !wb_rollback_en;
		injected_rollback <= wb_inst_injected & wb_rollback_en;
	end
	assign perf_events = {ix_perf_cond_branch_not_taken, ix_perf_cond_branch_taken, ix_perf_uncond_branch, dd_perf_dtlb_miss, dd_perf_dcache_hit, dd_perf_dcache_miss, ifd_perf_itlb_miss, ifd_perf_icache_hit, ifd_perf_icache_miss, ts_perf_instruction_issue, wb_perf_instruction_retire, l2i_perf_store, wb_perf_store_rollback, wb_perf_interrupt};
	assign adaptive_dcache_hit_event = dd_perf_dcache_hit;
	assign adaptive_dcache_miss_event = dd_perf_dcache_miss;
	// FIX E1: the error events were delayed one cycle (ecc_*_event_q) but the adaptive counters in
	// nyuzi.v only count an error in a cycle that also has a hit or miss event. A lone load with an
	// error was therefore dropped from the window counts. Use the undelayed events, which are
	// registered in the same stage and cycle as the hit/miss events.
	assign adaptive_dcache_corr_error_event = dd_perf_dcache_corr_error;
	assign adaptive_dcache_uncorr_error_event = dd_perf_dcache_uncorr_error;
	performance_counters #(
		.NUM_EVENTS(CORE_PERF_EVENTS),
		.NUM_COUNTERS(2)
	) performance_counters(
		.clk(clk),
		.reset(reset),
		.perf_events(perf_events),
		.perf_event_select(perf_event_select),
		.perf_event_count(perf_event_count)
	);
endmodule
