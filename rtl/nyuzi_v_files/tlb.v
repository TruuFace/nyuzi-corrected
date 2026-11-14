/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module tlb (
	clk,
	reset,
	lookup_en,
	update_en,
	invalidate_en,
	invalidate_all_en,
	request_vpage_idx,
	request_asid,
	update_ppage_idx,
	update_present,
	update_exe_writable,
	update_supervisor,
	update_global,
	lookup_ppage_idx,
	lookup_hit,
	lookup_present,
	lookup_exe_writable,
	lookup_supervisor
);
	parameter NUM_ENTRIES = 64;
	parameter NUM_WAYS = 4;
	input clk;
	input reset;
	input lookup_en;
	input update_en;
	input invalidate_en;
	input invalidate_all_en;
	localparam PAGE_SIZE = 'h1000;
	localparam PAGE_NUM_BITS = 32 - $clog2('h1000);
	input wire [PAGE_NUM_BITS - 1:0] request_vpage_idx;
	localparam ASID_WIDTH = 8;
	input [7:0] request_asid;
	input wire [PAGE_NUM_BITS - 1:0] update_ppage_idx;
	input update_present;
	input update_exe_writable;
	input update_supervisor;
	input update_global;
	output reg [PAGE_NUM_BITS - 1:0] lookup_ppage_idx;
	output wire lookup_hit;
	output reg lookup_present;
	output reg lookup_exe_writable;
	output reg lookup_supervisor;
	localparam NUM_SETS = NUM_ENTRIES / NUM_WAYS;
	localparam SET_INDEX_WIDTH = $clog2(NUM_SETS);
	localparam WAY_INDEX_WIDTH = $clog2(NUM_WAYS);
	wire [NUM_WAYS - 1:0] way_hit_oh;
	wire [PAGE_NUM_BITS - 1:0] way_ppage_idx [0:NUM_WAYS - 1];
	wire way_present [0:NUM_WAYS - 1];
	wire way_exe_writable [0:NUM_WAYS - 1];
	wire way_supervisor [0:NUM_WAYS - 1];
	reg [PAGE_NUM_BITS - 1:0] request_vpage_idx_latched;
	reg [PAGE_NUM_BITS - 1:0] update_ppage_idx_latched;
	wire [SET_INDEX_WIDTH - 1:0] request_set_idx;
	wire [SET_INDEX_WIDTH - 1:0] update_set_idx;
	reg update_en_latched;
	wire update_valid;
	reg invalidate_en_latched;
	wire tlb_read_en;
	reg [NUM_WAYS - 1:0] way_update_oh;
	reg [NUM_WAYS - 1:0] next_way_oh;
	reg update_present_latched;
	reg update_exe_writable_latched;
	reg update_supervisor_latched;
	reg update_global_latched;
	reg [7:0] request_asid_latched;
	assign request_set_idx = request_vpage_idx[SET_INDEX_WIDTH - 1:0];
	assign update_set_idx = request_vpage_idx_latched[SET_INDEX_WIDTH - 1:0];
	assign tlb_read_en = (lookup_en || update_en) || invalidate_en;
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < NUM_WAYS; way_idx = way_idx + 1) begin : way_gen
			wire [PAGE_NUM_BITS - 1:0] way_vpage_idx;
			reg way_valid;
			reg [NUM_SETS - 1:0] entry_valid;
			wire [7:0] way_asid;
			wire way_global;
			sram_1r1w #(
				.SIZE(NUM_SETS),
				.DATA_WIDTH(((PAGE_NUM_BITS * 2) + 4) + ASID_WIDTH),
				._sv2v_width_READ_DURING_WRITE(64),
				.READ_DURING_WRITE("NEW_DATA")
			) tlb_paddr_sram(
				.read_en(tlb_read_en),
				.read_addr(request_set_idx),
				.read_data({way_vpage_idx, way_asid, way_ppage_idx[way_idx], way_present[way_idx], way_exe_writable[way_idx], way_supervisor[way_idx], way_global}),
				.write_en(way_update_oh[way_idx]),
				.write_addr(update_set_idx),
				.write_data({request_vpage_idx_latched, request_asid_latched, update_ppage_idx_latched, update_present_latched, update_exe_writable_latched, update_supervisor_latched, update_global_latched}),
				.clk(clk)
			);
			always @(posedge clk or posedge reset)
				if (reset)
					entry_valid <= {NUM_SETS {1'sb0}};
				else if (invalidate_all_en)
					entry_valid <= {NUM_SETS {1'sb0}};
				else if (way_update_oh[way_idx])
					entry_valid[update_set_idx] <= update_valid;
			always @(posedge clk)
				if (!tlb_read_en)
					way_valid <= 0;
				else if (way_update_oh[way_idx] && (update_set_idx == request_set_idx))
					way_valid <= update_valid;
				else
					way_valid <= entry_valid[request_set_idx];
			assign way_hit_oh[way_idx] = (way_valid && (way_vpage_idx == request_vpage_idx_latched)) && (((way_asid == request_asid_latched) || way_global) || (update_en_latched && update_global_latched));
		end
	endgenerate
	always @(posedge clk) begin
		update_ppage_idx_latched <= update_ppage_idx;
		update_present_latched <= update_present;
		update_exe_writable_latched <= update_exe_writable;
		update_supervisor_latched <= update_supervisor;
		update_global_latched <= update_global;
		request_asid_latched <= request_asid;
		request_vpage_idx_latched <= request_vpage_idx;
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			invalidate_en_latched <= 1'b0;
			update_en_latched <= 1'b0;
		end
		else begin
			update_en_latched <= update_en;
			invalidate_en_latched <= invalidate_en;
		end
	assign lookup_hit = |way_hit_oh;
	always @(*) begin
		lookup_ppage_idx = 0;
		lookup_present = 0;
		lookup_exe_writable = 0;
		lookup_supervisor = 0;
		begin : sv2v_autoblock_27
			reg signed [31:0] way;
			for (way = 0; way < NUM_WAYS; way = way + 1)
				if (way_hit_oh[way]) begin
					lookup_ppage_idx = lookup_ppage_idx | way_ppage_idx[way];
					lookup_present = lookup_present | way_present[way];
					lookup_exe_writable = lookup_exe_writable | way_exe_writable[way];
					lookup_supervisor = lookup_supervisor | way_supervisor[way];
				end
		end
	end
	always @(*)
		if (update_en_latched || invalidate_en_latched) begin
			if (lookup_hit)
				way_update_oh = way_hit_oh;
			else
				way_update_oh = next_way_oh;
		end
		else
			way_update_oh = {NUM_WAYS {1'sb0}};
	assign update_valid = update_en_latched;
	function automatic signed [NUM_WAYS - 1:0] sv2v_cast_D9B9F_signed;
		input reg signed [NUM_WAYS - 1:0] inp;
		sv2v_cast_D9B9F_signed = inp;
	endfunction
	always @(posedge clk or posedge reset)
		if (reset)
			next_way_oh <= sv2v_cast_D9B9F_signed(1);
		else if (update_en)
			next_way_oh <= {next_way_oh[NUM_WAYS - 2:0], next_way_oh[NUM_WAYS - 1]};
endmodule
