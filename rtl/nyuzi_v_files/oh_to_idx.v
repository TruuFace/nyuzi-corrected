/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module oh_to_idx (
	one_hot,
	index
);
	parameter NUM_SIGNALS = 4;
	parameter _sv2v_width_DIRECTION = 32;
	parameter [_sv2v_width_DIRECTION - 1:0] DIRECTION = "LSB0";
	parameter INDEX_WIDTH = $clog2(NUM_SIGNALS);
	input [NUM_SIGNALS - 1:0] one_hot;
	output reg [INDEX_WIDTH - 1:0] index;
	function automatic signed [INDEX_WIDTH - 1:0] sv2v_cast_D6A5A_signed;
		input reg signed [INDEX_WIDTH - 1:0] inp;
		sv2v_cast_D6A5A_signed = inp;
	endfunction
	always @(*) begin : convert
		index = 0;
		begin : sv2v_autoblock_18
			reg signed [31:0] oh_index;
			for (oh_index = 0; oh_index < NUM_SIGNALS; oh_index = oh_index + 1)
				if (one_hot[oh_index])
					if (DIRECTION == "LSB0")
						index = index | oh_index[INDEX_WIDTH - 1:0];
					else
						index = index | sv2v_cast_D6A5A_signed((NUM_SIGNALS - oh_index) - 1);
		end
	end
endmodule
