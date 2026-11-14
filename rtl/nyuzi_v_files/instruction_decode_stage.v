/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module instruction_decode_stage (
	clk,
	reset,
	ifd_instruction_valid,
	ifd_instruction,
	ifd_inst_injected,
	ifd_pc,
	ifd_thread_idx,
	ifd_alignment_fault,
	ifd_supervisor_fault,
	ifd_page_fault,
	ifd_executable_fault,
	ifd_tlb_miss,
	dd_load_sync_pending,
	sq_store_sync_pending,
	id_instruction,
	id_instruction_valid,
	id_thread_idx,
	ior_pending,
	cr_interrupt_en,
	cr_interrupt_pending,
	ocd_halt,
	wb_rollback_en,
	wb_rollback_thread_idx
);
	input clk;
	input reset;
	input ifd_instruction_valid;
	input wire [31:0] ifd_instruction;
	input ifd_inst_injected;
	input wire [31:0] ifd_pc;
	input wire [2:0] ifd_thread_idx;
	input ifd_alignment_fault;
	input ifd_supervisor_fault;
	input ifd_page_fault;
	input ifd_executable_fault;
	input ifd_tlb_miss;
	input wire [7:0] dd_load_sync_pending;
	input wire [7:0] sq_store_sync_pending;
	localparam NUM_VECTOR_LANES = 8;
	output reg [141:0] id_instruction;
	output reg id_instruction_valid;
	output reg [2:0] id_thread_idx;
	input wire [7:0] ior_pending;
	input wire [7:0] cr_interrupt_en;
	input wire [7:0] cr_interrupt_pending;
	input ocd_halt;
	input wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	localparam T = 1'b1;
	localparam F = 1'b0;
	reg [20:0] dlut_out;
	reg [141:0] decoded_instr_nxt;
	wire nop;
	wire fmt_r;
	wire fmt_i;
	wire fmt_m;
	wire getlane;
	wire compare;
	reg [5:0] alu_op;
	wire [3:0] memory_access_type;
	reg [4:0] scalar_sel2;
	wire has_trap;
	wire syscall;
	wire breakpoint;
	wire raise_interrupt;
	wire [7:0] masked_interrupt_flags;
	wire unary_arith;
	localparam [2:0] IMM_23_10 = 2;
	localparam [2:0] IMM_23_15 = 1;
	localparam [2:0] IMM_24_0 = 6;
	localparam [2:0] IMM_24_10 = 4;
	localparam [2:0] IMM_24_15 = 3;
	localparam [2:0] IMM_24_5 = 5;
	localparam [2:0] IMM_EXT_19 = 7;
	localparam [2:0] IMM_ZERO = 0;
	localparam [1:0] MASK_SRC_ALL_ONES = 2;
	localparam [1:0] MASK_SRC_SCALAR1 = 0;
	localparam [1:0] MASK_SRC_SCALAR2 = 1;
	localparam [1:0] OP2_SRC_IMMEDIATE = 2;
	localparam [1:0] OP2_SRC_SCALAR2 = 0;
	localparam [1:0] OP2_SRC_VECTOR2 = 1;
	localparam [1:0] SCLR1_14_10 = 1;
	localparam [1:0] SCLR1_4_0 = 2;
	localparam [1:0] SCLR1_NONE = 0;
	localparam [2:0] SCLR2_14_10 = 2;
	localparam [2:0] SCLR2_19_15 = 1;
	localparam [2:0] SCLR2_9_5 = 3;
	localparam [2:0] SCLR2_NONE = 0;
	always @(*)
		casez (ifd_instruction[31:25])
			7'b110000z: dlut_out = {F, F, T, IMM_ZERO, SCLR1_4_0, SCLR2_19_15, F, F, F, F, OP2_SRC_SCALAR2, MASK_SRC_ALL_ONES, F, F};
			7'b110001z: dlut_out = {F, T, T, IMM_ZERO, SCLR1_4_0, SCLR2_19_15, T, F, F, T, OP2_SRC_SCALAR2, MASK_SRC_ALL_ONES, F, F};
			7'b110010z: dlut_out = {F, T, T, IMM_ZERO, SCLR1_14_10, SCLR2_19_15, T, F, F, T, OP2_SRC_SCALAR2, MASK_SRC_SCALAR1, F, F};
			7'b110100z: dlut_out = {F, T, T, IMM_ZERO, SCLR1_14_10, SCLR2_NONE, T, T, F, T, OP2_SRC_VECTOR2, MASK_SRC_ALL_ONES, F, F};
			7'b110101z: dlut_out = {F, T, T, IMM_ZERO, SCLR1_4_0, SCLR2_14_10, T, T, F, T, OP2_SRC_VECTOR2, MASK_SRC_SCALAR2, F, F};
			7'b000zzzz: dlut_out = {F, F, T, IMM_23_10, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b001zzzz: dlut_out = {F, T, T, IMM_23_10, SCLR1_4_0, SCLR2_NONE, T, F, F, T, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b010zzzz: dlut_out = {F, F, T, IMM_EXT_19, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b011zzzz: dlut_out = {F, T, T, IMM_23_15, SCLR1_4_0, SCLR2_14_10, T, F, F, T, OP2_SRC_IMMEDIATE, MASK_SRC_SCALAR2, F, F};
			7'b1000000: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000001: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000010: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, T, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000011: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000100: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000101: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000110: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_9_5, F, F, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1000111: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_NONE, F, T, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, T, F};
			7'b1001000: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_14_10, F, T, T, F, OP2_SRC_IMMEDIATE, MASK_SRC_SCALAR2, T, F};
			7'b1001101: dlut_out = {F, F, F, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, T, T, T, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, T, F};
			7'b1001110: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_14_10, T, T, T, T, OP2_SRC_IMMEDIATE, MASK_SRC_SCALAR2, T, F};
			7'b1010000: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010001: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010010: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010011: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010100: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010101: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010110: dlut_out = {F, F, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1010111: dlut_out = {F, T, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1011000: dlut_out = {F, T, T, IMM_24_15, SCLR1_4_0, SCLR2_14_10, T, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_SCALAR2, F, F};
			7'b1011101: dlut_out = {F, T, T, IMM_24_10, SCLR1_4_0, SCLR2_NONE, T, T, F, T, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1011110: dlut_out = {F, T, T, IMM_24_15, SCLR1_4_0, SCLR2_14_10, T, T, F, T, OP2_SRC_IMMEDIATE, MASK_SRC_SCALAR2, F, F};
			7'b1110000: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_9_5, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110001: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110010: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110011: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110100: dlut_out = {F, F, F, IMM_24_15, SCLR1_NONE, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110101: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110110: dlut_out = {F, F, F, IMM_24_15, SCLR1_NONE, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1110111: dlut_out = {F, F, F, IMM_24_15, SCLR1_4_0, SCLR2_9_5, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1111000: dlut_out = {F, F, F, IMM_24_5, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1111001: dlut_out = {F, F, F, IMM_24_5, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1111010: dlut_out = {F, F, F, IMM_24_5, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1111011: dlut_out = {F, F, F, IMM_24_0, SCLR1_NONE, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
			7'b1111100: dlut_out = {F, F, T, IMM_24_0, SCLR1_NONE, SCLR2_NONE, F, F, F, F, OP2_SRC_SCALAR2, MASK_SRC_ALL_ONES, F, T};
			7'b1111110: dlut_out = {F, F, T, IMM_24_5, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_SCALAR2, MASK_SRC_ALL_ONES, F, T};
			7'b1111111: dlut_out = {F, F, T, IMM_24_5, SCLR1_4_0, SCLR2_NONE, F, F, F, F, OP2_SRC_SCALAR2, MASK_SRC_ALL_ONES, F, F};
			default: dlut_out = {T, F, F, IMM_ZERO, SCLR1_NONE, SCLR2_NONE, F, F, F, F, OP2_SRC_IMMEDIATE, MASK_SRC_ALL_ONES, F, F};
		endcase
	assign fmt_r = ifd_instruction[31:29] == 3'b110;
	assign fmt_i = ifd_instruction[31] == 1'b0;
	assign fmt_m = ifd_instruction[31:30] == 2'b10;
	localparam [5:0] OP_GETLANE = 6'b011010;
	assign getlane = (fmt_r || fmt_i) && (alu_op == OP_GETLANE);
	localparam [5:0] OP_SYSCALL = 6'b000010;
	function automatic [5:0] sv2v_cast_6;
		input reg [5:0] inp;
		sv2v_cast_6 = inp;
	endfunction
	assign syscall = fmt_i && (sv2v_cast_6(ifd_instruction[28:24]) == OP_SYSCALL);
	localparam [5:0] OP_BREAKPOINT = 6'b111110;
	assign breakpoint = fmt_r && (ifd_instruction[25:20] == OP_BREAKPOINT);
	localparam INSTRUCTION_NOP = 32'd0;
	assign nop = ifd_instruction == INSTRUCTION_NOP;
	assign has_trap = (((((ifd_instruction_valid && (((dlut_out[20] || syscall) || breakpoint) || raise_interrupt)) || ifd_alignment_fault) || ifd_tlb_miss) || ifd_supervisor_fault) || ifd_page_fault) || ifd_executable_fault;
	localparam [3:0] TT_BREAKPOINT = 4'd11;
	localparam [3:0] TT_ILLEGAL_INSTRUCTION = 4'd1;
	localparam [3:0] TT_INTERRUPT = 4'd3;
	localparam [3:0] TT_NOT_EXECUTABLE = 4'd10;
	localparam [3:0] TT_PAGE_FAULT = 4'd6;
	localparam [3:0] TT_RESET = 4'd0;
	localparam [3:0] TT_SUPERVISOR_ACCESS = 4'd9;
	localparam [3:0] TT_SYSCALL = 4'd4;
	localparam [3:0] TT_TLB_MISS = 4'd7;
	localparam [3:0] TT_UNALIGNED_ACCESS = 4'd5;
	always @(*)
		if (raise_interrupt)
			decoded_instr_nxt[107-:6] = {2'b00, TT_INTERRUPT};
		else if (ifd_tlb_miss)
			decoded_instr_nxt[107-:6] = {2'b00, TT_TLB_MISS};
		else if (ifd_page_fault)
			decoded_instr_nxt[107-:6] = {2'b00, TT_PAGE_FAULT};
		else if (ifd_supervisor_fault)
			decoded_instr_nxt[107-:6] = {2'b00, TT_SUPERVISOR_ACCESS};
		else if (ifd_alignment_fault)
			decoded_instr_nxt[107-:6] = {2'b00, TT_UNALIGNED_ACCESS};
		else if (ifd_executable_fault)
			decoded_instr_nxt[107-:6] = {2'b00, TT_NOT_EXECUTABLE};
		else if (dlut_out[20])
			decoded_instr_nxt[107-:6] = {2'b00, TT_ILLEGAL_INSTRUCTION};
		else if (syscall)
			decoded_instr_nxt[107-:6] = {2'b00, TT_SYSCALL};
		else if (breakpoint)
			decoded_instr_nxt[107-:6] = {2'b00, TT_BREAKPOINT};
		else
			decoded_instr_nxt[107-:6] = {2'b00, TT_RESET};
	wire [1:1] sv2v_tmp_290E7;
	assign sv2v_tmp_290E7 = ifd_inst_injected;
	always @(*) decoded_instr_nxt[109] = sv2v_tmp_290E7;
	assign masked_interrupt_flags = (((cr_interrupt_pending & cr_interrupt_en) & ~ior_pending) & ~dd_load_sync_pending) & ~sq_store_sync_pending;
	assign raise_interrupt = masked_interrupt_flags[ifd_thread_idx] && !ocd_halt;
	wire [1:1] sv2v_tmp_C3C17;
	assign sv2v_tmp_C3C17 = has_trap;
	always @(*) decoded_instr_nxt[108] = sv2v_tmp_C3C17;
	localparam [5:0] OP_CLZ = 6'b001100;
	localparam [5:0] OP_CTZ = 6'b001110;
	localparam [5:0] OP_FTOI = 6'b011011;
	localparam [5:0] OP_ITOF = 6'b101010;
	localparam [5:0] OP_MOVE = 6'b001111;
	localparam [5:0] OP_RECIPROCAL = 6'b011100;
	localparam [5:0] OP_SEXT16 = 6'b011110;
	localparam [5:0] OP_SEXT8 = 6'b011101;
	assign unary_arith = (fmt_r && ((((((((alu_op == OP_CLZ) || (alu_op == OP_CTZ)) || (alu_op == OP_MOVE)) || (alu_op == OP_FTOI)) || (alu_op == OP_RECIPROCAL)) || (alu_op == OP_SEXT8)) || (alu_op == OP_SEXT16)) || (alu_op == OP_ITOF))) && (dlut_out[3-:2] != MASK_SRC_SCALAR1);
	wire [1:1] sv2v_tmp_510AB;
	assign sv2v_tmp_510AB = (((dlut_out[14-:2] != SCLR1_NONE) && !nop) && !has_trap) && !unary_arith;
	always @(*) decoded_instr_nxt[101] = sv2v_tmp_510AB;
	always @(*)
		case (dlut_out[14-:2])
			SCLR1_14_10: decoded_instr_nxt[100-:5] = ifd_instruction[14:10];
			default: decoded_instr_nxt[100-:5] = ifd_instruction[4:0];
		endcase
	wire [1:1] sv2v_tmp_B748D;
	assign sv2v_tmp_B748D = ((dlut_out[12-:3] != SCLR2_NONE) && !nop) && !has_trap;
	always @(*) decoded_instr_nxt[95] = sv2v_tmp_B748D;
	always @(*)
		case (dlut_out[12-:3])
			SCLR2_14_10: scalar_sel2 = ifd_instruction[14:10];
			SCLR2_19_15: scalar_sel2 = ifd_instruction[19:15];
			SCLR2_9_5: scalar_sel2 = ifd_instruction[9:5];
			default: scalar_sel2 = 0;
		endcase
	wire [5:1] sv2v_tmp_5A4BA;
	assign sv2v_tmp_5A4BA = scalar_sel2;
	always @(*) decoded_instr_nxt[94-:5] = sv2v_tmp_5A4BA;
	wire [1:1] sv2v_tmp_82DBB;
	assign sv2v_tmp_82DBB = (dlut_out[9] && !nop) && !has_trap;
	always @(*) decoded_instr_nxt[89] = sv2v_tmp_82DBB;
	wire [5:1] sv2v_tmp_A27F6;
	assign sv2v_tmp_A27F6 = ifd_instruction[4:0];
	always @(*) decoded_instr_nxt[88-:5] = sv2v_tmp_A27F6;
	wire [1:1] sv2v_tmp_E965E;
	assign sv2v_tmp_E965E = (dlut_out[8] && !nop) && !has_trap;
	always @(*) decoded_instr_nxt[83] = sv2v_tmp_E965E;
	always @(*)
		if (dlut_out[7])
			decoded_instr_nxt[82-:5] = ifd_instruction[9:5];
		else
			decoded_instr_nxt[82-:5] = ifd_instruction[19:15];
	wire [1:1] sv2v_tmp_B06D2;
	assign sv2v_tmp_B06D2 = (dlut_out[18] && !nop) && !has_trap;
	always @(*) decoded_instr_nxt[77] = sv2v_tmp_B06D2;
	wire [1:1] sv2v_tmp_C3703;
	assign sv2v_tmp_C3703 = (dlut_out[19] && !compare) && !getlane;
	always @(*) decoded_instr_nxt[76] = sv2v_tmp_C3703;
	localparam [4:0] REG_RA = 5'd31;
	wire [5:1] sv2v_tmp_5A27E;
	assign sv2v_tmp_5A27E = (dlut_out[0] ? REG_RA : ifd_instruction[9:5]);
	always @(*) decoded_instr_nxt[75-:5] = sv2v_tmp_5A27E;
	wire [1:1] sv2v_tmp_1845A;
	assign sv2v_tmp_1845A = dlut_out[0];
	always @(*) decoded_instr_nxt[22] = sv2v_tmp_1845A;
	always @(*)
		if (fmt_i)
			alu_op = sv2v_cast_6({1'b0, ifd_instruction[28:24]});
		else if (dlut_out[0])
			alu_op = OP_MOVE;
		else
			alu_op = ifd_instruction[25:20];
	wire [6:1] sv2v_tmp_58D1E;
	assign sv2v_tmp_58D1E = alu_op;
	always @(*) decoded_instr_nxt[70-:6] = sv2v_tmp_58D1E;
	wire [2:1] sv2v_tmp_F3E45;
	assign sv2v_tmp_F3E45 = dlut_out[3-:2];
	always @(*) decoded_instr_nxt[64-:2] = sv2v_tmp_F3E45;
	wire [1:1] sv2v_tmp_9C502;
	assign sv2v_tmp_9C502 = dlut_out[1];
	always @(*) decoded_instr_nxt[59] = sv2v_tmp_9C502;
	localparam [0:0] OP1_SRC_SCALAR1 = 1;
	localparam [0:0] OP1_SRC_VECTOR1 = 0;
	always @(*)
		if (dlut_out[6])
			decoded_instr_nxt[62] = OP1_SRC_VECTOR1;
		else
			decoded_instr_nxt[62] = OP1_SRC_SCALAR1;
	wire [2:1] sv2v_tmp_BE58B;
	assign sv2v_tmp_BE58B = dlut_out[5-:2];
	always @(*) decoded_instr_nxt[61-:2] = sv2v_tmp_BE58B;
	function automatic [31:0] sv2v_cast_32;
		input reg [31:0] inp;
		sv2v_cast_32 = inp;
	endfunction
	always @(*)
		case (dlut_out[17-:3])
			IMM_EXT_19: decoded_instr_nxt[58-:32] = {ifd_instruction[23:10], ifd_instruction[4:0], 13'd0};
			IMM_23_15: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed(ifd_instruction[23:15]));
			IMM_23_10: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed(ifd_instruction[23:10]));
			IMM_24_15: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed(ifd_instruction[24:15]));
			IMM_24_10: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed(ifd_instruction[24:10]));
			IMM_24_5: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed({ifd_instruction[24:5], 2'b00}));
			IMM_24_0: decoded_instr_nxt[58-:32] = sv2v_cast_32($signed({ifd_instruction[24:0], 2'b00}));
			default: decoded_instr_nxt[58-:32] = 0;
		endcase
	wire [3:1] sv2v_tmp_BCF02;
	assign sv2v_tmp_BCF02 = ifd_instruction[27:25];
	always @(*) decoded_instr_nxt[25-:3] = sv2v_tmp_BCF02;
	wire [1:1] sv2v_tmp_A1975;
	assign sv2v_tmp_A1975 = (ifd_instruction[31:28] == 4'b1111) && !has_trap;
	always @(*) decoded_instr_nxt[26] = sv2v_tmp_A1975;
	wire [32:1] sv2v_tmp_AB104;
	assign sv2v_tmp_AB104 = ifd_pc;
	always @(*) decoded_instr_nxt[141-:32] = sv2v_tmp_AB104;
	localparam [5:0] OP_MULH_I = 6'b011111;
	localparam [5:0] OP_MULH_U = 6'b001000;
	localparam [5:0] OP_MULL_I = 6'b000111;
	localparam [1:0] PIPE_FLOAT_ARITH = 2;
	localparam [1:0] PIPE_INT_ARITH = 1;
	localparam [1:0] PIPE_MEM = 0;
	always @(*)
		if (has_trap)
			decoded_instr_nxt[21-:2] = PIPE_INT_ARITH;
		else if (fmt_r || fmt_i) begin
			if ((((alu_op[5] || (alu_op == OP_MULL_I)) || (alu_op == OP_MULH_U)) || (alu_op == OP_MULH_I)) || (alu_op == OP_FTOI))
				decoded_instr_nxt[21-:2] = PIPE_FLOAT_ARITH;
			else
				decoded_instr_nxt[21-:2] = PIPE_INT_ARITH;
		end
		else if (ifd_instruction[31:28] == 4'b1111)
			decoded_instr_nxt[21-:2] = PIPE_INT_ARITH;
		else
			decoded_instr_nxt[21-:2] = PIPE_MEM;
	assign memory_access_type = ifd_instruction[28:25];
	wire [4:1] sv2v_tmp_9BC25;
	assign sv2v_tmp_9BC25 = memory_access_type;
	always @(*) decoded_instr_nxt[18-:4] = sv2v_tmp_9BC25;
	wire [1:1] sv2v_tmp_D7E56;
	assign sv2v_tmp_D7E56 = (ifd_instruction[31:30] == 2'b10) && !has_trap;
	always @(*) decoded_instr_nxt[19] = sv2v_tmp_D7E56;
	wire [1:1] sv2v_tmp_30D38;
	assign sv2v_tmp_30D38 = ifd_instruction[29] && fmt_m;
	always @(*) decoded_instr_nxt[14] = sv2v_tmp_30D38;
	wire [1:1] sv2v_tmp_D7621;
	assign sv2v_tmp_D7621 = (ifd_instruction[31:28] == 4'b1110) && !has_trap;
	always @(*) decoded_instr_nxt[3] = sv2v_tmp_D7621;
	wire [3:1] sv2v_tmp_87BB8;
	assign sv2v_tmp_87BB8 = ifd_instruction[27:25];
	always @(*) decoded_instr_nxt[2-:3] = sv2v_tmp_87BB8;
	localparam [3:0] MEM_SCGATH = 4'b1101;
	localparam [3:0] MEM_SCGATH_M = 4'b1110;
	function automatic [3:0] sv2v_cast_C9B12;
		input reg [3:0] inp;
		sv2v_cast_C9B12 = inp;
	endfunction
	// FP-only lane folding: PHYS_FP_LANES=4 => vector FP takes 2 subcycles
	wire is_fp_arith;
	assign is_fp_arith = (!has_trap && (fmt_r || fmt_i)) &&
	    ((((alu_op[5] || (alu_op == OP_MULL_I)) || (alu_op == OP_MULH_U)) ||
	      (alu_op == OP_MULH_I)) || (alu_op == OP_FTOI));
	always @(*)
		if ((ifd_instruction[31:30] == 2'b10) && ((memory_access_type == MEM_SCGATH) || (memory_access_type == MEM_SCGATH_M)))
			decoded_instr_nxt[12-:4] = sv2v_cast_C9B12(15);
		else if (is_fp_arith)
			decoded_instr_nxt[12-:4] = 4'd1;
		else
			decoded_instr_nxt[12-:4] = 0;
	wire [5:1] sv2v_tmp_A3353;
	assign sv2v_tmp_A3353 = ifd_instruction[4:0];
	always @(*) decoded_instr_nxt[8-:5] = sv2v_tmp_A3353;
	localparam [5:0] OP_CMPEQ_F = 6'b110000;
	localparam [5:0] OP_CMPEQ_I = 6'b010000;
	localparam [5:0] OP_CMPGE_F = 6'b101101;
	localparam [5:0] OP_CMPGE_I = 6'b010011;
	localparam [5:0] OP_CMPGE_U = 6'b010111;
	localparam [5:0] OP_CMPGT_F = 6'b101100;
	localparam [5:0] OP_CMPGT_I = 6'b010010;
	localparam [5:0] OP_CMPGT_U = 6'b010110;
	localparam [5:0] OP_CMPLE_F = 6'b101111;
	localparam [5:0] OP_CMPLE_I = 6'b010101;
	localparam [5:0] OP_CMPLE_U = 6'b011001;
	localparam [5:0] OP_CMPLT_F = 6'b101110;
	localparam [5:0] OP_CMPLT_I = 6'b010100;
	localparam [5:0] OP_CMPLT_U = 6'b011000;
	localparam [5:0] OP_CMPNE_F = 6'b110001;
	localparam [5:0] OP_CMPNE_I = 6'b010001;
	assign compare = (fmt_r || fmt_i) && ((((((((((((((((alu_op == OP_CMPEQ_I) || (alu_op == OP_CMPNE_I)) || (alu_op == OP_CMPGT_I)) || (alu_op == OP_CMPGE_I)) || (alu_op == OP_CMPLT_I)) || (alu_op == OP_CMPLE_I)) || (alu_op == OP_CMPGT_U)) || (alu_op == OP_CMPGE_U)) || (alu_op == OP_CMPLT_U)) || (alu_op == OP_CMPLE_U)) || (alu_op == OP_CMPGT_F)) || (alu_op == OP_CMPLT_F)) || (alu_op == OP_CMPGE_F)) || (alu_op == OP_CMPLE_F)) || (alu_op == OP_CMPEQ_F)) || (alu_op == OP_CMPNE_F));
	wire [1:1] sv2v_tmp_4B744;
	assign sv2v_tmp_4B744 = compare;
	always @(*) decoded_instr_nxt[13] = sv2v_tmp_4B744;
	always @(posedge clk) begin
		id_instruction <= decoded_instr_nxt;
		id_thread_idx <= ifd_thread_idx;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			id_instruction_valid <= 1'b0;
		else
			id_instruction_valid <= (ifd_instruction_valid || has_trap) && (!wb_rollback_en || (wb_rollback_thread_idx != ifd_thread_idx));
endmodule
