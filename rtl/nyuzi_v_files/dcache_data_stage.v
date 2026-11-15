/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module dcache_data_stage (
	dd_inval_en,
	dd_inval_way_oh,
	dd_inval_set,
	clk,
	reset,
	dd_load_sync_pending,
	dt_instruction_valid,
	dt_instruction,
	dt_mask_value,
	dt_thread_idx,
	dt_request_vaddr,
	dt_request_paddr,
	dt_tlb_hit,
	dt_tlb_present,
	dt_tlb_supervisor,
	dt_tlb_writable,
	dt_store_value,
	dt_subcycle,
	dt_valid,
	dt_tag,
	mode_normal,
	mode_protected,
	mode_resilient,
	dd_update_lru_en,
	dd_update_lru_way,
	dd_io_write_en,
	dd_io_read_en,
	dd_io_thread_idx,
	dd_io_addr,
	dd_io_write_value,
	dd_instruction_valid,
	dd_instruction,
	dd_lane_mask,
	dd_thread_idx,
	dd_request_vaddr,
	dd_subcycle,
	dd_rollback_en,
	dd_rollback_pc,
	dd_load_data,
	dd_suspend_thread,
	dd_io_access,
	dd_trap,
	dd_trap_cause,
	cr_supervisor_en,
	dd_creg_write_en,
	dd_creg_read_en,
	dd_creg_index,
	dd_creg_write_val,
	l2i_ddata_update_en,
	l2i_ddata_update_way,
	l2i_ddata_update_set,
	l2i_ddata_update_data,
	l2i_dtag_update_en_oh,
	l2i_dtag_update_set,
	l2i_dtag_update_tag,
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
	wb_rollback_en,
	wb_rollback_thread_idx,
	wb_rollback_pipeline,
	dd_perf_dcache_hit,
	dd_perf_dcache_miss,
	dd_perf_dcache_corr_error,
	dd_perf_dcache_uncorr_error,
	dd_perf_dtlb_miss
);
	input clk;
	input reset;
	output reg [7:0] dd_load_sync_pending;
	input dt_instruction_valid;
	localparam NUM_VECTOR_LANES = 8;
	input wire [141:0] dt_instruction;
	input wire [7:0] dt_mask_value;
	input wire [2:0] dt_thread_idx;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	localparam DCACHE_TAG_BITS = 22;
	input wire [31:0] dt_request_vaddr;
	input wire [31:0] dt_request_paddr;
	input dt_tlb_hit;
	input dt_tlb_present;
	input dt_tlb_supervisor;
	input dt_tlb_writable;
	input wire [255:0] dt_store_value;
	input wire [2:0] dt_subcycle;
	input [0:3] dt_valid;
	input wire [87:0] dt_tag;
	input wire mode_normal;
	input wire mode_protected;
	input wire mode_resilient;
	output wire dd_update_lru_en;
	output wire [1:0] dd_update_lru_way;
	output wire dd_io_write_en;
	output wire dd_io_read_en;
	output wire [2:0] dd_io_thread_idx;
	output wire [31:0] dd_io_addr;
	output wire [31:0] dd_io_write_value;
	output reg dd_instruction_valid;
	output reg [141:0] dd_instruction;
	output reg [7:0] dd_lane_mask;
	output reg [2:0] dd_thread_idx;
	output reg [31:0] dd_request_vaddr;
	output reg [2:0] dd_subcycle;
	output wire dd_rollback_en;
	output wire dd_inval_en;
	output wire [3:0] dd_inval_way_oh;
	output wire [3:0] dd_inval_set;
	reg dd_rollback_en_r;
	output reg [31:0] dd_rollback_pc;
	localparam CACHE_LINE_BITS = 256;
	output wire [255:0] dd_load_data;
	output reg dd_suspend_thread;
	output reg dd_io_access;
	output reg dd_trap;
	output reg [5:0] dd_trap_cause;
	input wire [0:7] cr_supervisor_en;
	output wire dd_creg_write_en;
	output wire dd_creg_read_en;
	output wire [4:0] dd_creg_index;
	output wire [31:0] dd_creg_write_val;
	input l2i_ddata_update_en;
	input wire [1:0] l2i_ddata_update_way;
	input wire [3:0] l2i_ddata_update_set;
	input wire [255:0] l2i_ddata_update_data;
	input [3:0] l2i_dtag_update_en_oh;
	input wire [3:0] l2i_dtag_update_set;
	input wire [21:0] l2i_dtag_update_tag;
	output wire dd_cache_miss;
	output wire [25:0] dd_cache_miss_addr;
	output wire [2:0] dd_cache_miss_thread_idx;
	output wire dd_cache_miss_sync;
	output wire dd_store_en;
	output wire dd_flush_en;
	output wire dd_membar_en;
	output wire dd_iinvalidate_en;
	output wire dd_dinvalidate_en;
	output wire [31:0] dd_store_mask;
	output wire [25:0] dd_store_addr;
	output reg [255:0] dd_store_data;
	output wire [2:0] dd_store_thread_idx;
	output wire dd_store_sync;
	output wire [25:0] dd_store_bypass_addr;
	output wire [2:0] dd_store_bypass_thread_idx;
	input wire wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	input wire [1:0] wb_rollback_pipeline;
	output reg dd_perf_dcache_hit;
	output reg dd_perf_dcache_miss;
	output wire dd_perf_dcache_corr_error;
	output wire dd_perf_dcache_uncorr_error;
	output reg dd_perf_dtlb_miss;
	wire memory_access_req;
	wire cached_access_req;
	wire cached_load_req;
	wire cached_store_req;
	wire creg_access_req;
	wire io_access_req;
	wire sync_access_req;
	wire cache_control_req;
	wire tlb_update_req;
	wire flush_req;
	wire iinvalidate_req;
	wire dinvalidate_req;
	wire membar_req;
	wire addr_in_io_region;
	reg unaligned_address;
	wire supervisor_fault;
	wire alignment_fault;
	wire privileged_op_fault;
	wire write_fault;
	wire tlb_miss;
	wire page_fault;
	wire any_fault;
	reg [7:0] word_store_mask;
	reg [3:0] byte_store_mask;
	localparam CACHE_LINE_WORDS = 8;
	wire [2:0] cache_lane_idx;
	wire [255:0] endian_twiddled_data;
	wire [31:0] lane_store_value;
	wire [7:0] cache_lane_mask;
	wire [7:0] subcycle_mask;
	wire [3:0] way_hit_oh;
	wire [1:0] way_hit_idx;
	wire cache_hit;
	wire cache_hit_raw;
	wire cache_force_miss;
	wire protected_cache_anomaly;
	reg protected_ecc_corrected;
	reg protected_ecc_uncorrectable;
	reg way_multi_hit;
	wire [31:0] dcache_request_addr;
	wire squash_instruction;
	wire cache_near_miss;
	wire [3:0] scgath_lane;
	reg tlb_read;
	wire fault_store_flag;
	wire lane_enabled;
	localparam signed [31:0] L1D_ECC_BITS_PER_WORD = 7;
	localparam signed [31:0] L1D_ECC_BITS = 56;
	wire [255:0] raw_dd_load_data;
	reg [255:0] corrected_dd_load_data;
	wire [55:0] raw_dd_load_ecc;
	wire [55:0] l2i_ddata_update_ecc;
	localparam [1:0] PIPE_MEM = 0;
	assign squash_instruction = (wb_rollback_en && (wb_rollback_thread_idx == dt_thread_idx)) && (wb_rollback_pipeline == PIPE_MEM);
	assign scgath_lane = ~dt_subcycle;
	function automatic [6:0] ecc_encode_word;
		input reg [31:0] d;
		reg [5:0] p;
		reg op;
		begin
			p[0] = ((((((((((((((((d[0] ^ d[1]) ^ d[3]) ^ d[4]) ^ d[6]) ^ d[8]) ^ d[10]) ^ d[11]) ^ d[13]) ^ d[15]) ^ d[17]) ^ d[19]) ^ d[21]) ^ d[23]) ^ d[25]) ^ d[26]) ^ d[28]) ^ d[30];
			p[1] = ((((((((((((((((d[0] ^ d[2]) ^ d[3]) ^ d[5]) ^ d[6]) ^ d[9]) ^ d[10]) ^ d[12]) ^ d[13]) ^ d[16]) ^ d[17]) ^ d[20]) ^ d[21]) ^ d[24]) ^ d[25]) ^ d[27]) ^ d[28]) ^ d[31];
			p[2] = ((((((((((((((((d[1] ^ d[2]) ^ d[3]) ^ d[7]) ^ d[8]) ^ d[9]) ^ d[10]) ^ d[14]) ^ d[15]) ^ d[16]) ^ d[17]) ^ d[22]) ^ d[23]) ^ d[24]) ^ d[25]) ^ d[29]) ^ d[30]) ^ d[31];
			p[3] = (((((((((((((d[4] ^ d[5]) ^ d[6]) ^ d[7]) ^ d[8]) ^ d[9]) ^ d[10]) ^ d[18]) ^ d[19]) ^ d[20]) ^ d[21]) ^ d[22]) ^ d[23]) ^ d[24]) ^ d[25];
			p[4] = (((((((((((((d[11] ^ d[12]) ^ d[13]) ^ d[14]) ^ d[15]) ^ d[16]) ^ d[17]) ^ d[18]) ^ d[19]) ^ d[20]) ^ d[21]) ^ d[22]) ^ d[23]) ^ d[24]) ^ d[25];
			p[5] = ((((d[26] ^ d[27]) ^ d[28]) ^ d[29]) ^ d[30]) ^ d[31];
			op = ^d ^ ^p;
			ecc_encode_word = {op, p};
		end
	endfunction
	function automatic [55:0] ecc_encode_cache_line;
		input reg [255:0] line_data;
		reg [55:0] encoded_ecc;
		begin
			encoded_ecc[0+:7] = ecc_encode_word(line_data[0+:32]);
			encoded_ecc[7+:7] = ecc_encode_word(line_data[32+:32]);
			encoded_ecc[14+:7] = ecc_encode_word(line_data[64+:32]);
			encoded_ecc[21+:7] = ecc_encode_word(line_data[96+:32]);
			encoded_ecc[28+:7] = ecc_encode_word(line_data[128+:32]);
			encoded_ecc[35+:7] = ecc_encode_word(line_data[160+:32]);
			encoded_ecc[42+:7] = ecc_encode_word(line_data[192+:32]);
			encoded_ecc[49+:7] = ecc_encode_word(line_data[224+:32]);
			ecc_encode_cache_line = encoded_ecc;
		end
	endfunction
	assign dd_load_data = ((mode_protected || mode_resilient) ? corrected_dd_load_data : raw_dd_load_data);
	idx_to_oh #(
		.NUM_SIGNALS(CACHE_LINE_WORDS),
		._sv2v_width_DIRECTION(32),
		.DIRECTION("LSB0")
	) idx_to_oh_subcycle(
		.one_hot(subcycle_mask),
		.index(dt_subcycle)
	);
	localparam [3:0] MEM_SCGATH_M = 4'b1110;
	assign lane_enabled = (!dt_instruction[19] || (dt_instruction[18-:4] != MEM_SCGATH_M)) || ((dt_mask_value & subcycle_mask) != 0);
	assign addr_in_io_region = dt_request_paddr[31:16] == 16'hffff;
	localparam [3:0] MEM_SYNC = 4'b0101;
	assign sync_access_req = dt_instruction[18-:4] == MEM_SYNC;
	localparam [3:0] MEM_CONTROL_REG = 4'b0110;
	assign memory_access_req = (((dt_instruction_valid && !squash_instruction) && dt_instruction[19]) && (dt_instruction[18-:4] != MEM_CONTROL_REG)) && lane_enabled;
	assign io_access_req = memory_access_req && addr_in_io_region;
	assign cached_access_req = memory_access_req && !addr_in_io_region;
	assign cached_load_req = cached_access_req && dt_instruction[14];
	assign cached_store_req = cached_access_req && !dt_instruction[14];
	assign cache_control_req = (dt_instruction_valid && !squash_instruction) && dt_instruction[3];
	localparam [2:0] CACHE_DFLUSH = 3'b010;
	assign flush_req = (cache_control_req && (dt_instruction[2-:3] == CACHE_DFLUSH)) && !addr_in_io_region;
	localparam [2:0] CACHE_IINVALIDATE = 3'b011;
	assign iinvalidate_req = (cache_control_req && (dt_instruction[2-:3] == CACHE_IINVALIDATE)) && !addr_in_io_region;
	localparam [2:0] CACHE_DINVALIDATE = 3'b001;
	assign dinvalidate_req = (cache_control_req && (dt_instruction[2-:3] == CACHE_DINVALIDATE)) && !addr_in_io_region;
	localparam [2:0] CACHE_MEMBAR = 3'b100;
	assign membar_req = cache_control_req && (dt_instruction[2-:3] == CACHE_MEMBAR);
	localparam [2:0] CACHE_DTLB_INSERT = 3'b000;
	localparam [2:0] CACHE_ITLB_INSERT = 3'b111;
	localparam [2:0] CACHE_TLB_INVAL = 3'b101;
	localparam [2:0] CACHE_TLB_INVAL_ALL = 3'b110;
	assign tlb_update_req = cache_control_req && ((((dt_instruction[2-:3] == CACHE_DTLB_INSERT) || (dt_instruction[2-:3] == CACHE_ITLB_INSERT)) || (dt_instruction[2-:3] == CACHE_TLB_INVAL)) || (dt_instruction[2-:3] == CACHE_TLB_INVAL_ALL));
	assign creg_access_req = ((dt_instruction_valid && !squash_instruction) && dt_instruction[19]) && (dt_instruction[18-:4] == MEM_CONTROL_REG);
	always @(*) begin
		tlb_read = 0;
		if (dt_instruction_valid && !squash_instruction)
			if (dt_instruction[19])
				tlb_read = (dt_instruction[18-:4] != MEM_CONTROL_REG) && lane_enabled;
			else if (dt_instruction[3])
				tlb_read = (dt_instruction[2-:3] == CACHE_DFLUSH) || (dt_instruction[2-:3] == CACHE_DINVALIDATE);
	end
	assign tlb_miss = tlb_read && !dt_tlb_hit;
	localparam [3:0] MEM_BLOCK = 4'b0111;
	localparam [3:0] MEM_BLOCK_M = 4'b1000;
	localparam [3:0] MEM_L = 4'b0100;
	localparam [3:0] MEM_S = 4'b0010;
	localparam [3:0] MEM_SCGATH = 4'b1101;
	localparam [3:0] MEM_SX = 4'b0011;
	always @(*)
		case (dt_instruction[18-:4])
			MEM_S, MEM_SX: unaligned_address = dt_request_paddr[0];
			MEM_L, MEM_SYNC, MEM_SCGATH, MEM_SCGATH_M: unaligned_address = |dt_request_paddr[1:0];
			MEM_BLOCK, MEM_BLOCK_M: unaligned_address = dt_request_paddr[4-:5] != 0;
			default: unaligned_address = 0;
		endcase
	assign alignment_fault = (cached_access_req || io_access_req) && unaligned_address;
	assign privileged_op_fault = ((creg_access_req || tlb_update_req) || dinvalidate_req) && !cr_supervisor_en[dt_thread_idx];
	assign page_fault = (memory_access_req && dt_tlb_hit) && !dt_tlb_present;
	assign supervisor_fault = (((memory_access_req && dt_tlb_hit) && dt_tlb_present) && dt_tlb_supervisor) && !cr_supervisor_en[dt_thread_idx];
	assign write_fault = ((((cached_store_req || (io_access_req && !dt_instruction[14])) && dt_tlb_hit) && dt_tlb_present) && !supervisor_fault) && !dt_tlb_writable;
	assign any_fault = (((alignment_fault || privileged_op_fault) || page_fault) || supervisor_fault) || write_fault;
	assign dd_store_en = (cached_store_req && !tlb_miss) && !any_fault;
	assign dcache_request_addr = {dt_request_paddr[31:CACHE_LINE_OFFSET_WIDTH], {CACHE_LINE_OFFSET_WIDTH {1'b0}}};
	assign cache_lane_idx = dt_request_paddr[4:2];
	assign dd_store_bypass_addr = dt_request_paddr[30:CACHE_LINE_OFFSET_WIDTH];
	assign dd_store_bypass_thread_idx = dt_thread_idx;
	assign dd_store_addr = dt_request_paddr[30:CACHE_LINE_OFFSET_WIDTH];
	assign dd_store_sync = sync_access_req;
	assign dd_store_thread_idx = dt_thread_idx;
	assign dd_io_write_en = ((io_access_req && !dt_instruction[14]) && !tlb_miss) && !any_fault;
	assign dd_io_read_en = ((io_access_req && dt_instruction[14]) && !tlb_miss) && !any_fault;
	assign dd_io_write_value = dt_store_value[0+:32];
	assign dd_io_thread_idx = dt_thread_idx;
	assign dd_io_addr = {16'd0, dt_request_paddr[15:0]};
	assign dd_creg_write_en = (creg_access_req && !dt_instruction[14]) && !any_fault;
	assign dd_creg_read_en = (creg_access_req && dt_instruction[14]) && !any_fault;
	assign dd_creg_write_val = dt_store_value[0+:32];
	wire [4:0] dd_creg_index_w;
	assign dd_creg_index_w = dt_instruction[8-:5];
	assign dd_creg_index = dd_creg_index_w;
	assign dd_flush_en = (((flush_req && dt_tlb_hit) && dt_tlb_present) && !io_access_req) && !any_fault;
	assign dd_iinvalidate_en = (((iinvalidate_req && dt_tlb_hit) && dt_tlb_present) && !io_access_req) && !any_fault;
	assign dd_dinvalidate_en = (((dinvalidate_req && dt_tlb_hit) && dt_tlb_present) && !io_access_req) && !any_fault;
	assign dd_membar_en = membar_req && (dt_instruction[2-:3] == CACHE_MEMBAR);
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : hit_check_gen
			assign way_hit_oh[way_idx] = (dt_request_paddr[30-:22] == dt_tag[(3 - way_idx) * DCACHE_TAG_BITS+:DCACHE_TAG_BITS]) && dt_valid[way_idx];
		end
	endgenerate
	always @(*) begin
		way_multi_hit = 1'b0;
		begin : sv2v_autoblock_8
			reg signed [31:0] i;
			for (i = 0; i < 4; i = i + 1)
				begin : sv2v_autoblock_9
					reg signed [31:0] j;
					for (j = i + 1; j < 4; j = j + 1)
						way_multi_hit = way_multi_hit | (way_hit_oh[i] & way_hit_oh[j]);
				end
		end
	end
	assign cache_hit_raw = (|way_hit_oh && (!sync_access_req || dd_load_sync_pending[dt_thread_idx])) && dt_tlb_hit;
	assign protected_cache_anomaly = ((((mode_protected || mode_resilient) && cached_load_req) && !tlb_miss) && !any_fault) && way_multi_hit;
	idx_to_oh #(
		.NUM_SIGNALS(CACHE_LINE_WORDS),
		._sv2v_width_DIRECTION(32),
		.DIRECTION("LSB0")
	) idx_to_oh_cache_lane(
		.one_hot(cache_lane_mask),
		.index(cache_lane_idx)
	);
	always @(*) begin
		word_store_mask = 0;
		case (dt_instruction[18-:4])
			MEM_BLOCK, MEM_BLOCK_M: word_store_mask = dt_mask_value;
			MEM_SCGATH, MEM_SCGATH_M:
				if ((dt_mask_value & subcycle_mask) != 0)
					word_store_mask = cache_lane_mask;
				else
					word_store_mask = 0;
			default: word_store_mask = cache_lane_mask;
		endcase
	end
	wire [255:0] dt_store_value_flat = dt_store_value;
	genvar swap_word;
	generate
		for (swap_word = 0; swap_word < 8; swap_word = swap_word + 1) begin : swap_word_gen
			assign endian_twiddled_data[swap_word * 32+:8] = dt_store_value_flat[(swap_word * 32) + 24+:8];
			assign endian_twiddled_data[(swap_word * 32) + 8+:8] = dt_store_value_flat[(swap_word * 32) + 16+:8];
			assign endian_twiddled_data[(swap_word * 32) + 16+:8] = dt_store_value_flat[(swap_word * 32) + 8+:8];
			assign endian_twiddled_data[(swap_word * 32) + 24+:8] = dt_store_value_flat[swap_word * 32+:8];
		end
	endgenerate
	assign lane_store_value = dt_store_value[scgath_lane * 32+:32];
	localparam [3:0] MEM_B = 4'b0000;
	localparam [3:0] MEM_BX = 4'b0001;
	always @(*)
		case (dt_instruction[18-:4])
			MEM_B, MEM_BX: begin
				dd_store_data = {32 {dt_store_value[7-:8]}};
				case (dt_request_paddr[1:0])
					2'd0: byte_store_mask = 4'b1000;
					2'd1: byte_store_mask = 4'b0100;
					2'd2: byte_store_mask = 4'b0010;
					2'd3: byte_store_mask = 4'b0001;
					default: byte_store_mask = 4'b0000;
				endcase
			end
			MEM_S, MEM_SX: begin
				dd_store_data = {16 {dt_store_value[7-:8], dt_store_value[15-:8]}};
				if (dt_request_paddr[1] == 1'b0)
					byte_store_mask = 4'b1100;
				else
					byte_store_mask = 4'b0011;
			end
			MEM_L, MEM_SYNC: begin
				byte_store_mask = 4'b1111;
				dd_store_data = {CACHE_LINE_WORDS {dt_store_value[7-:8], dt_store_value[15-:8], dt_store_value[23-:8], dt_store_value[31-:8]}};
			end
			MEM_SCGATH, MEM_SCGATH_M: begin
				byte_store_mask = 4'b1111;
				dd_store_data = {CACHE_LINE_WORDS {lane_store_value[7:0], lane_store_value[15:8], lane_store_value[23:16], lane_store_value[31:24]}};
			end
			default: begin
				byte_store_mask = 4'b1111;
				dd_store_data = endian_twiddled_data;
			end
		endcase
	genvar mask_idx;
	generate
		for (mask_idx = 0; mask_idx < CACHE_LINE_BYTES; mask_idx = mask_idx + 1) begin : store_mask_gen
			assign dd_store_mask[mask_idx] = word_store_mask[((CACHE_LINE_BYTES - mask_idx) - 1) / 4] & byte_store_mask[mask_idx & 3];
		end
	endgenerate
	oh_to_idx #(.NUM_SIGNALS(4)) encode_hit_way(
		.one_hot(way_hit_oh),
		.index(way_hit_idx)
	);
	// FIX A2: scrub. When PROTECTED corrects a single-bit error, the corrected line is written back
	// into the L1D the next cycle (if the L2 response path is not using the write port), so the
	// upset does not stay in the array and keep counting errors. Without this, one upset kept the
	// controller in PROTECTED forever because every access to that line reported an error.
	reg scrub_pending;
	reg [5:0] scrub_addr;
	reg [255:0] scrub_line;
	wire scrub_write = scrub_pending && !l2i_ddata_update_en;
	wire l1d_write_en = l2i_ddata_update_en || scrub_write;
	wire [5:0] l1d_write_addr = (l2i_ddata_update_en ? {l2i_ddata_update_way, l2i_ddata_update_set} : scrub_addr);
	wire [255:0] l1d_write_data = (l2i_ddata_update_en ? l2i_ddata_update_data[255:0] : scrub_line);
	sram_1r1w #(
		.DATA_WIDTH(CACHE_LINE_BITS),
		.SIZE(64),
		._sv2v_width_READ_DURING_WRITE(64),
		.READ_DURING_WRITE("NEW_DATA")
	) l1d_data(
		.read_en(cache_hit_raw && cached_load_req),
		.read_addr({way_hit_idx, dt_request_paddr[8-:4]}),
		.read_data(raw_dd_load_data),
		.write_en(l1d_write_en),
		.write_addr(l1d_write_addr),
		.write_data(l1d_write_data),
		.clk(clk)
	);
	assign l2i_ddata_update_ecc = ecc_encode_cache_line(l1d_write_data);
	sram_1r1w #(
		.DATA_WIDTH(L1D_ECC_BITS),
		.SIZE(64),
		._sv2v_width_READ_DURING_WRITE(64),
		.READ_DURING_WRITE("NEW_DATA")
	) l1d_data_ecc(
		.read_en(cache_hit_raw && cached_load_req),
		.read_addr({way_hit_idx, dt_request_paddr[8-:4]}),
		.read_data(raw_dd_load_ecc),
		.write_en(l1d_write_en),
		.write_addr(l1d_write_addr),
		.write_data(l2i_ddata_update_ecc),
		.clk(clk)
	);
	function automatic [33:0] ecc_correct_word;
		input reg [31:0] data_word;
		input reg [6:0] stored_ecc;
		reg [5:0] syndrome;
		reg overall_mismatch;
		reg [6:0] computed_ecc;
		reg [31:0] corrected;
		reg corrected_flag;
		reg uncorrectable_flag;
		reg [5:0] flip_bit_idx;
		reg flip_valid;
		begin
			computed_ecc = ecc_encode_word(data_word);
			syndrome = stored_ecc[5:0] ^ computed_ecc[5:0];
			// FIX E2: the overall parity check must cover the bits as stored (data, stored check
			// bits and stored overall bit). Using the recomputed check bits made the result depend
			// on how many check bits cover the flipped data bit: single-bit errors in data bits
			// covered by 3 or 5 check bits were reported uncorrectable, and some double-bit errors
			// were reported correctable and miscorrected.
			overall_mismatch = stored_ecc[6] ^ (^data_word) ^ (^stored_ecc[5:0]);
			corrected = data_word;
			corrected_flag = 1'b0;
			uncorrectable_flag = 1'b0;
			flip_valid = 1'b0;
			flip_bit_idx = 6'd0;
			if (syndrome != 6'd0) begin
				if (overall_mismatch) begin
					if ((((((syndrome == 6'd1) || (syndrome == 6'd2)) || (syndrome == 6'd4)) || (syndrome == 6'd8)) || (syndrome == 6'd16)) || (syndrome == 6'd32))
						corrected_flag = 1'b1;
					else begin
						flip_valid = 1'b1;
						case (syndrome)
							6'd3: flip_bit_idx = 6'd0;
							6'd5: flip_bit_idx = 6'd1;
							6'd6: flip_bit_idx = 6'd2;
							6'd7: flip_bit_idx = 6'd3;
							6'd9: flip_bit_idx = 6'd4;
							6'd10: flip_bit_idx = 6'd5;
							6'd11: flip_bit_idx = 6'd6;
							6'd12: flip_bit_idx = 6'd7;
							6'd13: flip_bit_idx = 6'd8;
							6'd14: flip_bit_idx = 6'd9;
							6'd15: flip_bit_idx = 6'd10;
							6'd17: flip_bit_idx = 6'd11;
							6'd18: flip_bit_idx = 6'd12;
							6'd19: flip_bit_idx = 6'd13;
							6'd20: flip_bit_idx = 6'd14;
							6'd21: flip_bit_idx = 6'd15;
							6'd22: flip_bit_idx = 6'd16;
							6'd23: flip_bit_idx = 6'd17;
							6'd24: flip_bit_idx = 6'd18;
							6'd25: flip_bit_idx = 6'd19;
							6'd26: flip_bit_idx = 6'd20;
							6'd27: flip_bit_idx = 6'd21;
							6'd28: flip_bit_idx = 6'd22;
							6'd29: flip_bit_idx = 6'd23;
							6'd30: flip_bit_idx = 6'd24;
							6'd31: flip_bit_idx = 6'd25;
							6'd33: flip_bit_idx = 6'd26;
							6'd34: flip_bit_idx = 6'd27;
							6'd35: flip_bit_idx = 6'd28;
							6'd36: flip_bit_idx = 6'd29;
							6'd37: flip_bit_idx = 6'd30;
							6'd38: flip_bit_idx = 6'd31;
							default: begin
								flip_valid = 1'b0;
								uncorrectable_flag = 1'b1;
							end
						endcase
						if (flip_valid) begin
							corrected[0] = data_word[0] ^ (flip_bit_idx == 6'd0);
							corrected[1] = data_word[1] ^ (flip_bit_idx == 6'd1);
							corrected[2] = data_word[2] ^ (flip_bit_idx == 6'd2);
							corrected[3] = data_word[3] ^ (flip_bit_idx == 6'd3);
							corrected[4] = data_word[4] ^ (flip_bit_idx == 6'd4);
							corrected[5] = data_word[5] ^ (flip_bit_idx == 6'd5);
							corrected[6] = data_word[6] ^ (flip_bit_idx == 6'd6);
							corrected[7] = data_word[7] ^ (flip_bit_idx == 6'd7);
							corrected[8] = data_word[8] ^ (flip_bit_idx == 6'd8);
							corrected[9] = data_word[9] ^ (flip_bit_idx == 6'd9);
							corrected[10] = data_word[10] ^ (flip_bit_idx == 6'd10);
							corrected[11] = data_word[11] ^ (flip_bit_idx == 6'd11);
							corrected[12] = data_word[12] ^ (flip_bit_idx == 6'd12);
							corrected[13] = data_word[13] ^ (flip_bit_idx == 6'd13);
							corrected[14] = data_word[14] ^ (flip_bit_idx == 6'd14);
							corrected[15] = data_word[15] ^ (flip_bit_idx == 6'd15);
							corrected[16] = data_word[16] ^ (flip_bit_idx == 6'd16);
							corrected[17] = data_word[17] ^ (flip_bit_idx == 6'd17);
							corrected[18] = data_word[18] ^ (flip_bit_idx == 6'd18);
							corrected[19] = data_word[19] ^ (flip_bit_idx == 6'd19);
							corrected[20] = data_word[20] ^ (flip_bit_idx == 6'd20);
							corrected[21] = data_word[21] ^ (flip_bit_idx == 6'd21);
							corrected[22] = data_word[22] ^ (flip_bit_idx == 6'd22);
							corrected[23] = data_word[23] ^ (flip_bit_idx == 6'd23);
							corrected[24] = data_word[24] ^ (flip_bit_idx == 6'd24);
							corrected[25] = data_word[25] ^ (flip_bit_idx == 6'd25);
							corrected[26] = data_word[26] ^ (flip_bit_idx == 6'd26);
							corrected[27] = data_word[27] ^ (flip_bit_idx == 6'd27);
							corrected[28] = data_word[28] ^ (flip_bit_idx == 6'd28);
							corrected[29] = data_word[29] ^ (flip_bit_idx == 6'd29);
							corrected[30] = data_word[30] ^ (flip_bit_idx == 6'd30);
							corrected[31] = data_word[31] ^ (flip_bit_idx == 6'd31);
							corrected_flag = 1'b1;
						end
					end
				end
				else
					uncorrectable_flag = 1'b1;
			end
			else if (overall_mismatch)
				corrected_flag = 1'b1;
			ecc_correct_word = {uncorrectable_flag, corrected_flag, corrected};
		end
	endfunction
	// ECC fix: wire assigns prevent Yosys proc hang (16x ecc_correct_word in always = OOM)
	wire [33:0] ecc_w0  = ecc_correct_word(raw_dd_load_data[0*32+:32],  raw_dd_load_ecc[0*7+:7]);
	wire [33:0] ecc_w1  = ecc_correct_word(raw_dd_load_data[1*32+:32],  raw_dd_load_ecc[1*7+:7]);
	wire [33:0] ecc_w2  = ecc_correct_word(raw_dd_load_data[2*32+:32],  raw_dd_load_ecc[2*7+:7]);
	wire [33:0] ecc_w3  = ecc_correct_word(raw_dd_load_data[3*32+:32],  raw_dd_load_ecc[3*7+:7]);
	wire [33:0] ecc_w4  = ecc_correct_word(raw_dd_load_data[4*32+:32],  raw_dd_load_ecc[4*7+:7]);
	wire [33:0] ecc_w5  = ecc_correct_word(raw_dd_load_data[5*32+:32],  raw_dd_load_ecc[5*7+:7]);
	wire [33:0] ecc_w6  = ecc_correct_word(raw_dd_load_data[6*32+:32],  raw_dd_load_ecc[6*7+:7]);
	wire [33:0] ecc_w7  = ecc_correct_word(raw_dd_load_data[7*32+:32],  raw_dd_load_ecc[7*7+:7]);
	// FIX E3 (with K1): the L1D data and ECC arrays are registered SRAMs read in this (dd) cycle,
	// so their output is valid one cycle later, when the load is in the writeback stage. The
	// taped-out logic evaluated SECDED in the dd cycle, on the previous read's data, and gated
	// correction with this cycle's request. The check now runs in the cycle the data is valid,
	// using a flag registered with the load:
	//  - detection in every mode (K1: it was PROTECTED-only),
	//  - correction in PROTECTED and RESILIENT,
	//  - uncorrectable in PROTECTED/RESILIENT: roll the load back and invalidate the line, so the
	//    replay misses and refills a good copy from L2 (the L1D is write-through),
	//  - corrected: write the corrected line back (scrub, FIX A2).
	reg ecc_check_wb;
	reg [5:0] ecc_addr_wb;
	reg [3:0] ecc_way_oh_wb;
	reg anomaly_wb;
	always @(posedge clk or posedge reset)
		if (reset) begin
			ecc_check_wb <= 1'b0;
			anomaly_wb <= 1'b0;
		end else begin
			ecc_check_wb <= cached_load_req && cache_hit && !tlb_miss && !any_fault;
			anomaly_wb <= protected_cache_anomaly;
		end
	always @(posedge clk) begin
		ecc_addr_wb <= {way_hit_idx, dt_request_paddr[8-:4]};
		ecc_way_oh_wb <= way_hit_oh;
	end
	wire ecc_protect_mode = mode_protected || mode_resilient;
	wire ecc_any_corrected = ecc_check_wb && (ecc_w0[32]|ecc_w1[32]|ecc_w2[32]|ecc_w3[32]|ecc_w4[32]|ecc_w5[32]|ecc_w6[32]|ecc_w7[32]);
	wire ecc_any_uncorrectable = ecc_check_wb && (ecc_w0[33]|ecc_w1[33]|ecc_w2[33]|ecc_w3[33]|ecc_w4[33]|ecc_w5[33]|ecc_w6[33]|ecc_w7[33]);
	wire ecc_rollback = ecc_protect_mode && ecc_any_uncorrectable;
	always @(*) begin
		protected_ecc_corrected     = ecc_protect_mode && ecc_any_corrected;
		protected_ecc_uncorrectable = ecc_rollback;
		if (ecc_protect_mode && ecc_check_wb) begin
			corrected_dd_load_data[0*32+:32]  = ecc_w0[31:0];  corrected_dd_load_data[1*32+:32]  = ecc_w1[31:0];
			corrected_dd_load_data[2*32+:32]  = ecc_w2[31:0];  corrected_dd_load_data[3*32+:32]  = ecc_w3[31:0];
			corrected_dd_load_data[4*32+:32]  = ecc_w4[31:0];  corrected_dd_load_data[5*32+:32]  = ecc_w5[31:0];
			corrected_dd_load_data[6*32+:32]  = ecc_w6[31:0];  corrected_dd_load_data[7*32+:32]  = ecc_w7[31:0];
		end else
			corrected_dd_load_data      = raw_dd_load_data;
	end
	assign dd_rollback_en = dd_rollback_en_r || ecc_rollback;
	// Invalidate the line with an uncorrectable error, or every way that hit at once (multi-hit
	// anomaly in PROTECTED/RESILIENT), so the refill leaves a single good copy.
	assign dd_inval_en = ecc_rollback || anomaly_wb;
	assign dd_inval_way_oh = anomaly_wb ? ecc_way_oh_wb : (4'b0001 << ecc_addr_wb[5:4]);
	assign dd_inval_set = ecc_addr_wb[3:0];
	assign dd_perf_dcache_corr_error = ecc_any_corrected;
	assign dd_perf_dcache_uncorr_error = ecc_any_uncorrectable || anomaly_wb;
	always @(posedge clk or posedge reset)
		if (reset)
			scrub_pending <= 1'b0;
		else
			scrub_pending <= protected_ecc_corrected && !ecc_any_uncorrectable;
	always @(posedge clk) begin
		scrub_addr <= ecc_addr_wb;
		scrub_line <= corrected_dd_load_data;
	end
	// FIX R2: RESILIENT used to force every cached load to miss while also blocking L1D refills,
	// so a load could never hit and the thread replayed it forever (livelock until the probe
	// windows dropped the mode). Now each load is forced to miss once: the refill brings a fresh
	// copy of the line from L2 into the L1D, and the replayed load hits that fresh copy. A per-thread
	// flag tracks "this thread's load has already refetched".
	reg [7:0] resilient_refetched;
	wire resilient_force = mode_resilient && cached_load_req && !resilient_refetched[dt_thread_idx];
	always @(posedge clk or posedge reset)
		if (reset)
			resilient_refetched <= 8'd0;
		else if (!mode_resilient)
			resilient_refetched <= 8'd0;
		else if (cached_load_req && dt_tlb_hit && !any_fault) begin
			if (resilient_force)
				resilient_refetched[dt_thread_idx] <= 1'b1;
			else if (cache_hit)
				resilient_refetched[dt_thread_idx] <= 1'b0;
		end
	// PROTECTED: check, then use. NORMAL hands raw cache data straight to the register file and
	// only counts ECC errors, so the SECDED corrector is off its load path. In PROTECTED a load's
	// first read is a check pass: SECDED runs on the line, a 1-bit error is scrubbed (A2) and a
	// 2-bit error invalidates the line (E3). The load is then rolled back and replayed, and the
	// replay reads the checked line. The data is never used until it has been checked. The price is
	// one replay per load, which is the speed difference between NORMAL and PROTECTED.
	reg [7:0] protected_verified;
	wire protected_check_pass = mode_protected && cached_load_req && !sync_access_req && dt_tlb_hit && !any_fault
		&& cache_hit_raw && !protected_cache_anomaly && !protected_verified[dt_thread_idx];
	always @(posedge clk or posedge reset)
		if (reset)
			protected_verified <= 8'd0;
		else if (!mode_protected)
			protected_verified <= 8'd0;
		else if (cached_load_req && !sync_access_req && dt_tlb_hit && !any_fault) begin
			if (protected_check_pass)
				protected_verified[dt_thread_idx] <= 1'b1;
			else if (cache_hit)
				protected_verified[dt_thread_idx] <= 1'b0;
		end
	assign cache_force_miss = resilient_force;
	assign cache_hit = (cache_hit_raw && !cache_force_miss) && !protected_cache_anomaly;
	assign cache_near_miss = ((((((!cache_hit_raw && dt_tlb_hit) && cached_load_req) && |l2i_dtag_update_en_oh) && (l2i_dtag_update_set == dt_request_paddr[8-:4])) && (l2i_dtag_update_tag == dt_request_paddr[30-:22])) && !sync_access_req) && !any_fault;
	assign dd_cache_miss = (((cached_load_req && !cache_hit) && dt_tlb_hit) && !cache_near_miss) && !any_fault;
	assign dd_cache_miss_addr = dcache_request_addr[30:CACHE_LINE_OFFSET_WIDTH];
	assign dd_cache_miss_thread_idx = dt_thread_idx;
	assign dd_cache_miss_sync = sync_access_req;
	assign dd_update_lru_en = (cache_hit && cached_access_req) && !any_fault;
	assign dd_update_lru_way = way_hit_idx;
	genvar thread_idx;
	generate
		for (thread_idx = 0; thread_idx < 8; thread_idx = thread_idx + 1) begin : sync_pending_gen
			function automatic [2:0] sv2v_cast_3;
				input reg [2:0] inp;
				sv2v_cast_3 = inp;
			endfunction
			always @(posedge clk or posedge reset)
				if (reset)
					dd_load_sync_pending[thread_idx] <= 0;
				else if ((cached_load_req && sync_access_req) && (dt_thread_idx == sv2v_cast_3(thread_idx)))
					dd_load_sync_pending[thread_idx] <= !dd_load_sync_pending[thread_idx];
		end
	endgenerate
	assign fault_store_flag = dt_instruction[19] && !dt_instruction[14];
	localparam [3:0] TT_ILLEGAL_STORE = 4'd8;
	localparam [3:0] TT_PAGE_FAULT = 4'd6;
	localparam [3:0] TT_PRIVILEGED_OP = 4'd2;
	localparam [3:0] TT_SUPERVISOR_ACCESS = 4'd9;
	localparam [3:0] TT_TLB_MISS = 4'd7;
	localparam [3:0] TT_UNALIGNED_ACCESS = 4'd5;
	always @(posedge clk) begin
		dd_instruction <= dt_instruction;
		dd_lane_mask <= dt_mask_value;
		dd_thread_idx <= dt_thread_idx;
		dd_request_vaddr <= dt_request_vaddr;
		dd_subcycle <= dt_subcycle;
		dd_rollback_pc <= dt_instruction[141-:32];
		dd_io_access <= io_access_req;
		if (tlb_miss)
			dd_trap_cause <= {1'b1, fault_store_flag, TT_TLB_MISS};
		else if (page_fault)
			dd_trap_cause <= {1'b1, fault_store_flag, TT_PAGE_FAULT};
		else if (supervisor_fault)
			dd_trap_cause <= {1'b1, fault_store_flag, TT_SUPERVISOR_ACCESS};
		else if (alignment_fault)
			dd_trap_cause <= {1'b1, fault_store_flag, TT_UNALIGNED_ACCESS};
		else if (privileged_op_fault)
			dd_trap_cause <= {2'b00, TT_PRIVILEGED_OP};
		else
			dd_trap_cause <= {2'b11, TT_ILLEGAL_STORE};
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			dd_instruction_valid <= 1'b0;
			dd_perf_dcache_hit <= 1'b0;
			dd_perf_dcache_miss <= 1'b0;
			dd_perf_dtlb_miss <= 1'b0;
			dd_rollback_en_r <= 1'b0;
			dd_suspend_thread <= 1'b0;
			dd_trap <= 1'b0;
		end
		else begin
			dd_instruction_valid <= dt_instruction_valid && !squash_instruction;
			dd_rollback_en_r <= ((((cached_load_req && !cache_hit) && dt_tlb_hit) && !any_fault) || protected_check_pass);
			dd_suspend_thread <= (((cached_load_req && dt_tlb_hit) && !cache_hit) && !cache_near_miss) && !any_fault;
			dd_trap <= any_fault || tlb_miss;
			dd_perf_dcache_hit <= ((cached_load_req && !any_fault) && !tlb_miss) && cache_hit;
			dd_perf_dcache_miss <= (((cached_load_req && !any_fault) && !tlb_miss) && !cache_hit) && !cache_near_miss;
			dd_perf_dtlb_miss <= tlb_miss;
		end
endmodule
