/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module idx_to_oh (
	one_hot,
	index
);
	parameter NUM_SIGNALS = 4;
	parameter _sv2v_width_DIRECTION = 32;
	parameter [_sv2v_width_DIRECTION - 1:0] DIRECTION = "LSB0";
	parameter INDEX_WIDTH = $clog2(NUM_SIGNALS);
	output reg [NUM_SIGNALS - 1:0] one_hot;
	input [INDEX_WIDTH - 1:0] index;
	function automatic [31:0] sv2v_cast_32;
		input reg [31:0] inp;
		sv2v_cast_32 = inp;
	endfunction
	always @(*) begin : convert
		one_hot = 0;
		if (DIRECTION == "LSB0")
			one_hot[index] = 1'b1;
		else
			one_hot[(NUM_SIGNALS - sv2v_cast_32(index)) - 1] = 1'b1;
	end
endmodule
