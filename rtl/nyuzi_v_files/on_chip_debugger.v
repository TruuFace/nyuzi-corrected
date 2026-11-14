/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module on_chip_debugger (
	clk,
	reset,
	jtag_tck,
	jtag_trst_n,
	jtag_tdi,
	jtag_tms,
	jtag_tdo,
	ocd_halt,
	ocd_thread,
	ocd_core,
	ocd_inject_inst,
	ocd_inject_en,
	ocd_data_from_host,
	ocd_data_update,
	data_to_host,
	injected_complete,
	injected_rollback
);
	input clk;
	input reset;
	input wire jtag_tck;
	input wire jtag_trst_n;
	input wire jtag_tdi;
	input wire jtag_tms;
	output wire jtag_tdo;
	output wire ocd_halt;
	output wire [2:0] ocd_thread;
	output wire [3:0] ocd_core;
	output reg [31:0] ocd_inject_inst;
	output wire ocd_inject_en;
	output wire [31:0] ocd_data_from_host;
	output wire ocd_data_update;
	input wire [31:0] data_to_host;
	input injected_complete;
	input injected_rollback;
	function automatic [15:0] sv2v_cast_16;
		input reg [15:0] inp;
		sv2v_cast_16 = inp;
	endfunction
	localparam JTAG_IDCODE = {4'sd4, sv2v_cast_16('hd20d), 11'b11111111101, 1'b1};
	wire data_shift_val;
	reg [31:0] data_shift_reg;
	reg [7:0] control;
	reg [1:0] machine_inst_status;
	wire capture_dr;
	wire [3:0] jtag_instruction;
	wire shift_dr;
	wire update_dr;
	wire update_ir;
	assign ocd_halt = control[0];
	assign ocd_thread = control[3-:3];
	assign ocd_core = control[7-:4];
	jtag_tap_controller #(.INSTRUCTION_WIDTH(4)) jtag_tap_controller(
		.jtag_tck(jtag_tck),
		.jtag_trst_n(jtag_trst_n),
		.jtag_tdi(jtag_tdi),
		.jtag_tms(jtag_tms),
		.jtag_tdo(jtag_tdo),
		.clk(clk),
		.reset(reset),
		.data_shift_val(data_shift_val),
		.capture_dr(capture_dr),
		.shift_dr(shift_dr),
		.update_dr(update_dr),
		.jtag_instruction(jtag_instruction),
		.update_ir(update_ir)
	);
	assign data_shift_val = data_shift_reg[0];
	localparam [3:0] INST_INJECT_INST = 4'd4;
	assign ocd_inject_en = update_dr && (jtag_instruction == INST_INJECT_INST);
	localparam [3:0] INST_CONTROL = 4'd3;
	localparam [1:0] ISSUED = 2'd1;
	localparam [1:0] READY = 2'd0;
	localparam [1:0] ROLLED_BACK = 2'd2;
	function automatic [7:0] sv2v_cast_8;
		input reg [7:0] inp;
		sv2v_cast_8 = inp;
	endfunction
	always @(posedge clk or posedge reset)
		if (reset) begin
			control <= {8 {1'sb0}};
			machine_inst_status <= READY;
		end
		else begin
			if (update_dr && (jtag_instruction == INST_CONTROL))
				control <= sv2v_cast_8(data_shift_reg);
			if (injected_rollback)
				machine_inst_status <= ROLLED_BACK;
			else if (injected_complete)
				machine_inst_status <= READY;
			else if (update_dr && (jtag_instruction == INST_INJECT_INST))
				machine_inst_status <= ISSUED;
		end
	assign ocd_data_from_host = data_shift_reg;
	localparam [3:0] INST_TRANSFER_DATA = 4'd5;
	assign ocd_data_update = update_dr && (jtag_instruction == INST_TRANSFER_DATA);
	localparam [3:0] INST_BYPASS = 4'd15;
	localparam [3:0] INST_IDCODE = 4'd0;
	localparam [3:0] INST_STATUS = 4'd6;
	function automatic [31:0] sv2v_cast_32;
		input reg [31:0] inp;
		sv2v_cast_32 = inp;
	endfunction
	always @(posedge clk)
		if (capture_dr)
			case (jtag_instruction)
				INST_IDCODE: data_shift_reg <= JTAG_IDCODE;
				INST_CONTROL: data_shift_reg <= sv2v_cast_32(control);
				INST_TRANSFER_DATA: data_shift_reg <= data_to_host;
				INST_STATUS: data_shift_reg <= sv2v_cast_32(machine_inst_status);
				default: data_shift_reg <= {32 {1'sb0}};
			endcase
		else if (shift_dr)
			case (jtag_instruction)
				INST_BYPASS: data_shift_reg <= sv2v_cast_32(jtag_tdi);
				INST_CONTROL: data_shift_reg <= sv2v_cast_32({jtag_tdi, data_shift_reg[7:1]});
				INST_STATUS: data_shift_reg <= sv2v_cast_32({jtag_tdi, data_shift_reg[1:1]});
				default: data_shift_reg <= sv2v_cast_32({jtag_tdi, data_shift_reg[31:1]});
			endcase
		else if (update_dr)
			if (jtag_instruction == INST_INJECT_INST)
				ocd_inject_inst <= data_shift_reg;
endmodule
