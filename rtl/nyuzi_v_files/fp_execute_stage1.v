/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module fp_execute_stage1 (
	clk,
	reset,
	wb_rollback_en,
	wb_rollback_thread_idx,
	of_operand1,
	of_operand2,
	of_mask_value,
	of_instruction_valid,
	of_instruction,
	of_thread_idx,
	of_subcycle,
	fx1_instruction_valid,
	fx1_instruction,
	fx1_mask_value,
	fx1_thread_idx,
	fx1_subcycle,
	fx1_result_inf,
	fx1_result_nan,
	fx1_equal,
	fx1_ftoi_lshift,
	fx1_significand_le,
	fx1_significand_se,
	fx1_se_align_shift,
	fx1_add_exponent,
	fx1_logical_subtract,
	fx1_add_result_sign,
	fx1_multiplicand,
	fx1_multiplier,
	fx1_mul_exponent,
	fx1_mul_underflow,
	fx1_mul_sign
);
	input clk;
	input reset;
	input wire wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	localparam NUM_VECTOR_LANES = 8;
	localparam PHYS_FP_LANES = 4;  // physical; arch=8 folded over 2 subcycles
	input wire [255:0] of_operand1;
	input wire [255:0] of_operand2;
	input wire [7:0] of_mask_value;
	input of_instruction_valid;
	input wire [141:0] of_instruction;
	input wire [2:0] of_thread_idx;
	input wire [2:0] of_subcycle;
	output reg fx1_instruction_valid;
	output reg [141:0] fx1_instruction;
	output reg [3:0] fx1_mask_value;
	output reg [2:0] fx1_thread_idx;
	output reg [2:0] fx1_subcycle;
	output reg [3:0] fx1_result_inf;
	output reg [3:0] fx1_result_nan;
	output reg [3:0] fx1_equal;
	output reg [23:0] fx1_ftoi_lshift;
	output reg [127:0] fx1_significand_le;
	output reg [127:0] fx1_significand_se;
	output reg [23:0] fx1_se_align_shift;
	output reg [31:0] fx1_add_exponent;
	output reg [3:0] fx1_logical_subtract;
	output reg [3:0] fx1_add_result_sign;
	output reg [127:0] fx1_multiplicand;
	output reg [127:0] fx1_multiplier;
	output reg [31:0] fx1_mul_exponent;
	output reg [3:0] fx1_mul_underflow;
	output reg [3:0] fx1_mul_sign;
	wire fmul;
	wire imul;
	wire ftoi;
	wire itof;
	wire compare;
	localparam [5:0] OP_MUL_F = 6'b100010;
	assign fmul = of_instruction[70-:6] == OP_MUL_F;
	localparam [5:0] OP_MULH_I = 6'b011111;
	localparam [5:0] OP_MULH_U = 6'b001000;
	localparam [5:0] OP_MULL_I = 6'b000111;
	assign imul = ((of_instruction[70-:6] == OP_MULL_I) || (of_instruction[70-:6] == OP_MULH_U)) || (of_instruction[70-:6] == OP_MULH_I);
	localparam [5:0] OP_FTOI = 6'b011011;
	assign ftoi = of_instruction[70-:6] == OP_FTOI;
	localparam [5:0] OP_ITOF = 6'b101010;
	assign itof = of_instruction[70-:6] == OP_ITOF;
	localparam [5:0] OP_CMPEQ_F = 6'b110000;
	localparam [5:0] OP_CMPGE_F = 6'b101101;
	localparam [5:0] OP_CMPGT_F = 6'b101100;
	localparam [5:0] OP_CMPLE_F = 6'b101111;
	localparam [5:0] OP_CMPLT_F = 6'b101110;
	localparam [5:0] OP_CMPNE_F = 6'b110001;
	assign compare = (((((of_instruction[70-:6] == OP_CMPGT_F) || (of_instruction[70-:6] == OP_CMPLT_F)) || (of_instruction[70-:6] == OP_CMPGE_F)) || (of_instruction[70-:6] == OP_CMPLE_F)) || (of_instruction[70-:6] == OP_CMPEQ_F)) || (of_instruction[70-:6] == OP_CMPNE_F);
	genvar lane_idx;
	localparam FLOAT32_EXP_WIDTH = 8;
	localparam FLOAT32_SIG_WIDTH = 23;
	localparam [5:0] OP_ADD_F = 6'b100000;
	generate
		for (lane_idx = 0; lane_idx < PHYS_FP_LANES; lane_idx = lane_idx + 1) begin : lane_logic_gen
			wire [31:0] fop1;
			wire [31:0] fop2;
			wire [FLOAT32_SIG_WIDTH:0] full_significand1;
			wire [FLOAT32_SIG_WIDTH:0] full_significand2;
			wire op1_hidden_bit;
			wire op2_hidden_bit;
			wire op1_larger;
			wire [7:0] exp_difference;
			wire subtract;
			wire [7:0] mul_exponent;
			wire fop1_inf;
			wire fop1_nan;
			wire fop2_inf;
			wire fop2_nan;
			reg logical_subtract;
			reg result_nan;
			wire equal;
			wire mul_exponent_underflow;
			wire mul_exponent_carry;
			reg [5:0] ftoi_rshift;
			reg [5:0] ftoi_lshift_nxt;
			// Phase 0 = arch lanes 0-3, phase 1 = arch lanes 4-7
			assign fop1 = of_subcycle[0] ? of_operand1[(4 + lane_idx) * 32 +: 32] : of_operand1[lane_idx * 32 +: 32];
			assign fop2 = of_subcycle[0] ? of_operand2[(4 + lane_idx) * 32 +: 32] : of_operand2[lane_idx * 32 +: 32];
			assign op1_hidden_bit = fop1[30:23] != 0;
			assign op2_hidden_bit = fop2[30:23] != 0;
			assign full_significand1 = {op1_hidden_bit, fop1[22:0]};
			assign full_significand2 = {op2_hidden_bit, fop2[22:0]};
			assign subtract = of_instruction[70-:6] != OP_ADD_F;
			assign fop1_inf = (fop1[30:23] == 8'hff) && (fop1[22:0] == 0);
			assign fop1_nan = (fop1[30:23] == 8'hff) && (fop1[22:0] != 0);
			assign fop2_inf = (fop2[30:23] == 8'hff) && (fop2[22:0] == 0);
			assign fop2_nan = (fop2[30:23] == 8'hff) && (fop2[22:0] != 0);
			function automatic [5:0] sv2v_cast_6;
				input reg [5:0] inp;
				sv2v_cast_6 = inp;
			endfunction
			always @(*)
				if (fop2[30:23] < 8'd118) begin
					ftoi_rshift = 6'd32;
					ftoi_lshift_nxt = 0;
				end
				else if (fop2[30:23] < 8'd150) begin
					ftoi_rshift = sv2v_cast_6(8'd150 - fop2[30:23]);
					ftoi_lshift_nxt = 0;
				end
				else begin
					ftoi_rshift = 6'd0;
					ftoi_lshift_nxt = sv2v_cast_6(fop2[30:23] - 8'd150);
				end
			always @(*)
				if (itof)
					logical_subtract = fop2[31];
				else if (ftoi)
					logical_subtract = fop2[31];
				else
					logical_subtract = (fop1[31] ^ fop2[31]) ^ subtract;
			always @(*)
				if (itof)
					result_nan = 0;
				else if (fmul)
					result_nan = ((fop1_nan || fop2_nan) || (fop1_inf && (fop2 == 0))) || (fop2_inf && (fop1 == 0));
				else if (ftoi)
					result_nan = (fop2_nan || fop2_inf) || (fop2[30:23] >= 8'd159);
				else if (compare)
					result_nan = fop1_nan || fop2_nan;
				else
					result_nan = (fop1_nan || fop2_nan) || ((fop1_inf && fop2_inf) && logical_subtract);
			assign equal = ((fop1_inf && fop2_inf) && (fop1[31] == fop2[31])) || ((!fop1_inf && !fop2_inf) && (fop1 == fop2));
			assign {mul_exponent_underflow, mul_exponent_carry, mul_exponent} = ({2'd0, fop1[30:23]} + {2'd0, fop2[30:23]}) - 10'd127;
			assign op1_larger = (fop1[30:23] > fop2[30:23]) || ((fop1[30:23] == fop2[30:23]) && (full_significand1 >= full_significand2));
			assign exp_difference = (op1_larger ? fop1[30:23] - fop2[30:23] : fop2[30:23] - fop1[30:23]);
			function automatic [31:0] sv2v_cast_32;
				input reg [31:0] inp;
				sv2v_cast_32 = inp;
			endfunction
			always @(posedge clk) begin
				fx1_result_nan[lane_idx] <= result_nan;
				fx1_result_inf[lane_idx] <= (!itof && !result_nan) && ((fop1_inf || fop2_inf) || ((fmul && mul_exponent_carry) && !mul_exponent_underflow));
				fx1_equal[lane_idx] <= equal;
				fx1_mul_underflow[lane_idx] <= mul_exponent_underflow;
				if ((op1_larger || ftoi) || itof) begin
					if (ftoi || itof)
						fx1_significand_le[lane_idx * 32+:32] <= 0;
					else
						fx1_significand_le[lane_idx * 32+:32] <= sv2v_cast_32(full_significand1);
					if (itof) begin
						fx1_significand_se[lane_idx * 32+:32] <= fop2;
						fx1_add_exponent[lane_idx * 8+:8] <= 8'd127 + 8'd23;
						fx1_add_result_sign[lane_idx] <= fop2[31];
					end
					else begin
						fx1_significand_se[lane_idx * 32+:32] <= sv2v_cast_32(full_significand2);
						fx1_add_exponent[lane_idx * 8+:8] <= fop1[30:23];
						fx1_add_result_sign[lane_idx] <= fop1[31];
					end
				end
				else begin
					fx1_significand_le[lane_idx * 32+:32] <= sv2v_cast_32(full_significand2);
					fx1_significand_se[lane_idx * 32+:32] <= sv2v_cast_32(full_significand1);
					fx1_add_exponent[lane_idx * 8+:8] <= fop2[30:23];
					fx1_add_result_sign[lane_idx] <= fop2[31] ^ subtract;
				end
				fx1_logical_subtract[lane_idx] <= logical_subtract;
				if (itof)
					fx1_se_align_shift[lane_idx * 6+:6] <= 0;
				else if (ftoi)
					fx1_se_align_shift[lane_idx * 6+:6] <= ftoi_rshift[5:0];
				else
					fx1_se_align_shift[lane_idx * 6+:6] <= (exp_difference < 8'd27 ? sv2v_cast_6(exp_difference) : 6'd27);
				fx1_ftoi_lshift[lane_idx * 6+:6] <= ftoi_lshift_nxt;
				if (imul) begin
					// FIX F1: integer multiply ignored the subcycle and always took lanes 0-3,
					// so lanes 4-7 of a vector mull/mulh got lanes 0-3's products. Use the folded
					// operands (fop1/fop2), as the float paths do.
					fx1_multiplicand[lane_idx * 32+:32] <= fop1;
					fx1_multiplier[lane_idx * 32+:32] <= fop2;
				end
				else begin
					fx1_multiplicand[lane_idx * 32+:32] <= sv2v_cast_32(full_significand1);
					fx1_multiplier[lane_idx * 32+:32] <= sv2v_cast_32(full_significand2);
				end
				fx1_mul_exponent[lane_idx * 8+:8] <= mul_exponent;
				fx1_mul_sign[lane_idx] <= fop1[31] ^ fop2[31];
			end
		end
	endgenerate
	always @(posedge clk) begin
		fx1_instruction <= of_instruction;
		fx1_mask_value <= of_subcycle[0] ? of_mask_value[7:4] : of_mask_value[3:0];
		fx1_thread_idx <= of_thread_idx;
		fx1_subcycle <= of_subcycle;
	end
	localparam [1:0] PIPE_FLOAT_ARITH = 2;
	always @(posedge clk or posedge reset)
		if (reset)
			fx1_instruction_valid <= 1'b0;
		else
			fx1_instruction_valid <= (of_instruction_valid && (!wb_rollback_en || (wb_rollback_thread_idx != of_thread_idx))) && (of_instruction[21-:2] == PIPE_FLOAT_ARITH);
endmodule
