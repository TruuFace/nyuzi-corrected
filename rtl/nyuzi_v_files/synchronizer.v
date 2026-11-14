module synchronizer (
	clk,
	reset,
	data_o,
	data_i
);
	parameter WIDTH = 1;
	parameter RESET_STATE = 0;
	input clk;
	input reset;
	output reg [WIDTH - 1:0] data_o;
	input [WIDTH - 1:0] data_i;
	reg [WIDTH - 1:0] sync0;
	reg [WIDTH - 1:0] sync1;
	function automatic signed [WIDTH - 1:0] sv2v_cast_2E786_signed;
		input reg signed [WIDTH - 1:0] inp;
		sv2v_cast_2E786_signed = inp;
	endfunction
	always @(posedge clk or posedge reset)
		if (reset) begin
			sync0 <= sv2v_cast_2E786_signed(RESET_STATE);
			sync1 <= sv2v_cast_2E786_signed(RESET_STATE);
			data_o <= sv2v_cast_2E786_signed(RESET_STATE);
		end
		else begin
			sync0 <= data_i;
			sync1 <= sync0;
			data_o <= sync1;
		end
endmodule
