/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off WIDTHEXPAND */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache_tag_stage (
	clk,
	reset,
	mode_resilient,
	l2a_request_valid,
	l2a_request,
	l2a_data_from_memory,
	l2a_l2_fill,
	l2a_restarted_flush,
	l2a_walk,
	l2a_walk_way,
	l2t_walk,
	l2t_walk_way,
	l2r_update_dirty_en,
	l2r_update_dirty_set,
	l2r_update_dirty_value,
	l2r_update_tag_en,
	l2r_update_tag_set,
	l2r_update_tag_valid,
	l2r_update_tag_value,
	l2r_update_lru_en,
	l2r_update_lru_hit_way,
	l2t_request_valid,
	l2t_request,
	l2t_valid,
	l2t_tag,
	l2t_dirty,
	l2t_l2_fill,
	l2t_fill_way,
	l2t_data_from_memory,
	l2t_restarted_flush,
	l2t_init_busy
);
	input clk;
	input reset;
	input wire mode_resilient;
	input l2a_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [612:0] l2a_request;
	input wire [255:0] l2a_data_from_memory;
	input l2a_l2_fill;
	input l2a_restarted_flush;
	input l2a_walk;
	input [1:0] l2a_walk_way;
	output reg l2t_walk;
	output reg [1:0] l2t_walk_way;
	input [3:0] l2r_update_dirty_en;
	input wire [6:0] l2r_update_dirty_set;
	input l2r_update_dirty_value;
	input [3:0] l2r_update_tag_en;
	input wire [6:0] l2r_update_tag_set;
	input l2r_update_tag_valid;
	input wire [18:0] l2r_update_tag_value;
	input l2r_update_lru_en;
	input wire [1:0] l2r_update_lru_hit_way;
	output reg l2t_request_valid;
	output reg [612:0] l2t_request;
	output wire [0:3] l2t_valid;
	output wire [75:0] l2t_tag;
	output wire [0:3] l2t_dirty;
	output reg l2t_l2_fill;
	output wire [1:0] l2t_fill_way;
	output reg [255:0] l2t_data_from_memory;
	output reg l2t_restarted_flush;
	output wire l2t_init_busy;
	// FIX K4: walk all 128 sets (was 64: ctr[6] ended the walk, set = ctr[5:0]).
	localparam VALID_RESET_BITS = 8;
	reg [7:0] valid_reset_ctr;
	wire valid_reset_active;
	wire [6:0] valid_reset_set;
	assign valid_reset_active = ~valid_reset_ctr[7];
	assign valid_reset_set = valid_reset_ctr[6:0];
	// FIX B1: tell the arbiter the L2 is still initializing so it does not ack requests it would drop.
	assign l2t_init_busy = valid_reset_active;
	always @(posedge clk or posedge reset)
		if (reset)
			valid_reset_ctr <= {8 {1'sb0}};
		else if (valid_reset_active)
			valid_reset_ctr <= valid_reset_ctr + 1'b1;
	wire l2a_request_valid_gated;
	assign l2a_request_valid_gated = (l2a_request_valid && !valid_reset_active);
	// FIX K3: the tag, valid, dirty and data arrays are 4-way, but the LRU was built for 2 ways
	// with a 1-bit fill_way, so fills only ever used ways 0 and 1 (half the L2 was dead).
	cache_lru #(
		.NUM_SETS(128),
		.NUM_WAYS(4)
	) cache_lru(
		.fill_en(l2a_l2_fill),
		.fill_set(l2a_request[582-:7]),
		.fill_way(l2t_fill_way),
		.access_en(l2a_request_valid_gated),
		.access_set(l2a_request[582-:7]),
		.update_en(l2r_update_lru_en),
		.update_way(l2r_update_lru_hit_way),
		.clk(clk),
		.reset(reset)
	);
	genvar way_idx;
	generate
		for (way_idx = 0; way_idx < 4; way_idx = way_idx + 1) begin : way_tags_gen
			sram_1r1w #(
				.DATA_WIDTH(19),
				.SIZE(128),
				._sv2v_width_READ_DURING_WRITE(64),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_tags(
				.read_en(l2a_request_valid_gated),
				.read_addr(l2a_request[582-:7]),
				.read_data(l2t_tag[(3 - way_idx) * 19+:19]),
				.write_en(l2r_update_tag_en[way_idx]),
				.write_addr(l2r_update_tag_set),
				.write_data(l2r_update_tag_value),
				.clk(clk)
			);
			sram_1r1w #(
				.DATA_WIDTH(1),
				.SIZE(128),
				._sv2v_width_READ_DURING_WRITE(64),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_dirty_flags(
				.read_en(l2a_request_valid_gated),
				.read_addr(l2a_request[582-:7]),
				.read_data(l2t_dirty[way_idx]),
				.write_en(l2r_update_dirty_en[way_idx]),
				.write_addr(l2r_update_dirty_set),
				.write_data(l2r_update_dirty_value),
				.clk(clk)
			);
			wire valid_write_en;
			wire [6:0] valid_write_addr;
			wire valid_write_data;
			wire valid_read_data;
			assign valid_write_en = (valid_reset_active ? 1'b1 : l2r_update_tag_en[way_idx]);
			assign valid_write_addr = (valid_reset_active ? valid_reset_set : l2r_update_tag_set);
			assign valid_write_data = (valid_reset_active ? 1'b0 : l2r_update_tag_valid);
			sram_1r1w #(
				.DATA_WIDTH(1),
				.SIZE(128),
				._sv2v_width_READ_DURING_WRITE(64),
				.READ_DURING_WRITE("NEW_DATA")
			) sram_valid(
				.read_en(l2a_request_valid_gated),
				.read_addr(l2a_request[582-:7]),
				.read_data(valid_read_data),
				.write_en(valid_write_en),
				.write_addr(valid_write_addr),
				.write_data(valid_write_data),
				.clk(clk)
			);
			// FIX L2V: sram_valid already registers its output in the same cycle as l2t_request.
			// Registering it again made l2t_valid describe the previous lookup, so a line that had
			// just been filled looked invalid (and vice versa). Same-cycle updates are covered by
			// the NEW_DATA bypass in sram_1r1w.
			assign l2t_valid[way_idx] = valid_read_data;
		end
	endgenerate
	always @(posedge clk) begin
		l2t_data_from_memory <= l2a_data_from_memory;
		l2t_request <= l2a_request;
		l2t_l2_fill <= l2a_l2_fill;
		l2t_restarted_flush <= l2a_restarted_flush;
		l2t_walk <= l2a_walk;
		l2t_walk_way <= l2a_walk_way;
	end
	always @(posedge clk or posedge reset)
		if (reset)
			l2t_request_valid <= 0;
		else
			l2t_request_valid <= l2a_request_valid_gated;
endmodule
