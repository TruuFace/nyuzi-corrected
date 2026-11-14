/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off PINMISSING */
/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDGENVAR */
/* verilator lint_off BLKSEQ */
/* END AUTO VERILATOR LINT WAIVERS */
module thread_select_stage (
	clk,
	reset,
	id_instruction,
	id_instruction_valid,
	id_thread_idx,
	ts_fetch_en,
	ts_instruction_valid,
	ts_instruction,
	ts_thread_idx,
	ts_subcycle,
	wb_writeback_en,
	wb_writeback_thread_idx,
	wb_writeback_vector,
	wb_writeback_reg,
	wb_writeback_last_subcycle,
	wb_rollback_thread_idx,
	wb_rollback_en,
	wb_rollback_pipeline,
	wb_rollback_subcycle,
	thread_en,
	wb_suspend_thread_oh,
	l2i_dcache_wake_bitmap,
	ior_wake_bitmap,
	ts_perf_instruction_issue
);
	input clk;
	input reset;
	localparam NUM_VECTOR_LANES = 8;
	input wire [141:0] id_instruction;
	input id_instruction_valid;
	input wire [2:0] id_thread_idx;
	output wire [7:0] ts_fetch_en;
	output reg ts_instruction_valid;
	output reg [141:0] ts_instruction;
	output reg [2:0] ts_thread_idx;
	output reg [2:0] ts_subcycle;
	input wb_writeback_en;
	input wire [2:0] wb_writeback_thread_idx;
	input wb_writeback_vector;
	input wire [4:0] wb_writeback_reg;
	input wb_writeback_last_subcycle;
	input wire [2:0] wb_rollback_thread_idx;
	input wb_rollback_en;
	input wire [1:0] wb_rollback_pipeline;
	input wire [3:0] wb_rollback_subcycle;
	input wire [7:0] thread_en;
	input wire [7:0] wb_suspend_thread_oh;
	input wire [7:0] l2i_dcache_wake_bitmap;
	input wire [7:0] ior_wake_bitmap;
	output reg ts_perf_instruction_issue;
	localparam THREAD_FIFO_SIZE = 8;
	localparam WRITEBACK_ALLOC_STAGES = 4;
	wire [141:0] thread_instr [0:7];
	wire [141:0] issue_instr;
	reg [7:0] thread_blocked;
	wire [7:0] can_issue_thread;
	wire [7:0] thread_issue_oh;
	wire [2:0] issue_thread_idx;
	reg [3:0] writeback_allocate;
	reg [3:0] writeback_allocate_nxt;
	reg [3:0] current_subcycle [0:7];
	wire issue_last_subcycle [0:7];
	genvar thread_idx;
	localparam [1:0] PIPE_INT_ARITH = 1;
	localparam [1:0] PIPE_MEM = 0;
	generate
		for (thread_idx = 0; thread_idx < 8; thread_idx = thread_idx + 1) begin : thread_logic_gen
			wire ififo_almost_full;
			wire ififo_empty;
			reg writeback_conflict;
			wire rollback_this_thread;
			wire enqueue_this_thread;
			wire writeback_this_thread;
			wire scoreboard_can_issue;
			function automatic [2:0] sv2v_cast_3;
				input reg [2:0] inp;
				sv2v_cast_3 = inp;
			endfunction
			assign enqueue_this_thread = id_instruction_valid && (id_thread_idx == sv2v_cast_3(thread_idx));
			sync_fifo #(
				.WIDTH(142),
				.SIZE(THREAD_FIFO_SIZE),
				.ALMOST_FULL_THRESHOLD(5)
			) instruction_fifo(
				.flush_en(rollback_this_thread),
				.full(),
				.almost_full(ififo_almost_full),
				.enqueue_en(enqueue_this_thread),
				.enqueue_value(id_instruction),
				.empty(ififo_empty),
				.almost_empty(),
				.dequeue_en(issue_last_subcycle[thread_idx]),
				.dequeue_value(thread_instr[thread_idx]),
				.clk(clk),
				.reset(reset)
			);
			assign writeback_this_thread = (wb_writeback_en && (wb_writeback_thread_idx == sv2v_cast_3(thread_idx))) && wb_writeback_last_subcycle;
			assign rollback_this_thread = wb_rollback_en && (wb_rollback_thread_idx == sv2v_cast_3(thread_idx));
			scoreboard scoreboard(
				.next_instruction(thread_instr[thread_idx]),
				.will_issue(thread_issue_oh[thread_idx]),
				.writeback_en(writeback_this_thread),
				.rollback_en(rollback_this_thread),
				.clk(clk),
				.reset(reset),
				.scoreboard_can_issue(scoreboard_can_issue),
				.wb_writeback_vector(wb_writeback_vector),
				.wb_writeback_reg(wb_writeback_reg),
				.wb_rollback_pipeline(wb_rollback_pipeline)
			);
			assign ts_fetch_en[thread_idx] = !ififo_almost_full && thread_en[thread_idx];
			always @(*)
				case (thread_instr[thread_idx][21-:2])
					PIPE_INT_ARITH: writeback_conflict = writeback_allocate[0];
					PIPE_MEM: writeback_conflict = writeback_allocate[1];
					default: writeback_conflict = 0;
				endcase
			assign can_issue_thread[thread_idx] = ((((!ififo_empty && (scoreboard_can_issue || (current_subcycle[thread_idx] != 0))) && thread_en[thread_idx]) && !rollback_this_thread) && !writeback_conflict) && !thread_blocked[thread_idx];
			assign issue_last_subcycle[thread_idx] = thread_issue_oh[thread_idx] && (current_subcycle[thread_idx] == thread_instr[thread_idx][12-:4]);
			function automatic [3:0] sv2v_cast_AE284;
				input reg [3:0] inp;
				sv2v_cast_AE284 = inp;
			endfunction
			always @(posedge clk or posedge reset)
				if (reset)
					current_subcycle[thread_idx] <= 0;
				else if (wb_rollback_en && (wb_rollback_thread_idx == sv2v_cast_3(thread_idx)))
					current_subcycle[thread_idx] <= wb_rollback_subcycle;
				else if (issue_last_subcycle[thread_idx])
					current_subcycle[thread_idx] <= 0;
				else if (thread_issue_oh[thread_idx])
					current_subcycle[thread_idx] <= current_subcycle[thread_idx] + sv2v_cast_AE284(1);
		end
	endgenerate
	localparam [1:0] PIPE_FLOAT_ARITH = 2;
	always @(*) begin
		writeback_allocate_nxt = {1'b0, writeback_allocate[3:1]};
		if (|thread_issue_oh)
			case (issue_instr[21-:2])
				PIPE_FLOAT_ARITH: writeback_allocate_nxt[3] = 1'b1;
				PIPE_MEM: writeback_allocate_nxt[0] = 1'b1;
				default:
					;
			endcase
	end
	rr_arbiter #(.NUM_REQUESTERS(8)) thread_select_arbiter(
		.request(can_issue_thread),
		.update_lru(1'b1),
		.grant_oh(thread_issue_oh),
		.clk(clk),
		.reset(reset)
	);
	oh_to_idx #(.NUM_SIGNALS(8)) thread_oh_to_idx(
		.one_hot(thread_issue_oh),
		.index(issue_thread_idx)
	);
	assign issue_instr = thread_instr[issue_thread_idx];
	always @(posedge clk) begin
		ts_instruction <= issue_instr;
		ts_thread_idx <= issue_thread_idx;
		ts_subcycle <= current_subcycle[issue_thread_idx];
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			thread_blocked <= {8 {1'sb0}};
			ts_instruction_valid <= 1'b0;
			ts_perf_instruction_issue <= 1'b0;
			writeback_allocate <= {4 {1'sb0}};
		end
		else begin
			ts_instruction_valid <= |thread_issue_oh;
			thread_blocked <= (thread_blocked | wb_suspend_thread_oh) & ~(l2i_dcache_wake_bitmap | ior_wake_bitmap);
			writeback_allocate <= writeback_allocate_nxt;
			ts_perf_instruction_issue <= |thread_issue_oh;
		end
endmodule
