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
module io_interconnect (
	clk,
	reset,
	ior_request_valid,
	ior_request,
	ii_ready,
	ii_response_valid,
	ii_response,
	io_write_en,
	io_read_en,
	io_address,
	io_write_data,
	io_read_data
);
	input clk;
	input reset;
	input [0:0] ior_request_valid;
	input wire [67:0] ior_request;
	output wire [0:0] ii_ready;
	output reg ii_response_valid;
	output reg [38:0] ii_response;
	output wire io_write_en;
	output wire io_read_en;
	output wire [31:0] io_address;
	output wire [31:0] io_write_data;
	input wire [31:0] io_read_data;
	wire [3:0] grant_idx;
	wire [0:0] grant_oh;
	reg request_sent;
	reg [3:0] request_core;
	reg [2:0] request_thread_idx;
	wire [67:0] grant_request;
	genvar request_idx;
	generate
		for (request_idx = 0; request_idx < 1; request_idx = request_idx + 1) begin : handshake_gen
			assign ii_ready[request_idx] = grant_oh[request_idx];
		end
	endgenerate
	genvar grant_idx_bit;
	localparam CORE_ID_WIDTH = 0;
	assign grant_oh[0] = ior_request_valid[0];
	assign grant_idx = 0;
	assign grant_request = ior_request[0+:68];
	assign io_write_en = |grant_oh && grant_request[67];
	assign io_read_en = |grant_oh && !grant_request[67];
	assign io_write_data = grant_request[31-:32];
	assign io_address = grant_request[63-:32];
	always @(posedge clk) begin
		ii_response[38-:4] <= request_core;
		ii_response[34-:3] <= request_thread_idx;
		ii_response[31-:32] <= io_read_data;
		if (|ior_request_valid) begin
			request_core <= grant_idx;
			request_thread_idx <= grant_request[66-:3];
		end
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			ii_response_valid <= 1'b0;
			request_sent <= 1'b0;
		end
		else begin
			request_sent <= |ior_request_valid;
			ii_response_valid <= request_sent;
		end
endmodule
