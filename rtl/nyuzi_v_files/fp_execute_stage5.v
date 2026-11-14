/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module fp_execute_stage5 (
	clk,
	reset,
	fx4_mask_value,
	fx4_instruction_valid,
	fx4_instruction,
	fx4_thread_idx,
	fx4_subcycle,
	fx4_result_inf,
	fx4_result_nan,
	fx4_equal,
	fx4_add_exponent,
	fx4_add_significand,
	fx4_add_result_sign,
	fx4_logical_subtract,
	fx4_norm_shift,
	fx4_significand_product,
	fx4_mul_exponent,
	fx4_mul_underflow,
	fx4_mul_sign,
	fx5_instruction_valid,
	fx5_instruction,
	fx5_mask_value,
	fx5_thread_idx,
	fx5_subcycle,
	fx5_result
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 4;  // PHYS_FP_LANES=4
	input wire [3:0] fx4_mask_value;
	input fx4_instruction_valid;
	input wire [141:0] fx4_instruction;
	input wire [2:0] fx4_thread_idx;
	input wire [2:0] fx4_subcycle;
	input [3:0] fx4_result_inf;
	input [3:0] fx4_result_nan;
	input [3:0] fx4_equal;
	input [31:0] fx4_add_exponent;
	input wire [127:0] fx4_add_significand;
	input [3:0] fx4_add_result_sign;
	input [3:0] fx4_logical_subtract;
	input [23:0] fx4_norm_shift;
	input [255:0] fx4_significand_product;
	input [31:0] fx4_mul_exponent;
	input [3:0] fx4_mul_underflow;
	input [3:0] fx4_mul_sign;
	output reg fx5_instruction_valid;
	output reg [141:0] fx5_instruction;
	output reg [3:0] fx5_mask_value;
	output reg [2:0] fx5_thread_idx;
	output reg [2:0] fx5_subcycle;
	output reg [127:0] fx5_result;
	wire fmul;
	wire imull;
	wire imulh;
	wire ftoi;
	localparam [5:0] OP_MUL_F = 6'b100010;
	assign fmul = fx4_instruction[70-:6] == OP_MUL_F;
	localparam [5:0] OP_MULL_I = 6'b000111;
	assign imull = fx4_instruction[70-:6] == OP_MULL_I;
	localparam [5:0] OP_MULH_I = 6'b011111;
	localparam [5:0] OP_MULH_U = 6'b001000;
	assign imulh = (fx4_instruction[70-:6] == OP_MULH_U) || (fx4_instruction[70-:6] == OP_MULH_I);
	localparam [5:0] OP_FTOI = 6'b011011;
	assign ftoi = fx4_instruction[70-:6] == OP_FTOI;
	genvar lane_idx;
	localparam FLOAT32_EXP_WIDTH = 8;
	localparam FLOAT32_SIG_WIDTH = 23;
	localparam [5:0] OP_CMPEQ_F = 6'b110000;
	localparam [5:0] OP_CMPGE_F = 6'b101101;
	localparam [5:0] OP_CMPGT_F = 6'b101100;
	localparam [5:0] OP_CMPLE_F = 6'b101111;
	localparam [5:0] OP_CMPLT_F = 6'b101110;
	localparam [5:0] OP_CMPNE_F = 6'b110001;
	generate
		for (lane_idx = 0; lane_idx < NUM_VECTOR_LANES; lane_idx = lane_idx + 1) begin : lane_logic_gen
			wire [22:0] add_result_significand;
			wire [7:0] add_result_exponent;
			wire [7:0] adjusted_add_exponent;
			wire [31:0] shifted_significand;
			wire add_subnormal;
			reg [31:0] add_result;
			wire add_round;
			wire add_overflow;
			wire mul_normalize_shift;
			wire [22:0] mul_normalized_significand;
			wire [22:0] mul_rounded_significand;
			reg [31:0] fmul_result;
			reg [7:0] mul_exponent;
			wire mul_guard;
			wire mul_round;
			wire [21:0] mul_sticky_bits;
			wire mul_sticky;
			wire mul_round_tie;
			wire mul_round_up;
			wire mul_do_round;
			reg compare_result;
			wire sum_zero;
			wire mul_hidden_bit;
			wire mul_round_overflow;
			function automatic [7:0] sv2v_cast_8;
				input reg [7:0] inp;
				sv2v_cast_8 = inp;
			endfunction
			assign adjusted_add_exponent = (fx4_add_exponent[lane_idx * 8+:8] - sv2v_cast_8(fx4_norm_shift[lane_idx * 6+:6])) + 8'sd8;
			assign add_subnormal = (fx4_add_exponent[lane_idx * 8+:8] == 0) || (fx4_add_significand[lane_idx * 32+:32] == 0);
			assign shifted_significand = fx4_add_significand[lane_idx * 32+:32] << fx4_norm_shift[lane_idx * 6+:6];
			assign add_round = (shifted_significand[7] && shifted_significand[8]) && !fx4_logical_subtract[lane_idx];
			function automatic [22:0] sv2v_cast_23;
				input reg [22:0] inp;
				sv2v_cast_23 = inp;
			endfunction
			assign add_result_significand = (add_subnormal ? fx4_add_significand[(lane_idx * 32) + 22-:23] : shifted_significand[30:8] + sv2v_cast_23(add_round));
			assign add_result_exponent = (add_subnormal ? {8 {1'sb0}} : adjusted_add_exponent);
			assign add_overflow = (add_result_exponent == 8'hff) && !fx4_result_nan[lane_idx];
			always @(*)
				if (fx4_result_inf[lane_idx] || add_overflow)
					add_result = {fx4_add_result_sign[lane_idx], 8'hff, 23'd0};
				else if (fx4_result_nan[lane_idx])
					add_result = 32'h7fffffff;
				else if ((add_result_significand == 0) && add_subnormal)
					add_result = 0;
				else
					add_result = {fx4_add_result_sign[lane_idx], add_result_exponent, add_result_significand};
			assign sum_zero = add_subnormal && (add_result_significand == 0);
			always @(*)
				case (fx4_instruction[70-:6])
					OP_CMPGT_F: compare_result = (!fx4_add_result_sign[lane_idx] && !fx4_equal[lane_idx]) && !fx4_result_nan[lane_idx];
					OP_CMPGE_F: compare_result = (!fx4_add_result_sign[lane_idx] || fx4_equal[lane_idx]) && !fx4_result_nan[lane_idx];
					OP_CMPLT_F: compare_result = (fx4_add_result_sign[lane_idx] && !fx4_equal[lane_idx]) && !fx4_result_nan[lane_idx];
					OP_CMPLE_F: compare_result = (fx4_add_result_sign[lane_idx] || fx4_equal[lane_idx]) && !fx4_result_nan[lane_idx];
					OP_CMPEQ_F: compare_result = fx4_equal[lane_idx] && !fx4_result_nan[lane_idx];
					OP_CMPNE_F: compare_result = !fx4_equal[lane_idx] || fx4_result_nan[lane_idx];
					default: compare_result = 0;
				endcase
			assign mul_normalize_shift = !fx4_significand_product[(lane_idx * 64) + 47];
			assign {mul_normalized_significand, mul_guard, mul_round, mul_sticky_bits} = (mul_normalize_shift ? {fx4_significand_product[(lane_idx * 64) + 45-:46], 1'b0} : fx4_significand_product[(lane_idx * 64) + 46-:47]);
			assign mul_sticky = |mul_sticky_bits;
			assign mul_round_tie = mul_guard && !(mul_round || mul_sticky);
			assign mul_round_up = mul_guard && (mul_round || mul_sticky);
			assign mul_do_round = mul_round_up || (mul_round_tie && mul_normalized_significand[0]);
			assign mul_rounded_significand = mul_normalized_significand + sv2v_cast_23(mul_do_round);
			assign mul_hidden_bit = (mul_normalize_shift ? fx4_significand_product[(lane_idx * 64) + 46] : 1'b1);
			assign mul_round_overflow = mul_do_round && (mul_rounded_significand == 0);
			always @(*)
				if (!mul_hidden_bit)
					mul_exponent = 0;
				else if (mul_normalize_shift && !mul_round_overflow)
					mul_exponent = fx4_mul_exponent[lane_idx * 8+:8];
				else
					mul_exponent = fx4_mul_exponent[lane_idx * 8+:8] + 8'sd1;
			always @(*)
				if (fx4_result_inf[lane_idx])
					fmul_result = {fx4_mul_sign[lane_idx], 8'hff, 23'd0};
				else if (fx4_result_nan[lane_idx])
					fmul_result = 32'h7fffffff;
				else
					fmul_result = {fx4_mul_sign[lane_idx], mul_exponent, mul_rounded_significand};
			function automatic [31:0] sv2v_cast_32;
				input reg [31:0] inp;
				sv2v_cast_32 = inp;
			endfunction
			always @(posedge clk)
				if (ftoi) begin
					if (fx4_result_nan[lane_idx])
						fx5_result[lane_idx * 32+:32] <= 32'h80000000;
					else
						fx5_result[lane_idx * 32+:32] <= shifted_significand;
				end
				else if (fx4_instruction[13])
					fx5_result[lane_idx * 32+:32] <= sv2v_cast_32(compare_result);
				else if (imull)
					fx5_result[lane_idx * 32+:32] <= fx4_significand_product[(lane_idx * 64) + 31-:32];
				else if (imulh)
					fx5_result[lane_idx * 32+:32] <= fx4_significand_product[(lane_idx * 64) + 63-:32];
				else if (fmul)
					fx5_result[lane_idx * 32+:32] <= (fx4_mul_underflow[lane_idx] ? 32'h00000000 : fmul_result);
				else
					fx5_result[lane_idx * 32+:32] <= add_result;
		end
	endgenerate
	always @(posedge clk) begin
		fx5_instruction <= fx4_instruction;
		fx5_mask_value <= fx4_mask_value;
		fx5_thread_idx <= fx4_thread_idx;
		fx5_subcycle <= fx4_subcycle;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			fx5_instruction_valid <= 1'b0;
		else
			fx5_instruction_valid <= fx4_instruction_valid;
endmodule
