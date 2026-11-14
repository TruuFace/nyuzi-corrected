module fp_execute_stage2 (
	clk,
	reset,
	wb_rollback_en,
	wb_rollback_thread_idx,
	wb_rollback_pipeline,
	fx1_mask_value,
	fx1_instruction_valid,
	fx1_instruction,
	fx1_thread_idx,
	fx1_subcycle,
	fx1_result_inf,
	fx1_result_nan,
	fx1_equal,
	fx1_ftoi_lshift,
	fx1_significand_le,
	fx1_significand_se,
	fx1_logical_subtract,
	fx1_se_align_shift,
	fx1_add_exponent,
	fx1_add_result_sign,
	fx1_mul_exponent,
	fx1_mul_sign,
	fx1_multiplicand,
	fx1_multiplier,
	fx1_mul_underflow,
	fx2_instruction_valid,
	fx2_instruction,
	fx2_mask_value,
	fx2_thread_idx,
	fx2_subcycle,
	fx2_result_inf,
	fx2_result_nan,
	fx2_equal,
	fx2_ftoi_lshift,
	fx2_logical_subtract,
	fx2_add_result_sign,
	fx2_significand_le,
	fx2_significand_se,
	fx2_add_exponent,
	fx2_guard,
	fx2_round,
	fx2_sticky,
	fx2_significand_product,
	fx2_mul_exponent,
	fx2_mul_underflow,
	fx2_mul_sign
);
	input clk;
	input reset;
	input wire wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	input wire [1:0] wb_rollback_pipeline;
	localparam NUM_VECTOR_LANES = 4;  // PHYS_FP_LANES=4
	input wire [3:0] fx1_mask_value;
	input fx1_instruction_valid;
	input wire [141:0] fx1_instruction;
	input wire [2:0] fx1_thread_idx;
	input wire [2:0] fx1_subcycle;
	input [3:0] fx1_result_inf;
	input [3:0] fx1_result_nan;
	input [3:0] fx1_equal;
	input [23:0] fx1_ftoi_lshift;
	input wire [127:0] fx1_significand_le;
	input wire [127:0] fx1_significand_se;
	input [3:0] fx1_logical_subtract;
	input [23:0] fx1_se_align_shift;
	input [31:0] fx1_add_exponent;
	input [3:0] fx1_add_result_sign;
	input [31:0] fx1_mul_exponent;
	input [3:0] fx1_mul_sign;
	input [127:0] fx1_multiplicand;
	input [127:0] fx1_multiplier;
	input [3:0] fx1_mul_underflow;
	output reg fx2_instruction_valid;
	output reg [141:0] fx2_instruction;
	output reg [3:0] fx2_mask_value;
	output reg [2:0] fx2_thread_idx;
	output reg [2:0] fx2_subcycle;
	output reg [3:0] fx2_result_inf;
	output reg [3:0] fx2_result_nan;
	output reg [3:0] fx2_equal;
	output reg [23:0] fx2_ftoi_lshift;
	output reg [3:0] fx2_logical_subtract;
	output reg [3:0] fx2_add_result_sign;
	output reg [127:0] fx2_significand_le;
	output reg [127:0] fx2_significand_se;
	output reg [31:0] fx2_add_exponent;
	output reg [3:0] fx2_guard;
	output reg [3:0] fx2_round;
	output reg [3:0] fx2_sticky;
	output reg [255:0] fx2_significand_product;
	output reg [31:0] fx2_mul_exponent;
	output reg [3:0] fx2_mul_underflow;
	output reg [3:0] fx2_mul_sign;
	wire imulhs;
	localparam [5:0] OP_MULH_I = 6'b011111;
	assign imulhs = fx1_instruction[70-:6] == OP_MULH_I;
	genvar lane_idx;
	generate
		for (lane_idx = 0; lane_idx < NUM_VECTOR_LANES; lane_idx = lane_idx + 1) begin : lane_logic_gen
			wire [31:0] aligned_significand;
			wire guard;
			wire round;
			wire [24:0] sticky_bits;
			wire sticky;
			wire [63:0] sext_multiplicand;
			wire [63:0] sext_multiplier;
			assign {aligned_significand, guard, round, sticky_bits} = {fx1_significand_se[lane_idx * 32+:32], 27'd0} >> fx1_se_align_shift[lane_idx * 6+:6];
			assign sticky = |sticky_bits;
			assign sext_multiplicand = {{32 {fx1_multiplicand[(lane_idx * 32) + 31] && imulhs}}, fx1_multiplicand[lane_idx * 32+:32]};
			assign sext_multiplier = {{32 {fx1_multiplier[(lane_idx * 32) + 31] && imulhs}}, fx1_multiplier[lane_idx * 32+:32]};
			always @(posedge clk) begin
				fx2_significand_le[lane_idx * 32+:32] <= fx1_significand_le[lane_idx * 32+:32];
				fx2_significand_se[lane_idx * 32+:32] <= aligned_significand;
				fx2_add_exponent[lane_idx * 8+:8] <= fx1_add_exponent[lane_idx * 8+:8];
				fx2_logical_subtract[lane_idx] <= fx1_logical_subtract[lane_idx];
				fx2_add_result_sign[lane_idx] <= fx1_add_result_sign[lane_idx];
				fx2_guard[lane_idx] <= guard;
				fx2_round[lane_idx] <= round;
				fx2_sticky[lane_idx] <= sticky;
				fx2_mul_exponent[lane_idx * 8+:8] <= fx1_mul_exponent[lane_idx * 8+:8];
				fx2_mul_underflow[lane_idx] <= fx1_mul_underflow[lane_idx];
				fx2_mul_sign[lane_idx] <= fx1_mul_sign[lane_idx];
				fx2_result_inf[lane_idx] <= fx1_result_inf[lane_idx];
				fx2_result_nan[lane_idx] <= fx1_result_nan[lane_idx];
				fx2_equal[lane_idx] <= fx1_equal[lane_idx];
				fx2_ftoi_lshift[lane_idx * 6+:6] <= fx1_ftoi_lshift[lane_idx * 6+:6];
				fx2_significand_product[lane_idx * 64+:64] <= sext_multiplicand * sext_multiplier;
			end
		end
	endgenerate
	always @(posedge clk) begin
		fx2_instruction <= fx1_instruction;
		fx2_mask_value <= fx1_mask_value;
		fx2_thread_idx <= fx1_thread_idx;
		fx2_subcycle <= fx1_subcycle;
	end
	localparam [1:0] PIPE_MEM = 0;
	always @(posedge clk or posedge reset)
		if (reset)
			fx2_instruction_valid <= 1'b0;
		else
			fx2_instruction_valid <= fx1_instruction_valid && ((!wb_rollback_en || (wb_rollback_thread_idx != fx1_thread_idx)) || (wb_rollback_pipeline != PIPE_MEM));
endmodule
