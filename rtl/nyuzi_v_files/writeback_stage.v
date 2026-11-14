/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module writeback_stage (
	clk,
	reset,
	fx5_instruction_valid,
	fx5_instruction,
	fx5_result,
	fx5_mask_value,
	fx5_thread_idx,
	fx5_subcycle,
	ix_instruction_valid,
	ix_instruction,
	ix_result,
	ix_thread_idx,
	ix_mask_value,
	ix_rollback_en,
	ix_rollback_pc,
	ix_subcycle,
	ix_privileged_op_fault,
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
	sq_store_bypass_mask,
	sq_store_bypass_data,
	sq_store_sync_success,
	sq_rollback_en,
	ior_read_value,
	ior_rollback_en,
	cr_creg_read_val,
	cr_trap_handler,
	cr_tlb_miss_handler,
	cr_eret_subcycle,
	wb_trap,
	wb_trap_cause,
	wb_trap_pc,
	wb_trap_access_vaddr,
	wb_trap_subcycle,
	wb_syscall_index,
	wb_eret,
	wb_rollback_en,
	wb_rollback_thread_idx,
	wb_rollback_pc,
	wb_rollback_pipeline,
	wb_rollback_subcycle,
	wb_writeback_en,
	wb_writeback_thread_idx,
	wb_writeback_vector,
	wb_writeback_value,
	wb_writeback_mask,
	wb_writeback_reg,
	wb_writeback_last_subcycle,
	wb_suspend_thread_oh,
	wb_inst_injected,
	wb_perf_instruction_retire,
	wb_perf_store_rollback,
	wb_perf_interrupt
);
	input clk;
	input reset;
	input fx5_instruction_valid;
	localparam NUM_VECTOR_LANES = 8;
	input wire [141:0] fx5_instruction;
	input wire [127:0] fx5_result;
	input wire [3:0] fx5_mask_value;
	input wire [2:0] fx5_thread_idx;
	input wire [2:0] fx5_subcycle;
	input ix_instruction_valid;
	input wire [141:0] ix_instruction;
	input wire [255:0] ix_result;
	input wire [2:0] ix_thread_idx;
	input wire [7:0] ix_mask_value;
	input wire ix_rollback_en;
	input wire [31:0] ix_rollback_pc;
	input wire [2:0] ix_subcycle;
	input ix_privileged_op_fault;
	input dd_instruction_valid;
	input wire [141:0] dd_instruction;
	input wire [7:0] dd_lane_mask;
	input wire [2:0] dd_thread_idx;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_OFFSET_WIDTH = 6;
	localparam DCACHE_TAG_BITS = 22;
	input wire [31:0] dd_request_vaddr;
	input wire [2:0] dd_subcycle;
	input dd_rollback_en;
	input wire [31:0] dd_rollback_pc;
	localparam CACHE_LINE_BITS = 256;
	input wire [255:0] dd_load_data;
	input dd_suspend_thread;
	input dd_io_access;
	input wire dd_trap;
	input wire [5:0] dd_trap_cause;
	input [31:0] sq_store_bypass_mask;
	input wire [255:0] sq_store_bypass_data;
	input sq_store_sync_success;
	input sq_rollback_en;
	input wire [31:0] ior_read_value;
	input wire ior_rollback_en;
	input wire [31:0] cr_creg_read_val;
	input wire [31:0] cr_trap_handler;
	input wire [31:0] cr_tlb_miss_handler;
	input wire [31:0] cr_eret_subcycle;
	output reg wb_trap;
	output reg [5:0] wb_trap_cause;
	output reg [31:0] wb_trap_pc;
	output reg [31:0] wb_trap_access_vaddr;
	output reg [3:0] wb_trap_subcycle;
	output wire [14:0] wb_syscall_index;
	output reg wb_eret;
	output reg wb_rollback_en;
	output reg [2:0] wb_rollback_thread_idx;
	output reg [31:0] wb_rollback_pc;
	output reg [1:0] wb_rollback_pipeline;
	output reg [3:0] wb_rollback_subcycle;
	output reg wb_writeback_en;
	output reg [2:0] wb_writeback_thread_idx;
	output reg wb_writeback_vector;
	output reg [255:0] wb_writeback_value;
	output reg [7:0] wb_writeback_mask;
	output reg [4:0] wb_writeback_reg;
	output reg wb_writeback_last_subcycle;
	output wire [7:0] wb_suspend_thread_oh;
	output reg wb_inst_injected;
	output reg wb_perf_instruction_retire;
	output reg wb_perf_store_rollback;
	output reg wb_perf_interrupt;
	wire [31:0] mem_load_lane;
	localparam CACHE_LINE_WORDS = 8;
	wire [3:0] mem_load_lane_idx;
	reg [7:0] byte_aligned;
	reg [15:0] half_aligned;
	wire [31:0] swapped_word_value;
	wire [3:0] memory_op;
	wire [255:0] endian_twiddled_data;
	wire [7:0] scycle_vcompare_result;
	wire [7:0] mcycle_vcompare_result;
	wire [7:0] dd_vector_lane_oh;
	wire [255:0] bypassed_read_data;
	wire [7:0] thread_dd_oh;
	wire last_subcycle_dd;
	wire last_subcycle_ix;
	wire last_subcycle_fx;
	reg writeback_en_nxt;
	reg [2:0] writeback_thread_idx_nxt;
	reg writeback_vector_nxt;
	reg [255:0] writeback_value_nxt;
	reg [7:0] writeback_mask_nxt;
	reg [4:0] writeback_reg_nxt;
	reg writeback_last_subcycle_nxt;
	localparam [2:0] BRANCH_ERET = 3'b111;
	localparam [1:0] PIPE_INT_ARITH = 1;
	localparam [1:0] PIPE_MEM = 0;
	localparam [3:0] TT_PRIVILEGED_OP = 4'd2;
	localparam [3:0] TT_RESET = 4'd0;
	localparam [3:0] TT_TLB_MISS = 4'd7;
	always @(*) begin
		wb_rollback_en = 0;
		wb_rollback_pc = 0;
		wb_rollback_thread_idx = 0;
		wb_rollback_pipeline = PIPE_INT_ARITH;
		wb_trap = 0;
		wb_trap_cause = {2'b00, TT_RESET};
		wb_rollback_subcycle = 0;
		wb_trap_pc = 0;
		wb_trap_access_vaddr = 0;
		wb_trap_subcycle = dd_subcycle;
		wb_eret = 0;
		if (ix_instruction_valid && (ix_instruction[108] || ix_privileged_op_fault)) begin
			wb_rollback_en = 1;
			if (ix_instruction[105-:4] == TT_TLB_MISS)
				wb_rollback_pc = cr_tlb_miss_handler;
			else
				wb_rollback_pc = cr_trap_handler;
			wb_rollback_thread_idx = ix_thread_idx;
			wb_rollback_pipeline = PIPE_INT_ARITH;
			wb_trap = 1;
			if (ix_privileged_op_fault)
				wb_trap_cause = {2'b00, TT_PRIVILEGED_OP};
			else
				wb_trap_cause = ix_instruction[107-:6];
			wb_trap_pc = ix_instruction[141-:32];
			wb_trap_access_vaddr = ix_instruction[141-:32];
			wb_trap_subcycle = ix_subcycle;
		end
		else if (dd_instruction_valid && dd_trap) begin
			wb_rollback_en = 1'b1;
			if (dd_trap_cause[3-:4] == TT_TLB_MISS)
				wb_rollback_pc = cr_tlb_miss_handler;
			else
				wb_rollback_pc = cr_trap_handler;
			wb_rollback_thread_idx = dd_thread_idx;
			wb_rollback_pipeline = PIPE_MEM;
			wb_trap = 1;
			wb_trap_cause = dd_trap_cause;
			wb_trap_pc = dd_instruction[141-:32];
			wb_trap_access_vaddr = dd_request_vaddr;
		end
		else if (ix_instruction_valid && ix_rollback_en) begin
			wb_rollback_en = 1;
			wb_rollback_pc = ix_rollback_pc;
			wb_rollback_thread_idx = ix_thread_idx;
			wb_rollback_pipeline = PIPE_INT_ARITH;
			if (ix_instruction[25-:3] == BRANCH_ERET) begin
				wb_eret = 1;
				wb_rollback_subcycle = cr_eret_subcycle[(7 - ix_thread_idx) * 4+:4];
			end
			else
				wb_rollback_subcycle = ix_subcycle;
		end
		else if (dd_instruction_valid && ((dd_rollback_en || sq_rollback_en) || ior_rollback_en)) begin
			wb_rollback_en = 1;
			wb_rollback_pc = dd_rollback_pc;
			wb_rollback_thread_idx = dd_thread_idx;
			wb_rollback_pipeline = PIPE_MEM;
			wb_rollback_subcycle = dd_subcycle;
		end
	end
	function automatic [14:0] sv2v_cast_15;
		input reg [14:0] inp;
		sv2v_cast_15 = inp;
	endfunction
	assign wb_syscall_index = sv2v_cast_15(ix_instruction[58-:32]);
	always @(*)
		if (ix_instruction_valid)
			wb_inst_injected = ix_instruction[109];
		else if (dd_instruction_valid)
			wb_inst_injected = dd_instruction[109];
		else if (fx5_instruction_valid)
			wb_inst_injected = fx5_instruction[109];
		else
			wb_inst_injected = 0;
	idx_to_oh #(
		.NUM_SIGNALS(8),
		._sv2v_width_DIRECTION(32),
		.DIRECTION("LSB0")
	) idx_to_oh_thread(
		.one_hot(thread_dd_oh),
		.index(dd_thread_idx)
	);
	assign wb_suspend_thread_oh = ((dd_suspend_thread || sq_rollback_en) || ior_rollback_en ? thread_dd_oh : 8'd0);
	genvar byte_lane;
	generate
		for (byte_lane = 0; byte_lane < CACHE_LINE_BYTES; byte_lane = byte_lane + 1) begin : lane_bypass_gen
			assign bypassed_read_data[byte_lane * 8+:8] = (sq_store_bypass_mask[byte_lane] ? sq_store_bypass_data[byte_lane * 8+:8] : dd_load_data[byte_lane * 8+:8]);
		end
	endgenerate
	assign memory_op = dd_instruction[18-:4];
	assign mem_load_lane_idx = ~dd_request_vaddr[2+:4];
	assign mem_load_lane = bypassed_read_data[mem_load_lane_idx * 32+:32];
	always @(*)
		case (dd_request_vaddr[1:0])
			2'd0: byte_aligned = mem_load_lane[31:24];
			2'd1: byte_aligned = mem_load_lane[23:16];
			2'd2: byte_aligned = mem_load_lane[15:8];
			2'd3: byte_aligned = mem_load_lane[7:0];
			default: byte_aligned = {8 {1'sb0}};
		endcase
	always @(*)
		case (dd_request_vaddr[1])
			1'd0: half_aligned = {mem_load_lane[23:16], mem_load_lane[31:24]};
			1'd1: half_aligned = {mem_load_lane[7:0], mem_load_lane[15:8]};
			default: half_aligned = {16 {1'sb0}};
		endcase
	assign swapped_word_value = {mem_load_lane[7:0], mem_load_lane[15:8], mem_load_lane[23:16], mem_load_lane[31:24]};
	genvar swap_word;
	generate
		for (swap_word = 0; swap_word < 8; swap_word = swap_word + 1) begin : swap_word_gen
			assign endian_twiddled_data[swap_word * 32+:8] = bypassed_read_data[(swap_word * 32) + 24+:8];
			assign endian_twiddled_data[(swap_word * 32) + 8+:8] = bypassed_read_data[(swap_word * 32) + 16+:8];
			assign endian_twiddled_data[(swap_word * 32) + 16+:8] = bypassed_read_data[(swap_word * 32) + 8+:8];
			assign endian_twiddled_data[(swap_word * 32) + 24+:8] = bypassed_read_data[swap_word * 32+:8];
		end
	endgenerate
	genvar mask_lane;
	generate
		for (mask_lane = 0; mask_lane < NUM_VECTOR_LANES; mask_lane = mask_lane + 1) begin : compare_result_gen
			assign scycle_vcompare_result[mask_lane] = ix_result[((NUM_VECTOR_LANES - mask_lane) - 1) * 32];
		end
	endgenerate

	// FP compare: 4 physical lanes per phase, accumulated over 2 subcycles.
	// Bit ordering: result[7]=arch_lane_0 ... result[0]=arch_lane_7 (matches original).
	wire [3:0] mcycle_vcompare_half;
	genvar fp_cmp_lane;
	generate
		for (fp_cmp_lane = 0; fp_cmp_lane < 4; fp_cmp_lane = fp_cmp_lane + 1) begin : fp_compare_result_gen
			assign mcycle_vcompare_half[fp_cmp_lane] = fx5_result[(3 - fp_cmp_lane) * 32];
		end
	endgenerate
	reg [3:0] fp_cmp_phase0 [0:7];
	integer   fp_cmp_i;
	always @(posedge clk or posedge reset) begin
		if (reset) begin
			for (fp_cmp_i = 0; fp_cmp_i < 8; fp_cmp_i = fp_cmp_i + 1)
				fp_cmp_phase0[fp_cmp_i] <= 4'b0;
		end else if (fx5_instruction_valid && fx5_instruction[13] && !fx5_subcycle[0]) begin
			fp_cmp_phase0[fx5_thread_idx] <= mcycle_vcompare_half;
		end
	end
	// phase0_half=[arch3..arch0], phase1_half=[arch7..arch4] => {phase0,phase1}=result[7..0] matches original
	assign mcycle_vcompare_result = {fp_cmp_phase0[fx5_thread_idx], mcycle_vcompare_half};
	idx_to_oh #(
		.NUM_SIGNALS(NUM_VECTOR_LANES),
		._sv2v_width_DIRECTION(32),
		.DIRECTION("LSB0")
	) convert_dd_lane(
		.one_hot(dd_vector_lane_oh),
		.index(dd_subcycle)
	);
	assign last_subcycle_dd = dd_subcycle == dd_instruction[12-:4];
	assign last_subcycle_ix = ix_subcycle == ix_instruction[12-:4];
	assign last_subcycle_fx = fx5_subcycle == fx5_instruction[12-:4];
	localparam [2:0] BRANCH_CALL_OFFSET = 3'b100;
	localparam [2:0] BRANCH_CALL_REGISTER = 3'b110;
	localparam [3:0] MEM_B = 4'b0000;
	localparam [3:0] MEM_BLOCK = 4'b0111;
	localparam [3:0] MEM_BLOCK_M = 4'b1000;
	localparam [3:0] MEM_BX = 4'b0001;
	localparam [3:0] MEM_CONTROL_REG = 4'b0110;
	localparam [3:0] MEM_L = 4'b0100;
	localparam [3:0] MEM_S = 4'b0010;
	localparam [3:0] MEM_SX = 4'b0011;
	localparam [3:0] MEM_SYNC = 4'b0101;
	function automatic [31:0] sv2v_cast_32;
		input reg [31:0] inp;
		sv2v_cast_32 = inp;
	endfunction
	always @(*) begin
		writeback_en_nxt = 0;
		writeback_thread_idx_nxt = 0;
		writeback_mask_nxt = 0;
		writeback_value_nxt = 0;
		writeback_vector_nxt = 0;
		writeback_reg_nxt = 0;
		writeback_last_subcycle_nxt = 0;
		if (fx5_instruction_valid) begin
			writeback_thread_idx_nxt    = fx5_thread_idx;
			writeback_vector_nxt        = fx5_instruction[76];
			writeback_reg_nxt           = fx5_instruction[75-:5];
			writeback_last_subcycle_nxt = last_subcycle_fx;
			if (fx5_instruction[13]) begin
				// FP compare: scalar write, full 8-bit result, only on last subcycle
				if (fx5_instruction[77] && !wb_rollback_en && last_subcycle_fx)
					writeback_en_nxt = 1;
				writeback_value_nxt[0+:32] = {16'd0, mcycle_vcompare_result};
				writeback_mask_nxt = 8'hff;
			end else if (fx5_subcycle[0]) begin
				// Phase 1: upper 4 arch lanes — vector ops only
				// Scalar ops must NOT write here: value[31:0] would be 0
				if (fx5_instruction[77] && !wb_rollback_en && fx5_instruction[76])
					writeback_en_nxt = 1;
				writeback_value_nxt[255:128] = fx5_result;
				writeback_mask_nxt = {fx5_mask_value, 4'b0};
			end else begin
				// Phase 0: lower 4 arch lanes, or scalar result in [31:0]
				if (fx5_instruction[77] && !wb_rollback_en)
					writeback_en_nxt = 1;
				writeback_value_nxt[127:0] = fx5_result;
				writeback_mask_nxt = {4'b0, fx5_mask_value};
			end
		end
		else if (ix_instruction_valid) begin
			if (ix_instruction[26] && ((ix_instruction[25-:3] == BRANCH_CALL_OFFSET) || (ix_instruction[25-:3] == BRANCH_CALL_REGISTER)))
				writeback_en_nxt = 1;
			else if (ix_instruction[77] && !wb_rollback_en)
				writeback_en_nxt = 1;
			writeback_thread_idx_nxt = ix_thread_idx;
			writeback_mask_nxt = ix_mask_value;
			if (ix_instruction[22])
				writeback_value_nxt[0+:32] = ix_instruction[141-:32] + 32'd4;
			else if (ix_instruction[13])
				writeback_value_nxt[0+:32] = {16'd0, scycle_vcompare_result};
			else
				writeback_value_nxt = ix_result;
			writeback_vector_nxt = ix_instruction[76];
			writeback_reg_nxt = ix_instruction[75-:5];
			writeback_last_subcycle_nxt = last_subcycle_ix;
		end
		else if (dd_instruction_valid) begin
			writeback_en_nxt = dd_instruction[77] && !wb_rollback_en;
			writeback_thread_idx_nxt = dd_thread_idx;
			if (!dd_instruction[3])
				if (dd_instruction[14])
					case (memory_op)
						MEM_B: writeback_value_nxt[0+:32] = sv2v_cast_32(byte_aligned);
						MEM_BX: writeback_value_nxt[0+:32] = sv2v_cast_32($signed(byte_aligned));
						MEM_S: writeback_value_nxt[0+:32] = sv2v_cast_32(half_aligned);
						MEM_SX: writeback_value_nxt[0+:32] = sv2v_cast_32($signed(half_aligned));
						MEM_SYNC: writeback_value_nxt[0+:32] = swapped_word_value;
						MEM_L:
							if (dd_io_access) begin
								writeback_mask_nxt = {NUM_VECTOR_LANES {1'b1}};
								writeback_value_nxt[0+:32] = ior_read_value;
							end
							else begin
								writeback_mask_nxt = {NUM_VECTOR_LANES {1'b1}};
								writeback_value_nxt[0+:32] = swapped_word_value;
							end
						MEM_CONTROL_REG: begin
							writeback_mask_nxt = {NUM_VECTOR_LANES {1'b1}};
							writeback_value_nxt[0+:32] = cr_creg_read_val;
						end
						MEM_BLOCK, MEM_BLOCK_M: begin
							writeback_mask_nxt = dd_lane_mask;
							writeback_value_nxt = endian_twiddled_data;
						end
						default: begin
							writeback_mask_nxt = dd_vector_lane_oh & dd_lane_mask;
							writeback_value_nxt = {NUM_VECTOR_LANES {swapped_word_value}};
						end
					endcase
				else if (memory_op == MEM_SYNC)
					writeback_value_nxt[0+:32] = sv2v_cast_32(sq_store_sync_success);
			writeback_vector_nxt = dd_instruction[76];
			writeback_reg_nxt = dd_instruction[75-:5];
			writeback_last_subcycle_nxt = last_subcycle_dd;
		end
	end
	always @(posedge clk) begin
		wb_writeback_thread_idx <= writeback_thread_idx_nxt;
		wb_writeback_mask <= writeback_mask_nxt;
		wb_writeback_value <= writeback_value_nxt;
		wb_writeback_vector <= writeback_vector_nxt;
		wb_writeback_reg <= writeback_reg_nxt;
		wb_writeback_last_subcycle <= writeback_last_subcycle_nxt;
	end
	localparam [3:0] TT_INTERRUPT = 4'd3;
	always @(posedge clk or posedge reset)
		if (reset)
			wb_writeback_en <= 0;
		else begin
			if (dd_instruction_valid && !dd_instruction[3])
				if (dd_instruction[14]) begin
					if (((((((memory_op == MEM_B) || (memory_op == MEM_BX)) || (memory_op == MEM_S)) || (memory_op == MEM_SX)) || (memory_op == MEM_SYNC)) || (memory_op == MEM_L)) || (memory_op == MEM_CONTROL_REG))
						;
				end
				else if (memory_op == MEM_SYNC)
					;
			wb_writeback_en <= writeback_en_nxt;
			wb_perf_instruction_retire <= ((fx5_instruction_valid || ix_instruction_valid) || dd_instruction_valid) && (!wb_rollback_en || ((ix_instruction_valid && ix_instruction[26]) && !ix_privileged_op_fault));
			wb_perf_store_rollback <= sq_rollback_en;
			wb_perf_interrupt <= (ix_instruction_valid && ix_instruction[108]) && (ix_instruction[105-:4] == TT_INTERRUPT);
		end
endmodule
