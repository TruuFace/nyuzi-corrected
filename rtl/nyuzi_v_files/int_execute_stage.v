/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module int_execute_stage (
	clk,
	reset,
	of_operand1,
	of_operand2,
	of_mask_value,
	of_instruction_valid,
	of_instruction,
	of_thread_idx,
	of_subcycle,
	wb_rollback_en,
	wb_rollback_thread_idx,
	ix_instruction_valid,
	ix_instruction,
	ix_result,
	ix_mask_value,
	ix_thread_idx,
	ix_rollback_en,
	ix_rollback_pc,
	ix_subcycle,
	ix_privileged_op_fault,
	cr_eret_address,
	cr_supervisor_en,
	ix_perf_uncond_branch,
	ix_perf_cond_branch_taken,
	ix_perf_cond_branch_not_taken
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 8;
	input wire [255:0] of_operand1;
	input wire [255:0] of_operand2;
	input wire [7:0] of_mask_value;
	input of_instruction_valid;
	input wire [141:0] of_instruction;
	input wire [2:0] of_thread_idx;
	input wire [2:0] of_subcycle;
	input wire wb_rollback_en;
	input wire [2:0] wb_rollback_thread_idx;
	output reg ix_instruction_valid;
	output reg [141:0] ix_instruction;
	output reg [255:0] ix_result;
	output reg [7:0] ix_mask_value;
	output reg [2:0] ix_thread_idx;
	output reg ix_rollback_en;
	output reg [31:0] ix_rollback_pc;
	output reg [2:0] ix_subcycle;
	output reg ix_privileged_op_fault;
	input wire [255:0] cr_eret_address;
	input [0:7] cr_supervisor_en;
	output reg ix_perf_uncond_branch;
	output reg ix_perf_cond_branch_taken;
	output reg ix_perf_cond_branch_not_taken;
	wire [255:0] vector_result;
	wire eret;
	wire privileged_op_fault;
	reg branch_taken;
	reg conditional_branch;
	wire valid_instruction;
	function automatic [5:0] count_leading_zeros;
		input reg [31:0] val;
		if (val[31])
			count_leading_zeros = 6'd0;
		else if (val[30])
			count_leading_zeros = 6'd1;
		else if (val[29])
			count_leading_zeros = 6'd2;
		else if (val[28])
			count_leading_zeros = 6'd3;
		else if (val[27])
			count_leading_zeros = 6'd4;
		else if (val[26])
			count_leading_zeros = 6'd5;
		else if (val[25])
			count_leading_zeros = 6'd6;
		else if (val[24])
			count_leading_zeros = 6'd7;
		else if (val[23])
			count_leading_zeros = 6'd8;
		else if (val[22])
			count_leading_zeros = 6'd9;
		else if (val[21])
			count_leading_zeros = 6'd10;
		else if (val[20])
			count_leading_zeros = 6'd11;
		else if (val[19])
			count_leading_zeros = 6'd12;
		else if (val[18])
			count_leading_zeros = 6'd13;
		else if (val[17])
			count_leading_zeros = 6'd14;
		else if (val[16])
			count_leading_zeros = 6'd15;
		else if (val[15])
			count_leading_zeros = 6'd16;
		else if (val[14])
			count_leading_zeros = 6'd17;
		else if (val[13])
			count_leading_zeros = 6'd18;
		else if (val[12])
			count_leading_zeros = 6'd19;
		else if (val[11])
			count_leading_zeros = 6'd20;
		else if (val[10])
			count_leading_zeros = 6'd21;
		else if (val[9])
			count_leading_zeros = 6'd22;
		else if (val[8])
			count_leading_zeros = 6'd23;
		else if (val[7])
			count_leading_zeros = 6'd24;
		else if (val[6])
			count_leading_zeros = 6'd25;
		else if (val[5])
			count_leading_zeros = 6'd26;
		else if (val[4])
			count_leading_zeros = 6'd27;
		else if (val[3])
			count_leading_zeros = 6'd28;
		else if (val[2])
			count_leading_zeros = 6'd29;
		else if (val[1])
			count_leading_zeros = 6'd30;
		else if (val[0])
			count_leading_zeros = 6'd31;
		else
			count_leading_zeros = 6'd32;
	endfunction
	function automatic [5:0] count_trailing_zeros;
		input reg [31:0] val;
		if (val[0])
			count_trailing_zeros = 6'd0;
		else if (val[1])
			count_trailing_zeros = 6'd1;
		else if (val[2])
			count_trailing_zeros = 6'd2;
		else if (val[3])
			count_trailing_zeros = 6'd3;
		else if (val[4])
			count_trailing_zeros = 6'd4;
		else if (val[5])
			count_trailing_zeros = 6'd5;
		else if (val[6])
			count_trailing_zeros = 6'd6;
		else if (val[7])
			count_trailing_zeros = 6'd7;
		else if (val[8])
			count_trailing_zeros = 6'd8;
		else if (val[9])
			count_trailing_zeros = 6'd9;
		else if (val[10])
			count_trailing_zeros = 6'd10;
		else if (val[11])
			count_trailing_zeros = 6'd11;
		else if (val[12])
			count_trailing_zeros = 6'd12;
		else if (val[13])
			count_trailing_zeros = 6'd13;
		else if (val[14])
			count_trailing_zeros = 6'd14;
		else if (val[15])
			count_trailing_zeros = 6'd15;
		else if (val[16])
			count_trailing_zeros = 6'd16;
		else if (val[17])
			count_trailing_zeros = 6'd17;
		else if (val[18])
			count_trailing_zeros = 6'd18;
		else if (val[19])
			count_trailing_zeros = 6'd19;
		else if (val[20])
			count_trailing_zeros = 6'd20;
		else if (val[21])
			count_trailing_zeros = 6'd21;
		else if (val[22])
			count_trailing_zeros = 6'd22;
		else if (val[23])
			count_trailing_zeros = 6'd23;
		else if (val[24])
			count_trailing_zeros = 6'd24;
		else if (val[25])
			count_trailing_zeros = 6'd25;
		else if (val[26])
			count_trailing_zeros = 6'd26;
		else if (val[27])
			count_trailing_zeros = 6'd27;
		else if (val[28])
			count_trailing_zeros = 6'd28;
		else if (val[29])
			count_trailing_zeros = 6'd29;
		else if (val[30])
			count_trailing_zeros = 6'd30;
		else if (val[31])
			count_trailing_zeros = 6'd31;
		else
			count_trailing_zeros = 6'd32;
	endfunction
	genvar lane;
	localparam [5:0] OP_ADD_I = 6'b000101;
	localparam [5:0] OP_AND = 6'b000001;
	localparam [5:0] OP_ASHR = 6'b001001;
	localparam [5:0] OP_CLZ = 6'b001100;
	localparam [5:0] OP_CMPEQ_I = 6'b010000;
	localparam [5:0] OP_CMPGE_I = 6'b010011;
	localparam [5:0] OP_CMPGE_U = 6'b010111;
	localparam [5:0] OP_CMPGT_I = 6'b010010;
	localparam [5:0] OP_CMPGT_U = 6'b010110;
	localparam [5:0] OP_CMPLE_I = 6'b010101;
	localparam [5:0] OP_CMPLE_U = 6'b011001;
	localparam [5:0] OP_CMPLT_I = 6'b010100;
	localparam [5:0] OP_CMPLT_U = 6'b011000;
	localparam [5:0] OP_CMPNE_I = 6'b010001;
	localparam [5:0] OP_CTZ = 6'b001110;
	localparam [5:0] OP_GETLANE = 6'b011010;
	localparam [5:0] OP_MOVE = 6'b001111;
	localparam [5:0] OP_OR = 6'b000000;
	localparam [5:0] OP_RECIPROCAL = 6'b011100;
	localparam [5:0] OP_SEXT16 = 6'b011110;
	localparam [5:0] OP_SEXT8 = 6'b011101;
	localparam [5:0] OP_SHL = 6'b001011;
	localparam [5:0] OP_SHR = 6'b001010;
	localparam [5:0] OP_SHUFFLE = 6'b001101;
	localparam [5:0] OP_SUB_I = 6'b000110;
	localparam [5:0] OP_XOR = 6'b000011;
	generate
		for (lane = 0; lane < NUM_VECTOR_LANES; lane = lane + 1) begin : lane_alu_gen
			wire [31:0] lane_operand1;
			wire [31:0] lane_operand2;
			reg [31:0] lane_result;
			wire [31:0] difference;
			wire borrow;
			wire negative;
			wire overflow;
			wire zero;
			wire signed_gtr;
			wire [5:0] lz;
			wire [5:0] tz;
			reg [31:0] reciprocal;
			wire [31:0] fp_operand;
			wire [5:0] reciprocal_estimate;
			wire shift_in_sign;
			wire [31:0] rshift;
			assign lane_operand1 = of_operand1[lane * 32+:32];
			assign lane_operand2 = of_operand2[lane * 32+:32];
			assign {borrow, difference} = {1'b0, lane_operand1} - {1'b0, lane_operand2};
			assign negative = difference[31];
			assign overflow = (lane_operand2[31] == negative) && (lane_operand1[31] != lane_operand2[31]);
			assign zero = difference == 0;
			assign signed_gtr = overflow == negative;
			assign lz = count_leading_zeros(lane_operand2);
			assign tz = count_trailing_zeros(lane_operand2);
			assign shift_in_sign = (of_instruction[70-:6] == 6'b001001 ? lane_operand1[31] : 1'd0);
			function automatic [31:0] sv2v_cast_32;
				input reg [31:0] inp;
				sv2v_cast_32 = inp;
			endfunction
			assign rshift = sv2v_cast_32({{32 {shift_in_sign}}, lane_operand1} >> lane_operand2[4:0]);
			assign fp_operand = lane_operand2;
			reciprocal_rom rom(
				.significand(fp_operand[22:17]),
				.reciprocal_estimate(reciprocal_estimate)
			);
			function automatic [7:0] sv2v_cast_8;
				input reg [7:0] inp;
				sv2v_cast_8 = inp;
			endfunction
			always @(*)
				if (fp_operand[30:23] == 0)
					reciprocal = {fp_operand[31], 8'hff, 23'd0};
				else if (fp_operand[30:23] == 8'hff) begin
					if (fp_operand[22:0] != 0)
						reciprocal = 32'b01111111111111111111111111111111;
					else
						reciprocal = {fp_operand[31], 8'h00, 23'h000000};
				end
				else
					reciprocal = {fp_operand[31], (8'd253 - fp_operand[30:23]) + sv2v_cast_8(fp_operand[22:17] == 0), reciprocal_estimate, {17 {1'b0}}};
			always @(*)
				case (of_instruction[70-:6])
					OP_ASHR, OP_SHR: lane_result = rshift;
					OP_SHL: lane_result = lane_operand1 << lane_operand2[4:0];
					OP_MOVE: lane_result = lane_operand2;
					OP_OR: lane_result = lane_operand1 | lane_operand2;
					OP_CLZ: lane_result = sv2v_cast_32(lz);
					OP_CTZ: lane_result = sv2v_cast_32(tz);
					OP_AND: lane_result = lane_operand1 & lane_operand2;
					OP_XOR: lane_result = lane_operand1 ^ lane_operand2;
					OP_ADD_I: lane_result = lane_operand1 + lane_operand2;
					OP_SUB_I: lane_result = difference;
					OP_CMPEQ_I: lane_result = {{31 {1'b0}}, zero};
					OP_CMPNE_I: lane_result = {{31 {1'b0}}, !zero};
					OP_CMPGT_I: lane_result = {{31 {1'b0}}, signed_gtr && !zero};
					OP_CMPGE_I: lane_result = {{31 {1'b0}}, signed_gtr || zero};
					OP_CMPLT_I: lane_result = {{31 {1'b0}}, !signed_gtr && !zero};
					OP_CMPLE_I: lane_result = {{31 {1'b0}}, !signed_gtr || zero};
					OP_CMPGT_U: lane_result = {{31 {1'b0}}, !borrow && !zero};
					OP_CMPGE_U: lane_result = {{31 {1'b0}}, !borrow || zero};
					OP_CMPLT_U: lane_result = {{31 {1'b0}}, borrow && !zero};
					OP_CMPLE_U: lane_result = {{31 {1'b0}}, borrow || zero};
					OP_SEXT8: lane_result = sv2v_cast_32($signed(lane_operand2[7:0]));
					OP_SEXT16: lane_result = sv2v_cast_32($signed(lane_operand2[15:0]));
					// FIX X1: index with the low 3 bits only. ~lane_operand2 is 32 bits wide, so the
					// part-select start was out of range (simulators wrap it, synthesis may not).
					OP_SHUFFLE, OP_GETLANE: lane_result = of_operand1[{2'b00, ~lane_operand2[2:0]} * 32+:32];
					OP_RECIPROCAL: lane_result = reciprocal;
					default: lane_result = 0;
				endcase
			assign vector_result[lane * 32+:32] = lane_result;
		end
	endgenerate
	localparam [1:0] PIPE_INT_ARITH = 1;
	assign valid_instruction = (of_instruction_valid && (!wb_rollback_en || (wb_rollback_thread_idx != of_thread_idx))) && (of_instruction[21-:2] == PIPE_INT_ARITH);
	localparam [2:0] BRANCH_ERET = 3'b111;
	assign eret = (valid_instruction && of_instruction[26]) && (of_instruction[25-:3] == BRANCH_ERET);
	assign privileged_op_fault = eret && !cr_supervisor_en[of_thread_idx];
	localparam [2:0] BRANCH_ALWAYS = 3'b011;
	localparam [2:0] BRANCH_CALL_OFFSET = 3'b100;
	localparam [2:0] BRANCH_CALL_REGISTER = 3'b110;
	localparam [2:0] BRANCH_NOT_ZERO = 3'b010;
	localparam [2:0] BRANCH_REGISTER = 3'b000;
	localparam [2:0] BRANCH_ZERO = 3'b001;
	always @(*) begin
		branch_taken = 0;
		conditional_branch = 0;
		if ((valid_instruction && of_instruction[26]) && !privileged_op_fault)
			case (of_instruction[25-:3])
				BRANCH_ZERO: begin
					branch_taken = of_operand1[0+:32] == 0;
					conditional_branch = 1;
				end
				BRANCH_NOT_ZERO: begin
					branch_taken = of_operand1[0+:32] != 0;
					conditional_branch = 1;
				end
				BRANCH_ALWAYS, BRANCH_CALL_OFFSET, BRANCH_CALL_REGISTER, BRANCH_REGISTER, BRANCH_ERET: branch_taken = 1;
				default:
					;
			endcase
	end
	always @(posedge clk) begin
		ix_instruction <= of_instruction;
		ix_result <= vector_result;
		ix_mask_value <= of_mask_value;
		ix_thread_idx <= of_thread_idx;
		ix_subcycle <= of_subcycle;
		case (of_instruction[25-:3])
			BRANCH_CALL_REGISTER, BRANCH_REGISTER: ix_rollback_pc <= of_operand1[0+:32];
			BRANCH_ERET: ix_rollback_pc <= cr_eret_address[(7 - of_thread_idx) * 32+:32];
			default: ix_rollback_pc <= of_instruction[141-:32] + of_instruction[58-:32];
		endcase
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			ix_instruction_valid <= 1'b0;
			ix_perf_cond_branch_not_taken <= 1'b0;
			ix_perf_cond_branch_taken <= 1'b0;
			ix_perf_uncond_branch <= 1'b0;
			ix_privileged_op_fault <= 1'b0;
			ix_rollback_en <= 1'b0;
		end
		else begin
			if (valid_instruction) begin
				ix_instruction_valid <= 1;
				ix_privileged_op_fault <= privileged_op_fault;
				ix_rollback_en <= branch_taken;
			end
			else begin
				ix_instruction_valid <= 0;
				ix_rollback_en <= 0;
			end
			ix_perf_uncond_branch <= !conditional_branch && branch_taken;
			ix_perf_cond_branch_taken <= conditional_branch && branch_taken;
			ix_perf_cond_branch_not_taken <= conditional_branch && !branch_taken;
		end
endmodule
