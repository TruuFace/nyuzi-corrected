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
`default_nettype none
module sram_1r1w_macro (
	clk,
	read_en,
	read_addr,
	read_data,
	write_en,
	write_addr,
	write_data
);
	parameter DATA_WIDTH = 32;
	parameter SIZE = 1024;
	parameter _sv2v_width_READ_DURING_WRITE = 64;
	parameter [_sv2v_width_READ_DURING_WRITE - 1:0] READ_DURING_WRITE = "NEW_DATA";
	parameter ADDR_WIDTH = $clog2(SIZE);
	input clk;
	input read_en;
	input [ADDR_WIDTH - 1:0] read_addr;
	output wire [DATA_WIDTH - 1:0] read_data;
	input write_en;
	input [ADDR_WIDTH - 1:0] write_addr;
	input [DATA_WIDTH - 1:0] write_data;
	localparam NUM_MACROS = (DATA_WIDTH + 31) / 32;
	localparam PAD_WIDTH = NUM_MACROS * 32;
	wire [PAD_WIDTH - 1:0] write_data_pad = {{PAD_WIDTH - DATA_WIDTH {1'b0}}, write_data};
	wire [PAD_WIDTH - 1:0] do_raw;
	wire en = write_en | read_en;
	wire rwb = ~write_en;
	wire [9:0] addr_w = (ADDR_WIDTH >= 10 ? write_addr[9:0] : {{10 - ADDR_WIDTH {1'b0}}, write_addr});
	wire [9:0] addr_r = (ADDR_WIDTH >= 10 ? read_addr[9:0] : {{10 - ADDR_WIDTH {1'b0}}, read_addr});
	wire [9:0] addr = (write_en ? addr_w : addr_r);
	genvar i;
	generate
		for (i = 0; i < NUM_MACROS; i = i + 1) begin : banks
			(* keep = "true", dont_touch = "true" *) CF_SRAM_1024x32 macro(
				.CLKin(clk),
				.EN(en),
				.R_WB(rwb),
				.AD(addr),
				.BEN(32'hffffffff),
				.DI(write_data_pad[i * 32+:32]),
				.DO(do_raw[i * 32+:32]),
				.TM(1'b0),
				.SM(1'b0),
				.WLBI(1'b0),
				.WLOFF(1'b0),
				.ScanInCC(1'b0),
				.ScanInDL(1'b0),
				.ScanInDR(1'b0),
				.vpwrac(1'b0),
				.vpwrpc(1'b0)
			);
		end
	endgenerate
	reg pass_thru_en;
	reg [DATA_WIDTH - 1:0] pass_thru_data;
	reg [DATA_WIDTH - 1:0] raw_data;
	always @(posedge clk) begin
		pass_thru_en <= (write_en & read_en) & (read_addr == write_addr);
		pass_thru_data <= write_data;
		if (read_en)
			raw_data <= do_raw[DATA_WIDTH - 1:0];
	end
	assign read_data = ((READ_DURING_WRITE == "NEW_DATA") && pass_thru_en ? pass_thru_data : raw_data);
endmodule
`default_nettype wire
