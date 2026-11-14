module fp_execute_stage4 (
	clk,
	reset,
	fx3_mask_value,
	fx3_instruction_valid,
	fx3_instruction,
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
	fx3_mul_sign,
	fx4_instruction_valid,
	fx4_instruction,
	fx4_mask_value,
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
	fx4_mul_sign
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 4;  // PHYS_FP_LANES=4
	input wire [3:0] fx3_mask_value;
	input fx3_instruction_valid;
	input wire [141:0] fx3_instruction;
	input wire [2:0] fx3_thread_idx;
	input wire [2:0] fx3_subcycle;
	input [3:0] fx3_result_inf;
	input [3:0] fx3_result_nan;
	input [3:0] fx3_equal;
	input [23:0] fx3_ftoi_lshift;
	input wire [127:0] fx3_add_significand;
	input [31:0] fx3_add_exponent;
	input [3:0] fx3_add_result_sign;
	input [3:0] fx3_logical_subtract;
	input [255:0] fx3_significand_product;
	input [31:0] fx3_mul_exponent;
	input [3:0] fx3_mul_underflow;
	input [3:0] fx3_mul_sign;
	output reg fx4_instruction_valid;
	output reg [141:0] fx4_instruction;
	output reg [3:0] fx4_mask_value;
	output reg [2:0] fx4_thread_idx;
	output reg [2:0] fx4_subcycle;
	output reg [3:0] fx4_result_inf;
	output reg [3:0] fx4_result_nan;
	output reg [3:0] fx4_equal;
	output reg [31:0] fx4_add_exponent;
	output reg [127:0] fx4_add_significand;
	output reg [3:0] fx4_add_result_sign;
	output reg [3:0] fx4_logical_subtract;
	output reg [23:0] fx4_norm_shift;
	output reg [255:0] fx4_significand_product;
	output reg [31:0] fx4_mul_exponent;
	output reg [3:0] fx4_mul_underflow;
	output reg [3:0] fx4_mul_sign;
	wire ftoi;
	localparam [5:0] OP_FTOI = 6'b011011;
	assign ftoi = fx3_instruction[70-:6] == OP_FTOI;
	genvar lane_idx;
	generate
		for (lane_idx = 0; lane_idx < NUM_VECTOR_LANES; lane_idx = lane_idx + 1) begin : lane_logic_gen
			reg [5:0] leading_zeroes;
			always @(*) begin
				leading_zeroes = 0;
				casez (fx3_add_significand[lane_idx * 32+:32])
					32'b1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 0;
					32'b01zzzzzzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 1;
					32'b001zzzzzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 2;
					32'b0001zzzzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 3;
					32'b00001zzzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 4;
					32'b000001zzzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 5;
					32'b0000001zzzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 6;
					32'b00000001zzzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 7;
					32'b000000001zzzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 8;
					32'b0000000001zzzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 9;
					32'b00000000001zzzzzzzzzzzzzzzzzzzzz: leading_zeroes = 10;
					32'b000000000001zzzzzzzzzzzzzzzzzzzz: leading_zeroes = 11;
					32'b0000000000001zzzzzzzzzzzzzzzzzzz: leading_zeroes = 12;
					32'b00000000000001zzzzzzzzzzzzzzzzzz: leading_zeroes = 13;
					32'b000000000000001zzzzzzzzzzzzzzzzz: leading_zeroes = 14;
					32'b0000000000000001zzzzzzzzzzzzzzzz: leading_zeroes = 15;
					32'b00000000000000001zzzzzzzzzzzzzzz: leading_zeroes = 16;
					32'b000000000000000001zzzzzzzzzzzzzz: leading_zeroes = 17;
					32'b0000000000000000001zzzzzzzzzzzzz: leading_zeroes = 18;
					32'b00000000000000000001zzzzzzzzzzzz: leading_zeroes = 19;
					32'b000000000000000000001zzzzzzzzzzz: leading_zeroes = 20;
					32'b0000000000000000000001zzzzzzzzzz: leading_zeroes = 21;
					32'b00000000000000000000001zzzzzzzzz: leading_zeroes = 22;
					32'b000000000000000000000001zzzzzzzz: leading_zeroes = 23;
					32'b0000000000000000000000001zzzzzzz: leading_zeroes = 24;
					32'b00000000000000000000000001zzzzzz: leading_zeroes = 25;
					32'b000000000000000000000000001zzzzz: leading_zeroes = 26;
					32'b0000000000000000000000000001zzzz: leading_zeroes = 27;
					32'b00000000000000000000000000001zzz: leading_zeroes = 28;
					32'b000000000000000000000000000001zz: leading_zeroes = 29;
					32'b0000000000000000000000000000001z: leading_zeroes = 30;
					32'b00000000000000000000000000000001: leading_zeroes = 31;
					32'b00000000000000000000000000000000: leading_zeroes = 32;
					default: leading_zeroes = 0;
				endcase
			end
			always @(posedge clk) begin
				fx4_add_significand[lane_idx * 32+:32] <= fx3_add_significand[lane_idx * 32+:32];
				fx4_norm_shift[lane_idx * 6+:6] <= (ftoi ? fx3_ftoi_lshift[lane_idx * 6+:6] : leading_zeroes);
				fx4_add_exponent[lane_idx * 8+:8] <= fx3_add_exponent[lane_idx * 8+:8];
				fx4_add_result_sign[lane_idx] <= fx3_add_result_sign[lane_idx];
				fx4_logical_subtract[lane_idx] <= fx3_logical_subtract[lane_idx];
				fx4_significand_product[lane_idx * 64+:64] <= fx3_significand_product[lane_idx * 64+:64];
				fx4_mul_exponent[lane_idx * 8+:8] <= fx3_mul_exponent[lane_idx * 8+:8];
				fx4_mul_underflow[lane_idx] <= fx3_mul_underflow[lane_idx];
				fx4_mul_sign[lane_idx] <= fx3_mul_sign[lane_idx];
				fx4_result_inf[lane_idx] <= fx3_result_inf[lane_idx];
				fx4_result_nan[lane_idx] <= fx3_result_nan[lane_idx];
				fx4_equal[lane_idx] <= fx3_equal[lane_idx];
			end
		end
	endgenerate
	always @(posedge clk) begin
		fx4_instruction <= fx3_instruction;
		fx4_mask_value <= fx3_mask_value;
		fx4_thread_idx <= fx3_thread_idx;
		fx4_subcycle <= fx3_subcycle;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			fx4_instruction_valid <= 1'b0;
		else
			fx4_instruction_valid <= fx3_instruction_valid;
endmodule
