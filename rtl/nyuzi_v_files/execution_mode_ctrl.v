module execution_mode_ctrl (
	clk,
	reset,
	mode_request_valid,
	mode_request_from_adaptive,
	software_override_en,
	software_override_mode,
	debug_override_en,
	debug_override_mode,
	execution_mode_voted,
	execution_mode,
	mode_normal,
	mode_protected,
	mode_resilient
);
	input wire clk;
	input wire reset;
	input wire mode_request_valid;
	input wire [1:0] mode_request_from_adaptive;
	input wire software_override_en;
	input wire [1:0] software_override_mode;
	input wire debug_override_en;
	input wire [1:0] debug_override_mode;
	// TMR: hold the majority value, so a copy that was upset is corrected on the next clock.
	input wire [1:0] execution_mode_voted;
	output reg [1:0] execution_mode;
	output reg mode_normal;
	output reg mode_protected;
	output reg mode_resilient;
	localparam [1:0] MODE_NORMAL = 2'b00;
	localparam [1:0] MODE_PROTECTED = 2'b01;
	localparam [1:0] MODE_RESILIENT = 2'b10;
	reg [1:0] next_execution_mode;
	always @(*) begin
		next_execution_mode = execution_mode_voted;
		if (debug_override_en)
			next_execution_mode = debug_override_mode;
		else if (software_override_en)
			next_execution_mode = software_override_mode;
		else if (mode_request_valid)
			next_execution_mode = mode_request_from_adaptive;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			execution_mode <= MODE_NORMAL;
		else
			execution_mode <= next_execution_mode;
	always @(*) begin
		mode_normal = 1'b0;
		mode_protected = 1'b0;
		mode_resilient = 1'b0;
		case (execution_mode)
			MODE_NORMAL: mode_normal = 1'b1;
			MODE_PROTECTED: mode_protected = 1'b1;
			MODE_RESILIENT: mode_resilient = 1'b1;
			default: mode_normal = 1'b1;
		endcase
	end
endmodule
