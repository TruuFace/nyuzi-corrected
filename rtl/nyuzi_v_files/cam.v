module cam (
	clk,
	reset,
	lookup_key,
	lookup_idx,
	lookup_hit,
	update_en,
	update_key,
	update_idx,
	update_valid
);
	parameter NUM_ENTRIES = 2;
	parameter KEY_WIDTH = 32;
	parameter INDEX_WIDTH = $clog2(NUM_ENTRIES);
	input clk;
	input reset;
	input [KEY_WIDTH - 1:0] lookup_key;
	output wire [INDEX_WIDTH - 1:0] lookup_idx;
	output wire lookup_hit;
	input update_en;
	input [KEY_WIDTH - 1:0] update_key;
	input [INDEX_WIDTH - 1:0] update_idx;
	input update_valid;
	reg [KEY_WIDTH - 1:0] lookup_table [0:NUM_ENTRIES - 1];
	reg [NUM_ENTRIES - 1:0] entry_valid;
	wire [NUM_ENTRIES - 1:0] hit_oh;
	genvar test_index;
	generate
		for (test_index = 0; test_index < NUM_ENTRIES; test_index = test_index + 1) begin : lookup_gen
			assign hit_oh[test_index] = entry_valid[test_index] && (lookup_table[test_index] == lookup_key);
		end
	endgenerate
	assign lookup_hit = |hit_oh;
	oh_to_idx #(.NUM_SIGNALS(NUM_ENTRIES)) oh_to_idx_hit(
		.one_hot(hit_oh),
		.index(lookup_idx)
	);
	always @(posedge clk or posedge reset)
		if (reset) begin : sv2v_autoblock_3
			reg signed [31:0] i;
			for (i = 0; i < NUM_ENTRIES; i = i + 1)
				entry_valid[i] <= 1'b0;
		end
		else if (update_en)
			entry_valid[update_idx] <= update_valid;
	always @(posedge clk)
		if (update_en)
			lookup_table[update_idx] <= update_key;
endmodule
