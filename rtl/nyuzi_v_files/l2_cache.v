/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_cache (
	clk,
	reset,
	mode_resilient,
	l2i_request_valid,
	l2i_request,
	l2_ready,
	l2_response_valid,
	l2_response,
	axi_m_awaddr,
	axi_m_awlen,
	axi_m_awprot,
	axi_m_awvalid,
	axi_s_awready,
	axi_m_wdata,
	axi_m_wlast,
	axi_m_wvalid,
	axi_s_wready,
	axi_s_bvalid,
	axi_m_bready,
	axi_m_araddr,
	axi_m_arlen,
	axi_m_arprot,
	axi_m_arvalid,
	axi_s_arready,
	axi_s_rdata,
	axi_s_rvalid,
	axi_m_rready,
	axi_m_aclk,
	axi_m_aresetn,
	l2_perf_events,
	l2_probe_error,
	l2_walk_active
);
	input clk;
	input reset;
	input wire mode_resilient;
	output wire l2_probe_error;
	output wire l2_walk_active;
	wire l2a_walk;
	wire [1:0] l2a_walk_way;
	wire l2t_walk;
	wire [1:0] l2t_walk_way;
	wire l2r_walk;
	wire l2r_bypass_fill;
	wire l2r_probe_check;
	wire l2r_fill_done;
	wire l2u_writethrough;
	input [0:0] l2i_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	input wire [612:0] l2i_request;
	output wire [0:0] l2_ready;
	output wire l2_response_valid;
	output wire [549:0] l2_response;
	localparam AXI_ADDR_WIDTH = 32;
	output wire [31:0] axi_m_awaddr;
	output wire [7:0] axi_m_awlen;
	output wire [2:0] axi_m_awprot;
	output wire axi_m_awvalid;
	input wire axi_s_awready;
	output wire [31:0] axi_m_wdata;
	output wire axi_m_wlast;
	output wire axi_m_wvalid;
	input wire axi_s_wready;
	input wire axi_s_bvalid;
	output wire axi_m_bready;
	output wire [31:0] axi_m_araddr;
	output wire [7:0] axi_m_arlen;
	output wire [2:0] axi_m_arprot;
	output wire axi_m_arvalid;
	input wire axi_s_arready;
	input wire [31:0] axi_s_rdata;
	input wire axi_s_rvalid;
	output wire axi_m_rready;
	output wire axi_m_aclk;
	output wire axi_m_aresetn;
	localparam L2_PERF_EVENTS = 3;
	output wire [2:0] l2_perf_events;
	wire [255:0] l2a_data_from_memory;
	wire l2a_l2_fill;
	wire [612:0] l2a_request;
	wire l2a_request_valid;
	// FIX B1/B2: single-request L2 pipeline. Busy while initializing, while a request is in the
	// arb/tag/read stages, while the serialized data SRAM is reading or writing, or while the
	// update stage is writing a line.
	wire l2t_init_busy;
	wire l2_pipe_busy;
	wire l2a_restarted_flush;
	wire l2bi_collided_miss;
	wire [255:0] l2bi_data_from_memory;
	wire l2bi_perf_l2_writeback;
	wire [612:0] l2bi_request;
	wire l2bi_request_valid;
	wire l2bi_stall;
        wire l2r_data_stall;
	wire l2r_cache_hit;
	wire [255:0] l2r_data;
	wire [255:0] l2r_data_from_memory;
	wire [8:0] l2r_hit_cache_idx;
	wire l2r_l2_fill;
	wire l2r_needs_writeback;
	wire l2r_perf_l2_hit;
	wire l2r_perf_l2_miss;
	wire [612:0] l2r_request;
	wire l2r_request_valid;
	wire l2r_restarted_flush;
	wire l2r_store_sync_success;
	wire [3:0] l2r_update_dirty_en;
	wire [6:0] l2r_update_dirty_set;
	wire l2r_update_dirty_value;
	wire l2r_update_lru_en;
	wire [1:0] l2r_update_lru_hit_way;
	wire [3:0] l2r_update_tag_en;
	wire [6:0] l2r_update_tag_set;
	wire l2r_update_tag_valid;
	wire [18:0] l2r_update_tag_value;
	wire [18:0] l2r_writeback_tag;
	wire [255:0] l2t_data_from_memory;
	wire [0:3] l2t_dirty;
	wire [1:0] l2t_fill_way;
	wire l2t_l2_fill;
	wire [612:0] l2t_request;
	wire l2t_request_valid;
	wire l2t_restarted_flush;
	wire [75:0] l2t_tag;
	wire [0:3] l2t_valid;
	wire [8:0] l2u_write_addr;
	wire [255:0] l2u_write_data;
	wire l2u_write_en;
	assign l2_pipe_busy = l2t_init_busy | l2a_request_valid | l2t_request_valid | l2r_data_stall | l2r_request_valid | l2u_write_en;
	l2_cache_arb_stage l2_cache_arb_stage(
		.clk(clk),
		.reset(reset),
		.l2i_request_valid(l2i_request_valid),
		.l2i_request(l2i_request),
		.l2_ready(l2_ready),
		.l2a_request_valid(l2a_request_valid),
		.l2a_request(l2a_request),
		.l2a_data_from_memory(l2a_data_from_memory),
		.l2a_l2_fill(l2a_l2_fill),
		.l2a_restarted_flush(l2a_restarted_flush),
		.l2bi_request_valid(l2bi_request_valid),
		.l2bi_request(l2bi_request),
		.l2bi_data_from_memory(l2bi_data_from_memory),
		.l2bi_stall(l2bi_stall | l2r_data_stall),
		.l2bi_collided_miss(l2bi_collided_miss),
		.l2_pipe_busy(l2_pipe_busy),
		.mode_resilient(mode_resilient),
		.l2a_walk(l2a_walk),
		.l2a_walk_way(l2a_walk_way),
		.l2_walk_active(l2_walk_active)
	);
	l2_cache_tag_stage l2_cache_tag_stage(
		.clk(clk),
		.reset(reset),
		.mode_resilient(mode_resilient),
		.l2a_request_valid(l2a_request_valid),
		.l2a_request(l2a_request),
		.l2a_data_from_memory(l2a_data_from_memory),
		.l2a_l2_fill(l2a_l2_fill),
		.l2a_restarted_flush(l2a_restarted_flush),
		.l2a_walk(l2a_walk),
		.l2a_walk_way(l2a_walk_way),
		.l2t_walk(l2t_walk),
		.l2t_walk_way(l2t_walk_way),
		.l2r_update_dirty_en(l2r_update_dirty_en),
		.l2r_update_dirty_set(l2r_update_dirty_set),
		.l2r_update_dirty_value(l2r_update_dirty_value),
		.l2r_update_tag_en(l2r_update_tag_en),
		.l2r_update_tag_set(l2r_update_tag_set),
		.l2r_update_tag_valid(l2r_update_tag_valid),
		.l2r_update_tag_value(l2r_update_tag_value),
		.l2r_update_lru_en(l2r_update_lru_en),
		.l2r_update_lru_hit_way(l2r_update_lru_hit_way),
		.l2t_request_valid(l2t_request_valid),
		.l2t_request(l2t_request),
		.l2t_valid(l2t_valid),
		.l2t_tag(l2t_tag),
		.l2t_dirty(l2t_dirty),
		.l2t_l2_fill(l2t_l2_fill),
		.l2t_fill_way(l2t_fill_way),
		.l2t_data_from_memory(l2t_data_from_memory),
		.l2t_restarted_flush(l2t_restarted_flush),
		.l2t_init_busy(l2t_init_busy)
	);
	l2_cache_read_stage l2_cache_read_stage(
		.clk(clk),
		.reset(reset),
		.l2t_request_valid(l2t_request_valid),
		.l2t_request(l2t_request),
		.l2t_valid(l2t_valid),
		.l2t_tag(l2t_tag),
		.l2t_dirty(l2t_dirty),
		.l2t_l2_fill(l2t_l2_fill),
		.l2t_restarted_flush(l2t_restarted_flush),
		.l2t_fill_way(l2t_fill_way),
		.l2t_data_from_memory(l2t_data_from_memory),
		.l2t_walk(l2t_walk),
		.l2t_walk_way(l2t_walk_way),
		.l2r_walk(l2r_walk),
		.l2r_bypass_fill(l2r_bypass_fill),
		.l2r_probe_check(l2r_probe_check),
		.l2r_fill_done(l2r_fill_done),
		.l2r_update_dirty_en(l2r_update_dirty_en),
		.l2r_update_dirty_set(l2r_update_dirty_set),
		.l2r_update_dirty_value(l2r_update_dirty_value),
		.l2r_update_tag_en(l2r_update_tag_en),
		.l2r_update_tag_set(l2r_update_tag_set),
		.l2r_update_tag_valid(l2r_update_tag_valid),
		.l2r_update_tag_value(l2r_update_tag_value),
		.l2r_update_lru_en(l2r_update_lru_en),
		.l2r_update_lru_hit_way(l2r_update_lru_hit_way),
		.l2u_write_en(l2u_write_en),
		.l2u_write_addr(l2u_write_addr),
		.l2u_write_data(l2u_write_data),
		.l2r_request_valid(l2r_request_valid),
		.l2r_request(l2r_request),
		.l2r_data(l2r_data),
		.l2r_cache_hit(l2r_cache_hit),
		.l2r_hit_cache_idx(l2r_hit_cache_idx),
		.l2r_l2_fill(l2r_l2_fill),
		.l2r_restarted_flush(l2r_restarted_flush),
		.l2r_data_from_memory(l2r_data_from_memory),
		.l2r_store_sync_success(l2r_store_sync_success),
		.l2r_writeback_tag(l2r_writeback_tag),
		.l2r_needs_writeback(l2r_needs_writeback),
		.l2r_perf_l2_miss(l2r_perf_l2_miss),
		.l2r_perf_l2_hit(l2r_perf_l2_hit),
		.l2r_data_stall(l2r_data_stall),
                .mode_resilient(mode_resilient)
	);
	l2_cache_update_stage l2_cache_update_stage(
		.clk(clk),
		.reset(reset),
		.mode_resilient(mode_resilient),
		.l2r_request_valid(l2r_request_valid),
		.l2r_request(l2r_request),
		.l2r_data(l2r_data),
		.l2r_cache_hit(l2r_cache_hit),
		.l2r_hit_cache_idx(l2r_hit_cache_idx),
		.l2r_l2_fill(l2r_l2_fill),
		.l2r_restarted_flush(l2r_restarted_flush),
		.l2r_data_from_memory(l2r_data_from_memory),
		.l2r_store_sync_success(l2r_store_sync_success),
		.l2r_needs_writeback(l2r_needs_writeback),
		.l2r_walk(l2r_walk),
		.l2r_bypass_fill(l2r_bypass_fill),
		.l2r_probe_check(l2r_probe_check),
		.l2u_probe_error(l2_probe_error),
		.l2u_writethrough(l2u_writethrough),
		.l2u_write_en(l2u_write_en),
		.l2u_write_addr(l2u_write_addr),
		.l2u_write_data(l2u_write_data),
		.l2_response_valid(l2_response_valid),
		.l2_response(l2_response)
	);
	l2_axi_bus_interface l2_axi_bus_interface(
		.clk(clk),
		.reset(reset),
		.axi_m_awaddr(axi_m_awaddr),
		.axi_m_awlen(axi_m_awlen),
		.axi_m_awprot(axi_m_awprot),
		.axi_m_awvalid(axi_m_awvalid),
		.axi_s_awready(axi_s_awready),
		.axi_m_wdata(axi_m_wdata),
		.axi_m_wlast(axi_m_wlast),
		.axi_m_wvalid(axi_m_wvalid),
		.axi_s_wready(axi_s_wready),
		.axi_s_bvalid(axi_s_bvalid),
		.axi_m_bready(axi_m_bready),
		.axi_m_araddr(axi_m_araddr),
		.axi_m_arlen(axi_m_arlen),
		.axi_m_arprot(axi_m_arprot),
		.axi_m_arvalid(axi_m_arvalid),
		.axi_s_arready(axi_s_arready),
		.axi_s_rdata(axi_s_rdata),
		.axi_s_rvalid(axi_s_rvalid),
		.axi_m_rready(axi_m_rready),
		.axi_m_aclk(axi_m_aclk),
		.axi_m_aresetn(axi_m_aresetn),
		.l2bi_request_valid(l2bi_request_valid),
		.l2bi_request(l2bi_request),
		.l2bi_data_from_memory(l2bi_data_from_memory),
		.l2bi_stall(l2bi_stall),
		.l2bi_collided_miss(l2bi_collided_miss),
		.l2r_needs_writeback(l2r_needs_writeback),
		.l2r_writeback_tag(l2r_writeback_tag),
		.l2r_data(l2r_data),
		.l2r_l2_fill(l2r_l2_fill),
		.l2r_restarted_flush(l2r_restarted_flush),
		.l2r_cache_hit(l2r_cache_hit),
		.l2r_request_valid(l2r_request_valid),
		.l2r_request(l2r_request),
		.l2bi_perf_l2_writeback(l2bi_perf_l2_writeback)
	,
		.l2_pipe_busy(l2_pipe_busy),
		.l2r_walk(l2r_walk),
		.l2r_fill_done(l2r_fill_done),
		.l2u_writethrough(l2u_writethrough),
		.l2u_write_data(l2u_write_data)
	);
	assign l2_perf_events = {l2r_perf_l2_hit, l2r_perf_l2_miss, l2bi_perf_l2_writeback};
endmodule
