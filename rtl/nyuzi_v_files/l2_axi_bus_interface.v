/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off PINCONNECTEMPTY */
/* verilator lint_off UNUSEDPARAM */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off WIDTHTRUNC */
/* END AUTO L2 VERILATOR LINT WAIVERS */
module l2_axi_bus_interface (
	clk,
	reset,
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
	l2bi_request_valid,
	l2bi_request,
	l2bi_data_from_memory,
	l2bi_stall,
	l2bi_collided_miss,
	l2r_needs_writeback,
	l2r_writeback_tag,
	l2r_data,
	l2r_l2_fill,
	l2r_restarted_flush,
	l2r_cache_hit,
	l2r_request_valid,
	l2r_request,
	l2bi_perf_l2_writeback,
	l2_pipe_busy,
	l2r_walk,
	l2r_fill_done,
	l2u_writethrough,
	l2u_write_data
);
	input clk;
	input reset;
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
	output reg l2bi_request_valid;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	output reg [612:0] l2bi_request;
	output wire [255:0] l2bi_data_from_memory;
	output wire l2bi_stall;
	output wire l2bi_collided_miss;
	input l2r_needs_writeback;
	input wire [18:0] l2r_writeback_tag;
	input wire [255:0] l2r_data;
	input l2r_l2_fill;
	input l2r_restarted_flush;
	input l2r_cache_hit;
	input l2r_request_valid;
	input wire [612:0] l2r_request;
	output wire l2bi_perf_l2_writeback;
	input wire l2_pipe_busy;
	input wire l2r_walk;
	input wire l2r_fill_done;
	input wire l2u_writethrough;
	input wire [255:0] l2u_write_data;
	localparam FIFO_SIZE = 8;
	localparam L2REQ_LATENCY = 4;
	localparam BURST_BEATS = 8;
	localparam BURST_OFFSET_WIDTH = 3;
	wire [25:0] miss_addr;
	wire [25:0] writeback_address;
	wire enqueue_writeback_request;
	wire enqueue_fill_request;
	wire duplicate_request;
	wire [255:0] writeback_data;
	wire [31:0] writeback_lanes [0:7];
	wire writeback_fifo_empty;
	wire fill_queue_empty;
	wire fill_request_pending;
	wire writeback_pending;
	reg writeback_complete;
	wire writeback_fifo_almost_full;
	wire fill_queue_almost_full;
	reg [31:0] state_ff;
	reg [31:0] state_nxt;
	reg [3:0] burst_offset_ff;
	reg [3:0] burst_offset_nxt;
	reg [31:0] fill_buffer [0:7];
	reg restart_flush_request;
	reg fill_dequeue_en;
	wire [612:0] lmq_out_request;
	wire [289:0] writeback_fifo_in;
	wire [289:0] writeback_fifo_out;
	reg axi_m_arvalid_r;
	reg axi_m_awvalid_r;
	reg axi_m_rready_r;
	reg axi_m_wlast_r;
	reg axi_m_wvalid_r;
	reg [31:0] axi_m_araddr_r;
	reg [31:0] axi_m_awaddr_r;
	reg [31:0] axi_m_wdata_r;
	reg l2bi_perf_l2_writeback_r;
	assign axi_m_arvalid = axi_m_arvalid_r;
	assign axi_m_awvalid = axi_m_awvalid_r;
	assign axi_m_rready = axi_m_rready_r;
	assign axi_m_wlast = axi_m_wlast_r;
	assign axi_m_wvalid = axi_m_wvalid_r;
	assign axi_m_araddr = axi_m_araddr_r;
	assign axi_m_awaddr = axi_m_awaddr_r;
	assign axi_m_wdata = axi_m_wdata_r;
	assign l2bi_perf_l2_writeback = l2bi_perf_l2_writeback_r;
	assign miss_addr = l2r_request[601-:26];
	localparam [2:0] L2REQ_FLUSH = 4;
	// Eviction or flush writeback (as before), or a RESILIENT write-through of the updated line.
	// The two never coincide in RESILIENT: the entry flush leaves no dirty lines to evict.
	wire evict_writeback = (l2r_request_valid && l2r_needs_writeback) && ((((l2r_request[605-:3] == L2REQ_FLUSH) && l2r_cache_hit) && !l2r_restarted_flush) || l2r_l2_fill);
	assign enqueue_writeback_request = evict_writeback || l2u_writethrough;
	localparam [2:0] L2REQ_LOAD = 0;
	localparam [2:0] L2REQ_LOAD_SYNC = 1;
	localparam [2:0] L2REQ_STORE = 2;
	localparam [2:0] L2REQ_STORE_SYNC = 3;
	assign enqueue_fill_request = ((l2r_request_valid && !l2r_cache_hit) && !l2r_l2_fill) && ((((l2r_request[605-:3] == L2REQ_LOAD) || (l2r_request[605-:3] == L2REQ_STORE)) || (l2r_request[605-:3] == L2REQ_LOAD_SYNC)) || (l2r_request[605-:3] == L2REQ_STORE_SYNC));
	assign writeback_pending = !writeback_fifo_empty;
	assign fill_request_pending = !fill_queue_empty;
	l2_cache_pending_miss_cam l2_cache_pending_miss_cam(
		.request_valid(l2r_request_valid),
		.request_addr({miss_addr[25-:19], miss_addr[6-:7]}),
		.clk(clk),
		.reset(reset),
		.enqueue_fill_request(enqueue_fill_request),
		.l2r_l2_fill(l2r_fill_done),
		.duplicate_request(duplicate_request)
	);
	assign writeback_fifo_in[289-:26] = (evict_writeback ? {l2r_writeback_tag, miss_addr[6-:7]} : miss_addr);
	assign writeback_fifo_in[263-:CACHE_LINE_BITS] = (evict_writeback ? l2r_data : l2u_write_data);
	// Only a core flush waits for its writeback before answering; the entry-flush walk does not.
	assign writeback_fifo_in[7] = evict_writeback && (l2r_request[605-:3] == L2REQ_FLUSH) && !l2r_walk;
	assign writeback_fifo_in[6-:4] = l2r_request[612-:4];
	assign writeback_fifo_in[2-:3] = l2r_request[608-:3];
	sync_fifo #(
		.WIDTH(290),
		.SIZE(FIFO_SIZE),
		.ALMOST_FULL_THRESHOLD(4)
	) pending_writeback_fifo(
		.clk(clk),
		.reset(reset),
		.flush_en(1'b0),
		.almost_full(writeback_fifo_almost_full),
		.enqueue_en(enqueue_writeback_request),
		.enqueue_value(writeback_fifo_in),
		.almost_empty(),
		.empty(writeback_fifo_empty),
		.dequeue_en(writeback_complete),
		.dequeue_value(writeback_fifo_out),
		.full()
	);
	assign writeback_address = writeback_fifo_out[289-:26];
	assign writeback_data = writeback_fifo_out[263-:CACHE_LINE_BITS];
	sync_fifo #(
		.WIDTH(614),
		.SIZE(FIFO_SIZE),
		.ALMOST_FULL_THRESHOLD(4)
	) pending_fill_fifo(
		.clk(clk),
		.reset(reset),
		.flush_en(1'b0),
		.almost_full(fill_queue_almost_full),
		.enqueue_en(enqueue_fill_request),
		.enqueue_value({duplicate_request, l2r_request}),
		.empty(fill_queue_empty),
		.almost_empty(),
		.dequeue_en(fill_dequeue_en),
		.dequeue_value({l2bi_collided_miss, lmq_out_request}),
		.full()
	);
	assign l2bi_stall = fill_queue_almost_full || writeback_fifo_almost_full;
	assign axi_m_awlen = 8'd7;
	assign axi_m_arlen = 8'd7;
	assign axi_m_bready = 1'b1;
	assign axi_m_awprot = 3'b000;
	assign axi_m_arprot = 3'b000;
	assign axi_m_aclk = clk;
	assign axi_m_aresetn = !reset;
	genvar fill_buffer_idx;
	generate
		for (fill_buffer_idx = 0; fill_buffer_idx < BURST_BEATS; fill_buffer_idx = fill_buffer_idx + 1) begin : mem_lane_gen
			assign l2bi_data_from_memory[fill_buffer_idx * 32+:32] = fill_buffer[(BURST_BEATS - fill_buffer_idx) - 1];
		end
	endgenerate
	reg wait_axi_write_response;
	// FIX B2: a flush restart is held here until the L2 pipeline is free.
	reg rf_pending;
	reg [3:0] rf_core;
	reg [2:0] rf_id;
	always @(posedge clk or posedge reset)
		if (reset) begin
			rf_pending <= 1'b0;
			rf_core <= 4'd0;
			rf_id <= 3'd0;
		end else if (writeback_complete && writeback_fifo_out[7]) begin
			rf_pending <= 1'b1;
			rf_core <= writeback_fifo_out[6-:4];
			rf_id <= writeback_fifo_out[2-:3];
		end else if (restart_flush_request)
			rf_pending <= 1'b0;
	localparam [31:0] STATE_IDLE = 0;
	localparam [31:0] STATE_READ_COMPLETE = 5;
	localparam [31:0] STATE_READ_ISSUE_ADDRESS = 3;
	localparam [31:0] STATE_READ_TRANSFER = 4;
	localparam [31:0] STATE_WRITE_ISSUE_ADDRESS = 1;
	localparam [31:0] STATE_WRITE_TRANSFER = 2;
	always @(*) begin
		state_nxt = state_ff;
		fill_dequeue_en = 0;
		burst_offset_nxt = burst_offset_ff;
		writeback_complete = 0;

		case (state_ff)
			STATE_IDLE:
				if (writeback_pending) begin
					if (!wait_axi_write_response)
						state_nxt = STATE_WRITE_ISSUE_ADDRESS;
				end
				else if (fill_request_pending)
					if (l2bi_collided_miss || ((lmq_out_request[575-:64] == {CACHE_LINE_BYTES {1'b1}}) && (lmq_out_request[605-:3] == L2REQ_STORE)))
						state_nxt = STATE_READ_COMPLETE;
					else
						state_nxt = STATE_READ_ISSUE_ADDRESS;
			STATE_WRITE_ISSUE_ADDRESS: begin
				burst_offset_nxt = 0;
				if (axi_s_awready)
					state_nxt = STATE_WRITE_TRANSFER;
			end
			STATE_WRITE_TRANSFER:
				if (axi_s_wready) begin
					if (burst_offset_ff == {BURST_OFFSET_WIDTH {1'b1}}) begin
						writeback_complete = 1;
						state_nxt = STATE_IDLE;
					end
					burst_offset_nxt = burst_offset_ff + 4'sd1;
				end
			STATE_READ_ISSUE_ADDRESS: begin
				burst_offset_nxt = 0;
				if (axi_s_arready)
					state_nxt = STATE_READ_TRANSFER;
			end
			STATE_READ_TRANSFER:
				if (axi_s_rvalid) begin
					if (burst_offset_ff == {BURST_OFFSET_WIDTH {1'b1}})
						state_nxt = STATE_READ_COMPLETE;
					burst_offset_nxt = burst_offset_ff + 4'sd1;
				end
			STATE_READ_COMPLETE:
				// FIX B2: re-inject the fill only when the L2 pipeline can take it, and after any
				// pending flush restart. Previously this was a one-cycle pulse that could collide
				// with a request already in the pipeline.
				if (!l2_pipe_busy && !rf_pending) begin
					state_nxt = STATE_IDLE;
					fill_dequeue_en = 1'b1;
				end
		endcase
	end
	genvar writeback_lane;
	generate
		for (writeback_lane = 0; writeback_lane < BURST_BEATS; writeback_lane = writeback_lane + 1) begin : writeback_lane_gen
			assign writeback_lanes[writeback_lane] = writeback_data[writeback_lane * 32+:32];
		end
	endgenerate
	localparam [0:0] CT_DCACHE = 1;
	always @(*) begin
		l2bi_request = lmq_out_request;
		restart_flush_request = rf_pending && !l2_pipe_busy;
		if (restart_flush_request) begin
			l2bi_request_valid = 1'b1;
			l2bi_request[605-:3] = L2REQ_FLUSH;
			l2bi_request[612-:4] = rf_core;
			l2bi_request[608-:3] = rf_id;
			l2bi_request[602] = CT_DCACHE;
		end
		else
			l2bi_request_valid = fill_dequeue_en;
	end
	always @(posedge clk or posedge reset) begin : update
		if (reset) begin
			state_ff <= STATE_IDLE;
			axi_m_arvalid_r <= 1'b0;
			axi_m_awvalid_r <= 1'b0;
			axi_m_rready_r <= 1'b0;
			axi_m_wlast_r <= 1'b0;
			axi_m_wvalid_r <= 1'b0;
			burst_offset_ff <= {4 {1'sb0}};
			l2bi_perf_l2_writeback_r <= 1'b0;
			wait_axi_write_response <= 1'b0;
		end
		else begin
			state_ff <= state_nxt;
			burst_offset_ff <= burst_offset_nxt;
			if (state_ff == STATE_WRITE_ISSUE_ADDRESS)
				wait_axi_write_response <= 1;
			else if (axi_s_bvalid)
				wait_axi_write_response <= 0;
			axi_m_arvalid_r <= state_nxt == STATE_READ_ISSUE_ADDRESS;
			axi_m_rready_r <= state_nxt == STATE_READ_TRANSFER;
			axi_m_awvalid_r <= state_nxt == STATE_WRITE_ISSUE_ADDRESS;
			axi_m_wvalid_r <= state_nxt == STATE_WRITE_TRANSFER;
			axi_m_wlast_r <= (state_nxt == STATE_WRITE_TRANSFER) && (burst_offset_nxt == 4'sd7);
			l2bi_perf_l2_writeback_r <= enqueue_writeback_request && !writeback_fifo_almost_full;
		end
	end
	always @(posedge clk) begin
		if ((state_ff == STATE_READ_TRANSFER) && axi_s_rvalid)
			fill_buffer[burst_offset_ff] <= axi_s_rdata;
		axi_m_araddr_r <= {1'b0, l2bi_request[601-:26], {CACHE_LINE_OFFSET_WIDTH {1'b0}}};
		axi_m_awaddr_r <= {1'b0, writeback_address, {CACHE_LINE_OFFSET_WIDTH {1'b0}}};
		axi_m_wdata_r <= writeback_lanes[7 - burst_offset_nxt[2:0]];
	end
endmodule
