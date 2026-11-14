/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDSIGNAL */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module cache_lru (
	clk,
	reset,
	fill_en,
	fill_set,
	fill_way,
	access_en,
	access_set,
	update_en,
	update_way
);
	parameter NUM_SETS = 1;
	parameter NUM_WAYS = 4;
	parameter SET_INDEX_WIDTH = $clog2(NUM_SETS);
	parameter WAY_INDEX_WIDTH = $clog2(NUM_WAYS);
	input clk;
	input reset;
	input fill_en;
	input [SET_INDEX_WIDTH - 1:0] fill_set;
	output reg [WAY_INDEX_WIDTH - 1:0] fill_way;
	input access_en;
	input [SET_INDEX_WIDTH - 1:0] access_set;
	input update_en;
	input [WAY_INDEX_WIDTH - 1:0] update_way;
	localparam LRU_FLAG_BITS = (NUM_WAYS == 1 ? 1 : (NUM_WAYS == 2 ? 1 : (NUM_WAYS == 4 ? 3 : 7)));
	wire [LRU_FLAG_BITS - 1:0] lru_flags;
	wire update_lru_en;
	reg [SET_INDEX_WIDTH - 1:0] update_set;
	reg [LRU_FLAG_BITS - 1:0] update_flags;
	wire [SET_INDEX_WIDTH - 1:0] read_set;
	wire read_en;
	reg was_fill;
	wire [WAY_INDEX_WIDTH - 1:0] new_mru;
	assign read_en = access_en || fill_en;
	assign read_set = (fill_en ? fill_set : access_set);
	assign new_mru = (was_fill ? fill_way : update_way);
	assign update_lru_en = was_fill || update_en;
	sram_1r1w #(
		.DATA_WIDTH(LRU_FLAG_BITS),
		.SIZE(NUM_SETS),
		._sv2v_width_READ_DURING_WRITE(64),
		.READ_DURING_WRITE("NEW_DATA")
	) lru_data(
		.read_en(read_en),
		.read_addr(read_set),
		.read_data(lru_flags),
		.write_en(update_lru_en),
		.write_addr(update_set),
		.write_data(update_flags),
		.clk(clk)
	);
	generate
		case (NUM_WAYS)
			1: begin
				wire [32:1] sv2v_tmp_F0462;
				assign sv2v_tmp_F0462 = 0;
				always @(*) fill_way = sv2v_tmp_F0462;
				wire [32:1] sv2v_tmp_C170E;
				assign sv2v_tmp_C170E = 0;
				always @(*) update_flags = sv2v_tmp_C170E;
			end
			2: begin
				wire [1:1] sv2v_tmp_974DF;
				assign sv2v_tmp_974DF = !lru_flags[0];
				always @(*) fill_way = sv2v_tmp_974DF;
				wire [1:1] sv2v_tmp_F2D00;
				assign sv2v_tmp_F2D00 = !new_mru;
				always @(*) update_flags[0] = sv2v_tmp_F2D00;
			end
			4: begin
				always @(*)
					casez (lru_flags)
						3'b00z: fill_way = 0;
						3'b10z: fill_way = 1;
						3'b?10: fill_way = 2;
						3'b?11: fill_way = 3;
						default: fill_way = {WAY_INDEX_WIDTH {1'sb0}};
					endcase
				always @(*)
					case (new_mru)
						2'd0: update_flags = {2'b11, lru_flags[0]};
						2'd1: update_flags = {2'b01, lru_flags[0]};
						2'd2: update_flags = {lru_flags[2], 2'b01};
						2'd3: update_flags = {lru_flags[2], 2'b00};
						default: update_flags = {LRU_FLAG_BITS {1'sb0}};
					endcase
			end
			8: begin
				always @(*)
					casez (lru_flags)
						7'b00z0zzz: fill_way = 0;
						7'b10z0zzz: fill_way = 1;
						7'b?100???: fill_way = 2;
						7'b?110???: fill_way = 3;
						7'b???100?: fill_way = 4;
						7'b???110?: fill_way = 5;
						7'b???1?10: fill_way = 6;
						7'b???1?11: fill_way = 7;
						default: fill_way = {WAY_INDEX_WIDTH {1'sb0}};
					endcase
				always @(*)
					case (new_mru)
						3'd0: update_flags = {2'b11, lru_flags[5], 1'b1, lru_flags[2:0]};
						3'd1: update_flags = {2'b01, lru_flags[5], 1'b1, lru_flags[2:0]};
						3'd2: update_flags = {lru_flags[6], 3'b011, lru_flags[2:0]};
						3'd3: update_flags = {lru_flags[6], 3'b001, lru_flags[2:0]};
						3'd4: update_flags = {lru_flags[6:4], 3'b011, lru_flags[0]};
						3'd5: update_flags = {lru_flags[6:4], 3'b001, lru_flags[0]};
						3'd6: update_flags = {lru_flags[6:4], 1'b0, lru_flags[2], 2'b01};
						3'd7: update_flags = {lru_flags[6:4], 1'b0, lru_flags[2], 2'b00};
						default: update_flags = {LRU_FLAG_BITS {1'sb0}};
					endcase
			end
			default: initial begin
				$display("%m invalid number of ways");
				$finish;
			end
		endcase
	endgenerate
	always @(posedge clk) begin
		update_set <= read_set;
		was_fill <= fill_en;
	end
endmodule
