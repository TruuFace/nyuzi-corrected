module fp_execute_stage3 (
	clk,
	reset,
	fx2_mask_value,
	fx2_instruction_valid,
	fx2_instruction,
	fx2_thread_idx,
	fx2_subcycle,
	fx2_result_inf,
	fx2_result_nan,
	fx2_equal,
	fx2_ftoi_lshift,
	fx2_significand_le,
	fx2_significand_se,
	fx2_logical_subtract,
	fx2_add_exponent,
	fx2_add_result_sign,
	fx2_guard,
	fx2_round,
	fx2_sticky,
	fx2_significand_product,
	fx2_mul_exponent,
	fx2_mul_underflow,
	fx2_mul_sign,
	fx3_instruction_valid,
	fx3_instruction,
	fx3_mask_value,
	fx3_thread_idx,
	fx3_subcycle,
	fx3_result_inf,
	fx3_result_nan,
	fx3_equal,
	fx3_ftoi_lshift,
	fx3_add_significand,
	fx3_add_exponent,
	fx3_add_result_sign,
	fx3_logical_subtract,
	fx3_significand_product,
	fx3_mul_exponent,
	fx3_mul_underflow,
	fx3_mul_sign
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 4;  // PHYS_FP_LANES=4
	input wire [3:0] fx2_mask_value;
	input fx2_instruction_valid;
	input wire [141:0] fx2_instruction;
	input wire [2:0] fx2_thread_idx;
	input wire [2:0] fx2_subcycle;
	input [3:0] fx2_result_inf;
	input [3:0] fx2_result_nan;
	input [3:0] fx2_equal;
	input [23:0] fx2_ftoi_lshift;
	input wire [127:0] fx2_significand_le;
	input wire [127:0] fx2_significand_se;
	input [3:0] fx2_logical_subtract;
	input [31:0] fx2_add_exponent;
	input [3:0] fx2_add_result_sign;
	input [3:0] fx2_guard;
	input [3:0] fx2_round;
	input [3:0] fx2_sticky;
	input [255:0] fx2_significand_product;
	input [31:0] fx2_mul_exponent;
	input [3:0] fx2_mul_underflow;
	input [3:0] fx2_mul_sign;
	output reg fx3_instruction_valid;
	output reg [141:0] fx3_instruction;
	output reg [3:0] fx3_mask_value;
	output reg [2:0] fx3_thread_idx;
	output reg [2:0] fx3_subcycle;
	output reg [3:0] fx3_result_inf;
	output reg [3:0] fx3_result_nan;
	output reg [3:0] fx3_equal;
	output reg [23:0] fx3_ftoi_lshift;
	output reg [127:0] fx3_add_significand;
	output reg [31:0] fx3_add_exponent;
	output reg [3:0] fx3_add_result_sign;
	output reg [3:0] fx3_logical_subtract;
	output reg [255:0] fx3_significand_product;
	output reg [31:0] fx3_mul_exponent;
	output reg [3:0] fx3_mul_underflow;
	output reg [3:0] fx3_mul_sign;
	wire ftoi;
	localparam [5:0] OP_FTOI = 6'b011011;
	assign ftoi = fx2_instruction[70-:6] == OP_FTOI;
	genvar lane_idx;
	generate
		for (lane_idx = 0; lane_idx < NUM_VECTOR_LANES; lane_idx = lane_idx + 1) begin : lane_logic_gen
			wire carry_in;
			wire [31:0] unnormalized_sum;
			wire sum_odd;
			wire round_up;
			wire round_tie;
			wire do_round;
			wire _unused;
			assign sum_odd = fx2_significand_le[lane_idx * 32] ^ fx2_significand_se[lane_idx * 32];
			assign round_tie = fx2_guard[lane_idx] && !(fx2_round[lane_idx] || fx2_sticky[lane_idx]);
			assign round_up = fx2_guard[lane_idx] && (fx2_round[lane_idx] || fx2_sticky[lane_idx]);
			assign do_round = round_up || (sum_odd && round_tie);
			assign carry_in = fx2_logical_subtract[lane_idx] ^ (do_round && !ftoi);
			assign {unnormalized_sum, _unused} = {fx2_significand_le[lane_idx * 32+:32], 1'b1} + {fx2_significand_se[lane_idx * 32+:32] ^ {32 {fx2_logical_subtract[lane_idx]}}, carry_in};
			always @(posedge clk) begin
				fx3_result_inf[lane_idx] <= fx2_result_inf[lane_idx];
				fx3_result_nan[lane_idx] <= fx2_result_nan[lane_idx];
				fx3_equal[lane_idx] <= fx2_equal[lane_idx];
				fx3_ftoi_lshift[lane_idx * 6+:6] <= fx2_ftoi_lshift[lane_idx * 6+:6];
				fx3_add_significand[lane_idx * 32+:32] <= unnormalized_sum;
				fx3_add_exponent[lane_idx * 8+:8] <= fx2_add_exponent[lane_idx * 8+:8];
				fx3_logical_subtract[lane_idx] <= fx2_logical_subtract[lane_idx];
				fx3_add_result_sign[lane_idx] <= fx2_add_result_sign[lane_idx];
				fx3_significand_product[lane_idx * 64+:64] <= fx2_significand_product[lane_idx * 64+:64];
				fx3_mul_exponent[lane_idx * 8+:8] <= fx2_mul_exponent[lane_idx * 8+:8];
				fx3_mul_underflow[lane_idx] <= fx2_mul_underflow[lane_idx];
				fx3_mul_sign[lane_idx] <= fx2_mul_sign[lane_idx];
			end
		end
	endgenerate
	always @(posedge clk) begin
		fx3_instruction <= fx2_instruction;
		fx3_mask_value <= fx2_mask_value;
		fx3_thread_idx <= fx2_thread_idx;
		fx3_subcycle <= fx2_subcycle;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			fx3_instruction_valid <= 1'b0;
		else
			fx3_instruction_valid <= fx2_instruction_valid;
endmodule
