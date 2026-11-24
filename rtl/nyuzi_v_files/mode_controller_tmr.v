// Adaptive mode controller with triple modular redundancy.
//
// Three copies of adaptive_mode_manager (the window decision logic and its healthy-window
// counter) and three copies of execution_mode_ctrl (the mode register) run in lockstep.
// Their outputs and their state are majority-voted. Each copy computes its next state from
// the voted state, so a copy whose flip-flops are upset is corrected on the next clock and
// one upset can never change the mode the core sees.
//
// Not triplicated: the window statistics counters in nyuzi.v that feed all three copies.
// An upset there changes the counts of one window, not the mode logic itself.
module mode_controller_tmr (
	clk,
	reset,
	stats_window_valid,
	window_access_count,
	window_hit_count,
	window_miss_count,
	window_corrected_error_count,
	window_uncorrectable_error_count,
	probe_window_valid,
	probe_window_access_count,
	probe_window_hit_count,
	probe_window_corrected_error_count,
	probe_window_uncorrectable_error_count,
	software_override_en,
	software_override_mode,
	debug_override_en,
	debug_override_mode,
	mode_request_valid,
	mode_request_from_adaptive,
	execution_mode,
	mode_normal,
	mode_protected,
	mode_resilient,
	tmr_mismatch
);
	input wire clk;
	input wire reset;
	input wire stats_window_valid;
	input wire [31:0] window_access_count;
	input wire [31:0] window_hit_count;
	input wire [31:0] window_miss_count;
	input wire [31:0] window_corrected_error_count;
	input wire [31:0] window_uncorrectable_error_count;
	input wire probe_window_valid;
	input wire [31:0] probe_window_access_count;
	input wire [31:0] probe_window_hit_count;
	input wire [31:0] probe_window_corrected_error_count;
	input wire [31:0] probe_window_uncorrectable_error_count;
	input wire software_override_en;
	input wire [1:0] software_override_mode;
	input wire debug_override_en;
	input wire [1:0] debug_override_mode;
	output wire mode_request_valid;
	output wire [1:0] mode_request_from_adaptive;
	output wire [1:0] execution_mode;
	output reg mode_normal;
	output reg mode_protected;
	output reg mode_resilient;
	output wire tmr_mismatch;   // any copy disagrees with the others (for debug or a status bit)

	localparam [1:0] MODE_NORMAL = 2'b00;
	localparam [1:0] MODE_PROTECTED = 2'b01;
	localparam [1:0] MODE_RESILIENT = 2'b10;

	// Per-copy outputs
	wire req_valid_0, req_valid_1, req_valid_2;
	wire [1:0] req_mode_0, req_mode_1, req_mode_2;
	wire [2:0] healthy_0, healthy_1, healthy_2;
	wire [1:0] mode_0, mode_1, mode_2;

	// Bitwise majority voters
	wire [2:0] healthy_voted = (healthy_0 & healthy_1) | (healthy_1 & healthy_2) | (healthy_0 & healthy_2);
	assign mode_request_valid = (req_valid_0 & req_valid_1) | (req_valid_1 & req_valid_2) | (req_valid_0 & req_valid_2);
	assign mode_request_from_adaptive = (req_mode_0 & req_mode_1) | (req_mode_1 & req_mode_2) | (req_mode_0 & req_mode_2);
	assign execution_mode = (mode_0 & mode_1) | (mode_1 & mode_2) | (mode_0 & mode_2);

	assign tmr_mismatch = (mode_0 != mode_1) || (mode_1 != mode_2)
		|| (healthy_0 != healthy_1) || (healthy_1 != healthy_2)
		|| (req_valid_0 != req_valid_1) || (req_valid_1 != req_valid_2)
		|| (req_mode_0 != req_mode_1) || (req_mode_1 != req_mode_2);

	// One-hot mode flags decoded from the voted mode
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

	adaptive_mode_manager amm0(
		.clk(clk), .reset(reset),
		.stats_window_valid(stats_window_valid),
		.window_access_count(window_access_count),
		.window_hit_count(window_hit_count),
		.window_miss_count(window_miss_count),
		.window_corrected_error_count(window_corrected_error_count),
		.window_uncorrectable_error_count(window_uncorrectable_error_count),
		.probe_window_valid(probe_window_valid),
		.probe_window_access_count(probe_window_access_count),
		.probe_window_hit_count(probe_window_hit_count),
		.probe_window_corrected_error_count(probe_window_corrected_error_count),
		.probe_window_uncorrectable_error_count(probe_window_uncorrectable_error_count),
		.execution_mode(execution_mode),
		.healthy_window_count_voted(healthy_voted),
		.healthy_window_count_out(healthy_0),
		.mode_change_request(req_valid_0),
		.requested_mode(req_mode_0));
	adaptive_mode_manager amm1(
		.clk(clk), .reset(reset),
		.stats_window_valid(stats_window_valid),
		.window_access_count(window_access_count),
		.window_hit_count(window_hit_count),
		.window_miss_count(window_miss_count),
		.window_corrected_error_count(window_corrected_error_count),
		.window_uncorrectable_error_count(window_uncorrectable_error_count),
		.probe_window_valid(probe_window_valid),
		.probe_window_access_count(probe_window_access_count),
		.probe_window_hit_count(probe_window_hit_count),
		.probe_window_corrected_error_count(probe_window_corrected_error_count),
		.probe_window_uncorrectable_error_count(probe_window_uncorrectable_error_count),
		.execution_mode(execution_mode),
		.healthy_window_count_voted(healthy_voted),
		.healthy_window_count_out(healthy_1),
		.mode_change_request(req_valid_1),
		.requested_mode(req_mode_1));
	adaptive_mode_manager amm2(
		.clk(clk), .reset(reset),
		.stats_window_valid(stats_window_valid),
		.window_access_count(window_access_count),
		.window_hit_count(window_hit_count),
		.window_miss_count(window_miss_count),
		.window_corrected_error_count(window_corrected_error_count),
		.window_uncorrectable_error_count(window_uncorrectable_error_count),
		.probe_window_valid(probe_window_valid),
		.probe_window_access_count(probe_window_access_count),
		.probe_window_hit_count(probe_window_hit_count),
		.probe_window_corrected_error_count(probe_window_corrected_error_count),
		.probe_window_uncorrectable_error_count(probe_window_uncorrectable_error_count),
		.execution_mode(execution_mode),
		.healthy_window_count_voted(healthy_voted),
		.healthy_window_count_out(healthy_2),
		.mode_change_request(req_valid_2),
		.requested_mode(req_mode_2));

	execution_mode_ctrl emc0(
		.clk(clk), .reset(reset),
		.mode_request_valid(mode_request_valid),
		.mode_request_from_adaptive(mode_request_from_adaptive),
		.software_override_en(software_override_en),
		.software_override_mode(software_override_mode),
		.debug_override_en(debug_override_en),
		.debug_override_mode(debug_override_mode),
		.execution_mode_voted(execution_mode),
		.execution_mode(mode_0),
		.mode_normal(), .mode_protected(), .mode_resilient());
	execution_mode_ctrl emc1(
		.clk(clk), .reset(reset),
		.mode_request_valid(mode_request_valid),
		.mode_request_from_adaptive(mode_request_from_adaptive),
		.software_override_en(software_override_en),
		.software_override_mode(software_override_mode),
		.debug_override_en(debug_override_en),
		.debug_override_mode(debug_override_mode),
		.execution_mode_voted(execution_mode),
		.execution_mode(mode_1),
		.mode_normal(), .mode_protected(), .mode_resilient());
	execution_mode_ctrl emc2(
		.clk(clk), .reset(reset),
		.mode_request_valid(mode_request_valid),
		.mode_request_from_adaptive(mode_request_from_adaptive),
		.software_override_en(software_override_en),
		.software_override_mode(software_override_mode),
		.debug_override_en(debug_override_en),
		.debug_override_mode(debug_override_mode),
		.execution_mode_voted(execution_mode),
		.execution_mode(mode_2),
		.mode_normal(), .mode_protected(), .mode_resilient());
endmodule
