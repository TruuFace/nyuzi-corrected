/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module jtag_tap_controller (
	clk,
	reset,
	jtag_tck,
	jtag_trst_n,
	jtag_tdi,
	jtag_tms,
	jtag_tdo,
	data_shift_val,
	capture_dr,
	shift_dr,
	update_dr,
	jtag_instruction,
	update_ir
);
	parameter INSTRUCTION_WIDTH = 1;
	input clk;
	input reset;
	input wire jtag_tck;
	input wire jtag_trst_n;
	input wire jtag_tdi;
	input wire jtag_tms;
	output wire jtag_tdo;
	input data_shift_val;
	output wire capture_dr;
	output wire shift_dr;
	output wire update_dr;
	output reg [INSTRUCTION_WIDTH - 1:0] jtag_instruction;
	output wire update_ir;
	reg signed [31:0] state_ff;
	reg signed [31:0] state_nxt;
	reg last_tck;
	wire tck_rising_edge;
	wire tck_falling_edge;
	wire tck_sync;
	wire tms_sync;
	wire tdi_sync;
	wire trst_sync_n;
	reg jtag_tdo_r;
	assign jtag_tdo = jtag_tdo_r;
	localparam signed [31:0] JTAG_CAPTURE_DR = 3;
	localparam signed [31:0] JTAG_CAPTURE_IR = 10;
	localparam signed [31:0] JTAG_EXIT1_DR = 5;
	localparam signed [31:0] JTAG_EXIT1_IR = 12;
	localparam signed [31:0] JTAG_EXIT2_DR = 7;
	localparam signed [31:0] JTAG_EXIT2_IR = 14;
	localparam signed [31:0] JTAG_IDLE = 1;
	localparam signed [31:0] JTAG_PAUSE_DR = 6;
	localparam signed [31:0] JTAG_PAUSE_IR = 13;
	localparam signed [31:0] JTAG_RESET = 0;
	localparam signed [31:0] JTAG_SELECT_DR_SCAN = 2;
	localparam signed [31:0] JTAG_SELECT_IR_SCAN = 9;
	localparam signed [31:0] JTAG_SHIFT_DR = 4;
	localparam signed [31:0] JTAG_SHIFT_IR = 11;
	localparam signed [31:0] JTAG_UPDATE_DR = 8;
	localparam signed [31:0] JTAG_UPDATE_IR = 15;
	always @(*) begin
		state_nxt = state_ff;
		case (state_ff)
			JTAG_IDLE:
				if (tms_sync)
					state_nxt = JTAG_SELECT_DR_SCAN;
			JTAG_SELECT_DR_SCAN:
				if (tms_sync)
					state_nxt = JTAG_SELECT_IR_SCAN;
				else
					state_nxt = JTAG_CAPTURE_DR;
			JTAG_CAPTURE_DR:
				if (tms_sync)
					state_nxt = JTAG_EXIT1_DR;
				else
					state_nxt = JTAG_SHIFT_DR;
			JTAG_SHIFT_DR:
				if (tms_sync)
					state_nxt = JTAG_EXIT1_DR;
			JTAG_EXIT1_DR:
				if (tms_sync)
					state_nxt = JTAG_UPDATE_DR;
				else
					state_nxt = JTAG_PAUSE_DR;
			JTAG_PAUSE_DR:
				if (tms_sync)
					state_nxt = JTAG_EXIT2_DR;
			JTAG_EXIT2_DR:
				if (tms_sync)
					state_nxt = JTAG_UPDATE_DR;
				else
					state_nxt = JTAG_SHIFT_DR;
			JTAG_UPDATE_DR: state_nxt = JTAG_IDLE;
			JTAG_SELECT_IR_SCAN:
				if (tms_sync)
					state_nxt = JTAG_IDLE;
				else
					state_nxt = JTAG_CAPTURE_IR;
			JTAG_CAPTURE_IR:
				if (tms_sync)
					state_nxt = JTAG_EXIT1_IR;
				else
					state_nxt = JTAG_SHIFT_IR;
			JTAG_SHIFT_IR:
				if (tms_sync)
					state_nxt = JTAG_EXIT1_IR;
			JTAG_EXIT1_IR:
				if (tms_sync)
					state_nxt = JTAG_UPDATE_IR;
				else
					state_nxt = JTAG_PAUSE_IR;
			JTAG_PAUSE_IR:
				if (tms_sync)
					state_nxt = JTAG_EXIT2_IR;
			JTAG_EXIT2_IR:
				if (tms_sync)
					state_nxt = JTAG_UPDATE_IR;
				else
					state_nxt = JTAG_SHIFT_IR;
			JTAG_UPDATE_IR:
				if (tms_sync)
					state_nxt = JTAG_SELECT_DR_SCAN;
				else
					state_nxt = JTAG_IDLE;
			JTAG_RESET:
				if (!tms_sync)
					state_nxt = JTAG_IDLE;
			default: state_nxt = JTAG_RESET;
		endcase
	end
	synchronizer #(.WIDTH(4)) synchronizer(
		.data_i({jtag_tck, jtag_tms, jtag_tdi, jtag_trst_n}),
		.data_o({tck_sync, tms_sync, tdi_sync, trst_sync_n}),
		.clk(clk),
		.reset(reset)
	);
	assign tck_rising_edge = !last_tck && tck_sync;
	assign tck_falling_edge = last_tck && !tck_sync;
	assign update_ir = (state_ff == JTAG_UPDATE_IR) && tck_rising_edge;
	assign capture_dr = (state_ff == JTAG_CAPTURE_DR) && tck_rising_edge;
	assign shift_dr = (state_ff == JTAG_SHIFT_DR) && tck_rising_edge;
	assign update_dr = (state_ff == JTAG_UPDATE_DR) && tck_rising_edge;
	always @(posedge clk or posedge reset)
		if (reset) begin
			state_ff <= JTAG_RESET;
			jtag_tdo_r <= 1'b0;
			jtag_instruction <= {INSTRUCTION_WIDTH {1'sb0}};
			last_tck <= 1'b0;
		end
		else if (!trst_sync_n)
			state_ff <= JTAG_RESET;
		else begin
			if (state_ff == JTAG_RESET)
				jtag_instruction <= {INSTRUCTION_WIDTH {1'sb0}};
			last_tck <= tck_sync;
			if (tck_rising_edge) begin
				state_ff <= state_nxt;
				if (state_ff == JTAG_SHIFT_IR)
					jtag_instruction <= tdi_sync;
			end
			else if (tck_falling_edge)
				jtag_tdo_r <= (state_ff == JTAG_SHIFT_IR ? jtag_instruction[0] : data_shift_val);
		end
endmodule
