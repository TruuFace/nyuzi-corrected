/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module scoreboard (
	clk,
	reset,
	next_instruction,
	scoreboard_can_issue,
	will_issue,
	writeback_en,
	wb_writeback_vector,
	wb_writeback_reg,
	rollback_en,
	wb_rollback_pipeline
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 8;
	input wire [141:0] next_instruction;
	output wire scoreboard_can_issue;
	input will_issue;
	input writeback_en;
	input wb_writeback_vector;
	input wire [4:0] wb_writeback_reg;
	input rollback_en;
	input wire [1:0] wb_rollback_pipeline;
	localparam NUM_REGISTERS = 32;
	localparam SCOREBOARD_ENTRIES = 64;
	localparam ROLLBACK_STAGES = 4;
	reg [3:0] has_writeback;
	reg [5:0] writeback_reg [0:3];
	reg [63:0] scoreboard_regs;
	wire [63:0] scoreboard_regs_nxt;
	reg [63:0] dest_bitmap;
	reg [63:0] dep_bitmap;
	reg [63:0] rollback_bitmap;
	reg [63:0] writeback_bitmap;
	wire [63:0] clear_bitmap;
	wire [63:0] set_bitmap;
	localparam [1:0] PIPE_MEM = 0;
	always @(*) begin
		rollback_bitmap = 0;
		if (rollback_en) begin
			begin : sv2v_autoblock_25
				reg signed [31:0] i;
				for (i = 0; i < 3; i = i + 1)
					if (has_writeback[i])
						rollback_bitmap[writeback_reg[i]] = 1;
			end
			if (has_writeback[3] && (wb_rollback_pipeline == PIPE_MEM))
				rollback_bitmap[writeback_reg[3]] = 1;
		end
	end
	always @(*) begin
		dep_bitmap = 0;
		if (next_instruction[77])
			if (next_instruction[76])
				dep_bitmap[{1'b1, next_instruction[75-:5]}] = 1;
			else
				dep_bitmap[{1'b0, next_instruction[75-:5]}] = 1;
		if (next_instruction[101])
			dep_bitmap[{1'b0, next_instruction[100-:5]}] = 1;
		if (next_instruction[95])
			dep_bitmap[{1'b0, next_instruction[94-:5]}] = 1;
		if (next_instruction[89])
			dep_bitmap[{1'b1, next_instruction[88-:5]}] = 1;
		if (next_instruction[83])
			dep_bitmap[{1'b1, next_instruction[82-:5]}] = 1;
	end
	always @(*) begin
		dest_bitmap = 0;
		if (next_instruction[77])
			if (next_instruction[76])
				dest_bitmap[{1'b1, next_instruction[75-:5]}] = 1;
			else
				dest_bitmap[{1'b0, next_instruction[75-:5]}] = 1;
	end
	always @(*) begin
		writeback_bitmap = 0;
		if (writeback_en)
			if (wb_writeback_vector)
				writeback_bitmap[{1'b1, wb_writeback_reg}] = 1;
			else
				writeback_bitmap[{1'b0, wb_writeback_reg}] = 1;
	end
	assign clear_bitmap = rollback_bitmap | writeback_bitmap;
	assign set_bitmap = dest_bitmap & {SCOREBOARD_ENTRIES {will_issue}};
	assign scoreboard_regs_nxt = (scoreboard_regs & ~clear_bitmap) | set_bitmap;
	assign scoreboard_can_issue = (scoreboard_regs & dep_bitmap) == 0;
	always @(posedge clk or posedge reset)
		if (reset) begin
			scoreboard_regs <= {64 {1'sb0}};
			has_writeback <= {4 {1'sb0}};
		end
		else begin
			scoreboard_regs <= scoreboard_regs_nxt;
			has_writeback <= {has_writeback[2:0], will_issue && next_instruction[77]};
		end
	always @(posedge clk) begin
		if (will_issue)
			writeback_reg[0] <= {next_instruction[76], next_instruction[75-:5]};
		begin : sv2v_autoblock_26
			reg signed [31:0] i;
			for (i = 1; i < ROLLBACK_STAGES; i = i + 1)
				writeback_reg[i] <= writeback_reg[i - 1];
		end
	end
endmodule
