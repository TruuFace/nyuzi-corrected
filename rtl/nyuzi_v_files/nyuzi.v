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
module adaptive_mode_manager (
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
	execution_mode,
	healthy_window_count_voted,
	healthy_window_count_out,
	mode_change_request,
	requested_mode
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
	input wire [1:0] execution_mode;
	// TMR: each copy updates its own counter from the majority of the three copies, so a
	// copy that was upset is brought back into agreement on the next clock.
	input wire [2:0] healthy_window_count_voted;
	output wire [2:0] healthy_window_count_out;
	output reg mode_change_request;
	output reg [1:0] requested_mode;
	localparam [1:0] MODE_NORMAL = 2'b00;
	localparam [1:0] MODE_PROTECTED = 2'b01;
	localparam [1:0] MODE_RESILIENT = 2'b10;
	localparam [31:0] MISS_COUNT_THRESH_NORMAL = 32'd256;
	localparam [31:0] MISS_COUNT_THRESH_PROTECT = 32'd512;
	localparam [31:0] CORR_ERR_THRESH_NORMAL = 32'd1;
	localparam [31:0] CORR_ERR_THRESH_PROTECT = 32'd4;
	localparam [2:0] HEALTHY_WINDOWS_TO_NORMAL = 3'd3;
	localparam [2:0] HEALTHY_WINDOWS_TO_PROTECT = 3'd2;
	reg [2:0] healthy_window_count;
	assign healthy_window_count_out = healthy_window_count;
	reg normal_to_protected;
	reg protected_to_resilient;
	reg protected_to_normal;
	reg resilient_to_protected;
	always @(*) begin
		normal_to_protected = 1'b0;
		protected_to_resilient = 1'b0;
		protected_to_normal = 1'b0;
		resilient_to_protected = 1'b0;
		// FIX A1: an uncorrectable error seen in NORMAL also escalates (it was ignored, so a
		// window full of double-bit errors left the core in NORMAL).
		if (((window_corrected_error_count >= CORR_ERR_THRESH_NORMAL) || (window_uncorrectable_error_count != 32'd0)) || (window_miss_count >= MISS_COUNT_THRESH_NORMAL))
			normal_to_protected = 1'b1;
		if ((window_uncorrectable_error_count != 32'd0) || ((window_corrected_error_count >= CORR_ERR_THRESH_PROTECT) && (window_miss_count >= MISS_COUNT_THRESH_PROTECT)))
			protected_to_resilient = 1'b1;
		if (((window_uncorrectable_error_count == 32'd0) && (window_corrected_error_count == 32'd0)) && (window_miss_count < MISS_COUNT_THRESH_NORMAL))
			protected_to_normal = 1'b1;
		if (((probe_window_access_count != 32'd0) && (probe_window_uncorrectable_error_count == 32'd0)) && (probe_window_corrected_error_count == 32'd0))
			resilient_to_protected = 1'b1;
	end
	always @(posedge clk or posedge reset)
		if (reset) begin
			mode_change_request <= 1'b0;
			requested_mode <= MODE_NORMAL;
			healthy_window_count <= 3'd0;
		end
		else begin
			mode_change_request <= 1'b0;
			requested_mode <= execution_mode;
			// TMR: by default every copy reloads the voted count (overridden below on a window).
			healthy_window_count <= healthy_window_count_voted;
			case (execution_mode)
				MODE_NORMAL:
					if (stats_window_valid) begin
						healthy_window_count <= 3'd0;
						if (normal_to_protected) begin
							mode_change_request <= 1'b1;
							requested_mode <= MODE_PROTECTED;
						end
					end
				MODE_PROTECTED:
					if (stats_window_valid)
						if (protected_to_resilient) begin
							healthy_window_count <= 3'd0;
							mode_change_request <= 1'b1;
							requested_mode <= MODE_RESILIENT;
						end
						else if (protected_to_normal) begin
							if (healthy_window_count_voted >= (HEALTHY_WINDOWS_TO_NORMAL - 1'b1)) begin
								healthy_window_count <= 3'd0;
								mode_change_request <= 1'b1;
								requested_mode <= MODE_NORMAL;
							end
							else
								healthy_window_count <= healthy_window_count_voted + 3'd1;
						end
						else
							healthy_window_count <= 3'd0;
				MODE_RESILIENT:
					if (probe_window_valid)
						if (resilient_to_protected) begin
							if (healthy_window_count_voted >= (HEALTHY_WINDOWS_TO_PROTECT - 1'b1)) begin
								healthy_window_count <= 3'd0;
								mode_change_request <= 1'b1;
								requested_mode <= MODE_PROTECTED;
							end
							else
								healthy_window_count <= healthy_window_count_voted + 3'd1;
						end
						else
							healthy_window_count <= 3'd0;
				default: begin
					healthy_window_count <= 3'd0;
					mode_change_request <= 1'b1;
					requested_mode <= MODE_NORMAL;
				end
			endcase
		end
endmodule
module nyuzi (
	vccd1,
	vssd1,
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
	io_write_en,
	io_read_en,
	io_address,
	io_write_data,
	io_read_data,
	jtag_tck,
	jtag_trst_n,
	jtag_tdi,
	jtag_tms,
	jtag_tdo,
	interrupt_req,
	adaptive_uncorr_error_out,
	mode_change_out,
	mode_resilient_out
);
	parameter RESET_PC = 0;
	parameter NUM_INTERRUPTS = 16;
	inout vccd1;
	inout vssd1;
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
	output wire io_write_en;
	output wire io_read_en;
	output wire [31:0] io_address;
	output wire [31:0] io_write_data;
	input wire [31:0] io_read_data;
	input wire jtag_tck;
	input wire jtag_trst_n;
	input wire jtag_tdi;
	input wire jtag_tms;
	output wire jtag_tdo;
	input [NUM_INTERRUPTS - 1:0] interrupt_req;
    output wire adaptive_uncorr_error_out;
    output wire mode_change_out;
    output wire mode_resilient_out;
	localparam NUM_VECTOR_LANES = 8;
	localparam CACHE_LINE_BYTES = 32;
	localparam CACHE_LINE_BITS = 256;
	localparam CACHE_LINE_OFFSET_WIDTH = 5;
	wire [612:0] l2i_request;
	wire [0:0] l2i_request_valid;
	wire [7:0] of_suspend_thread_w;
	wire [7:0] of_resume_thread_w;
	wire [67:0] ior_request;
	wire [0:0] ior_request_valid;
	localparam TOTAL_THREADS = 8;
	reg [7:0] thread_en;
	wire [31:0] cr_data_to_host [0:0];
	wire [31:0] data_to_host;
	wire [0:0] core_injected_complete;
	wire [0:0] core_injected_rollback;
	wire [7:0] core_suspend_thread;
	wire [7:0] core_resume_thread;
	reg [7:0] thread_suspend_mask;
	reg [7:0] thread_resume_mask;
	localparam [1:0] MODE_NORMAL = 2'b00;
	localparam [1:0] MODE_PROTECTED = 2'b01;
	localparam [1:0] MODE_RESILIENT = 2'b10;
	wire [1:0] execution_mode;
	wire mode_normal;
	wire mode_protected;
	wire mode_resilient;
	wire mode_request_valid;
	wire [1:0] mode_request_from_adaptive;
	wire software_override_en;
	wire [1:0] software_override_mode;
	wire debug_override_en;
	wire [1:0] debug_override_mode;
	wire [0:0] adaptive_dcache_hit_event;
	wire [0:0] adaptive_dcache_miss_event;
	wire [0:0] adaptive_dcache_corr_error_event;
	wire [0:0] adaptive_dcache_uncorr_error_event;
	wire l2_probe_error;
	wire l2_walk_active;
	reg [31:0] adaptive_hit_events_this_cycle;
	reg [31:0] adaptive_miss_events_this_cycle;
	wire [31:0] adaptive_access_events_this_cycle;
	reg [31:0] adaptive_corr_error_events_this_cycle;
	reg [31:0] adaptive_uncorr_error_events_this_cycle;
	reg [31:0] cache_access_count;
	reg [31:0] cache_hit_count;
	reg [31:0] cache_miss_count;
	reg [31:0] window_access_count_running;
	reg [31:0] window_hit_count_running;
	reg [31:0] window_miss_count_running;
	reg [31:0] window_corrected_error_count_running;
	reg [31:0] window_uncorrectable_error_count_running;
	reg stats_window_valid;
	reg [31:0] stats_window_access_count;
	reg [31:0] stats_window_hit_count;
	reg [31:0] stats_window_miss_count;
	reg [31:0] stats_window_corrected_error_count;
	reg [31:0] stats_window_uncorrectable_error_count;
	reg [31:0] probe_access_count_running;
	reg [31:0] probe_hit_count_running;
	reg [31:0] probe_corrected_error_count_running;
	reg [31:0] probe_uncorrectable_error_count_running;
	reg probe_window_valid;
	reg [31:0] probe_window_access_count;
	reg [31:0] probe_window_hit_count;
	reg [31:0] probe_window_corrected_error_count;
	reg [31:0] probe_window_uncorrectable_error_count;
	localparam [31:0] ADAPTIVE_WINDOW_SIZE = 32'd4096;
	// RESILIENT probe windows are the same size as the stats windows (4,096 L1D accesses).
	localparam [31:0] PROBE_WINDOW_SIZE = 32'd4096;
	assign software_override_en = 1'b0;
    assign adaptive_uncorr_error_out = |adaptive_dcache_uncorr_error_event;
    assign mode_change_out = mode_request_valid;
    assign mode_resilient_out = mode_resilient;
	assign software_override_mode = MODE_NORMAL;
	assign debug_override_en = 1'b0;
	assign debug_override_mode = MODE_NORMAL;
	wire [0:0] ii_ready;
	wire [38:0] ii_response;
	wire ii_response_valid;
	wire [0:0] l2_ready;
	wire [549:0] l2_response;
	wire l2_response_valid;
	wire [3:0] ocd_core;
	// wb_ signals from core for operand_fetch (Option A)
	wire wb_rollback_en_w;
	wire [2:0] wb_rollback_thread_idx_w;
	wire wb_writeback_en_w;
	wire [2:0] wb_writeback_thread_idx_w;
	wire wb_writeback_vector_w;
	wire [255:0] wb_writeback_value_w;
	wire [7:0] wb_writeback_mask_w;
	wire [4:0] wb_writeback_reg_w;
	// operand_fetch interface wires (Option A)
	wire ts_instruction_valid_w;
	wire [141:0] ts_instruction_w;
	wire [2:0] ts_thread_idx_w;
	wire [2:0] ts_subcycle_w;
	wire [255:0] of_operand1_w;
	wire [255:0] of_operand2_w;
	wire [7:0] of_mask_value_w;
	wire [255:0] of_store_value_w;
	wire [141:0] of_instruction_w;
	wire of_instruction_valid_w;
	wire [2:0] of_thread_idx_w;
	wire [2:0] of_subcycle_w;
	wire [31:0] ocd_data_from_host;
	wire ocd_data_update;
	wire ocd_halt;
	wire ocd_inject_en;
	wire [31:0] ocd_inject_inst;
	wire [2:0] ocd_thread;
	localparam CORE_ID_WIDTH = 0;
	always @(*) begin
		thread_suspend_mask = {8 {1'sb0}};
		thread_resume_mask = {8 {1'sb0}};
		begin : sv2v_autoblock_16
			reg signed [31:0] i;
			for (i = 0; i < 1; i = i + 1)
				begin
					thread_suspend_mask = thread_suspend_mask | core_suspend_thread[i * 8+:8];
					thread_resume_mask = thread_resume_mask | core_resume_thread[i * 8+:8];
					thread_suspend_mask = thread_suspend_mask | of_suspend_thread_w;
					thread_resume_mask = thread_resume_mask | of_resume_thread_w;
				end
		end
	end
	always @(posedge clk or posedge reset)
		if (reset)
			thread_en <= 1;
		else
			thread_en <= (thread_en | thread_resume_mask) & ~thread_suspend_mask;
	l2_cache l2_cache(
		//.VPWR(vccd1),
		//.VGND(vssd1),
		.l2_perf_events(),
		.l2_probe_error(l2_probe_error),
		.l2_walk_active(l2_walk_active),
		.clk(clk),
		.reset(reset),
		.mode_resilient(mode_resilient),
		.l2i_request_valid(l2i_request_valid),
		.l2i_request(l2i_request),
		.l2_ready(l2_ready),
		.l2_response_valid(l2_response_valid),
		.l2_response(l2_response),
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
		.axi_m_aresetn(axi_m_aresetn)
	);
	io_interconnect io_interconnect(
		.clk(clk),
		.reset(reset),
		.ior_request_valid(ior_request_valid),
		.ior_request(ior_request),
		.ii_ready(ii_ready),
		.ii_response_valid(ii_response_valid),
		.ii_response(ii_response),
		.io_write_en(io_write_en),
		.io_read_en(io_read_en),
		.io_address(io_address),
		.io_write_data(io_write_data),
		.io_read_data(io_read_data)
	);
	on_chip_debugger on_chip_debugger(
		.jtag_tck(jtag_tck),
		.jtag_trst_n(jtag_trst_n),
		.jtag_tdi(jtag_tdi),
		.jtag_tms(jtag_tms),
		.jtag_tdo(jtag_tdo),
		.injected_complete(|core_injected_complete),
		.injected_rollback(|core_injected_rollback),
		.clk(clk),
		.reset(reset),
		.ocd_halt(ocd_halt),
		.ocd_thread(ocd_thread),
		.ocd_core(ocd_core),
		.ocd_inject_inst(ocd_inject_inst),
		.ocd_inject_en(ocd_inject_en),
		.ocd_data_from_host(ocd_data_from_host),
		.ocd_data_update(ocd_data_update),
		.data_to_host(data_to_host)
	);
	// Adaptive mode controller with triple modular redundancy (three copies of the decision
	// logic and of the mode register, majority-voted). The window statistics feed all three.
	mode_controller_tmr mode_ctrl_tmr(
		.clk(clk),
		.reset(reset),
		.stats_window_valid(stats_window_valid),
		.window_access_count(stats_window_access_count),
		.window_hit_count(stats_window_hit_count),
		.window_miss_count(stats_window_miss_count),
		.window_corrected_error_count(stats_window_corrected_error_count),
		.window_uncorrectable_error_count(stats_window_uncorrectable_error_count),
		.probe_window_valid(probe_window_valid),
		.probe_window_access_count(probe_window_access_count),
		.probe_window_hit_count(probe_window_hit_count),
		.probe_window_corrected_error_count(probe_window_corrected_error_count),
		.probe_window_uncorrectable_error_count(probe_window_uncorrectable_error_count),
		.software_override_en(software_override_en),
		.software_override_mode(software_override_mode),
		.debug_override_en(debug_override_en),
		.debug_override_mode(debug_override_mode),
		.mode_request_valid(mode_request_valid),
		.mode_request_from_adaptive(mode_request_from_adaptive),
		.execution_mode(execution_mode),
		.mode_normal(mode_normal),
		.mode_protected(mode_protected),
		.mode_resilient(mode_resilient),
		.tmr_mismatch()
	);
	assign data_to_host = cr_data_to_host[0];
	genvar core_idx;
	generate
		for (core_idx = 0; core_idx < 1; core_idx = core_idx + 1) begin : core_gen
						core #(
				.CORE_ID(4'd0),
				.NUM_INTERRUPTS(NUM_INTERRUPTS),
				.RESET_PC(RESET_PC)
			) core(
				.execution_mode(execution_mode),
				.mode_normal(mode_normal),
				.mode_protected(mode_protected),
				.mode_resilient(mode_resilient),
				.adaptive_dcache_hit_event(adaptive_dcache_hit_event[core_idx]),
				.adaptive_dcache_miss_event(adaptive_dcache_miss_event[core_idx]),
				.adaptive_dcache_corr_error_event(adaptive_dcache_corr_error_event[core_idx]),
				.adaptive_dcache_uncorr_error_event(adaptive_dcache_uncorr_error_event[core_idx]),
				.l2i_request_valid(l2i_request_valid[core_idx]),
				.l2i_request(l2i_request[core_idx * 613+:613]),
				.l2_ready(l2_ready[core_idx]),
				// FIX T1: pass all 8 thread enables (was a 4-bit slice, so threads 4-7 could never start).
				.thread_en(thread_en[core_idx * 8+:8]),
				.ior_request_valid(ior_request_valid[core_idx]),
				.ior_request(ior_request[core_idx * 68+:68]),
				.ii_ready(ii_ready[core_idx]),
				.ii_response(ii_response),
				.cr_data_to_host(cr_data_to_host[core_idx]),
				.injected_complete(core_injected_complete[core_idx]),
				.injected_rollback(core_injected_rollback[core_idx]),
				.cr_suspend_thread(core_suspend_thread[core_idx * 8+:8]),
				.cr_resume_thread(core_resume_thread[core_idx * 8+:8]),
				.clk(clk),
				.reset(reset),
				.interrupt_req(interrupt_req),
				.l2_response_valid(l2_response_valid),
				.l2_response(l2_response),
				.ii_response_valid(ii_response_valid),
				.ocd_halt(ocd_halt),
				.ocd_thread(ocd_thread),
				.ocd_core(ocd_core),
				.ocd_inject_inst(ocd_inject_inst),
				.ocd_inject_en(ocd_inject_en),
				.ocd_data_from_host(ocd_data_from_host),
				.ocd_data_update(ocd_data_update),
				.ts_instruction_valid_out(ts_instruction_valid_w),
				.ts_instruction_out(ts_instruction_w),
				.ts_thread_idx_out(ts_thread_idx_w),
				.ts_subcycle_out(ts_subcycle_w),
				.of_operand1_in(of_operand1_w),
				.of_operand2_in(of_operand2_w),
				.of_mask_value_in(of_mask_value_w),
				.of_store_value_in(of_store_value_w),
				.of_instruction_in(of_instruction_w),
				.of_instruction_valid_in(of_instruction_valid_w),
				.of_thread_idx_in(of_thread_idx_w),
				.of_subcycle_in(of_subcycle_w),
				.wb_rollback_en_out(wb_rollback_en_w),
				.wb_rollback_thread_idx_out(wb_rollback_thread_idx_w),
				.wb_writeback_en_out(wb_writeback_en_w),
				.wb_writeback_thread_idx_out(wb_writeback_thread_idx_w),
				.wb_writeback_vector_out(wb_writeback_vector_w),
				.wb_writeback_value_out(wb_writeback_value_w),
				.wb_writeback_mask_out(wb_writeback_mask_w),
				.wb_writeback_reg_out(wb_writeback_reg_w)
			);
		end
	endgenerate

	// operand_fetch_stage instantiated here (Option A)
	operand_fetch_stage operand_fetch_stage(
		.of_suspend_thread(of_suspend_thread_w),
		.of_resume_thread(of_resume_thread_w),
		.clk(clk),
		.reset(reset),
		.ts_instruction_valid(ts_instruction_valid_w),
		.ts_instruction(ts_instruction_w),
		.ts_thread_idx(ts_thread_idx_w),
		.ts_subcycle(ts_subcycle_w),
		.of_operand1(of_operand1_w),
		.of_operand2(of_operand2_w),
		.of_mask_value(of_mask_value_w),
		.of_store_value(of_store_value_w),
		.of_instruction(of_instruction_w),
		.of_instruction_valid(of_instruction_valid_w),
		.of_thread_idx(of_thread_idx_w),
		.of_subcycle(of_subcycle_w),
		.wb_rollback_en(wb_rollback_en_w),
		.wb_rollback_thread_idx(wb_rollback_thread_idx_w),
		.wb_writeback_en(wb_writeback_en_w),
		.wb_writeback_thread_idx(wb_writeback_thread_idx_w),
		.wb_writeback_vector(wb_writeback_vector_w),
		.wb_writeback_value(wb_writeback_value_w),
		.wb_writeback_mask(wb_writeback_mask_w),
		.wb_writeback_reg(wb_writeback_reg_w)
	);

	always @(*) begin
		adaptive_hit_events_this_cycle = 32'd0;
		adaptive_miss_events_this_cycle = 32'd0;
		adaptive_corr_error_events_this_cycle = 32'd0;
		adaptive_uncorr_error_events_this_cycle = 32'd0;
		begin : sv2v_autoblock_17
			reg signed [31:0] i;
			for (i = 0; i < 1; i = i + 1)
				begin
					adaptive_hit_events_this_cycle = adaptive_hit_events_this_cycle + {{31 {1'b0}}, adaptive_dcache_hit_event[i]};
					adaptive_miss_events_this_cycle = adaptive_miss_events_this_cycle + {{31 {1'b0}}, adaptive_dcache_miss_event[i]};
					adaptive_corr_error_events_this_cycle = adaptive_corr_error_events_this_cycle + {{31 {1'b0}}, adaptive_dcache_corr_error_event[i] & (adaptive_dcache_hit_event[i] | adaptive_dcache_miss_event[i])};
					adaptive_uncorr_error_events_this_cycle = adaptive_uncorr_error_events_this_cycle + {{31 {1'b0}}, adaptive_dcache_uncorr_error_event[i] & (adaptive_dcache_hit_event[i] | adaptive_dcache_miss_event[i])};
				end
		end
		// RESILIENT probe: the L2 copy of a line disagreed with FRAM. Counted like an
		// uncorrectable error, so a probe window with a mismatch is not clean.
		adaptive_uncorr_error_events_this_cycle = adaptive_uncorr_error_events_this_cycle + {{31 {1'b0}}, l2_probe_error};
	end
	assign adaptive_access_events_this_cycle = adaptive_hit_events_this_cycle + adaptive_miss_events_this_cycle;
	always @(posedge clk or posedge reset)
		if (reset) begin
			cache_access_count <= 32'd0;
			cache_hit_count <= 32'd0;
			cache_miss_count <= 32'd0;
			window_access_count_running <= 32'd0;
			window_hit_count_running <= 32'd0;
			window_miss_count_running <= 32'd0;
			window_corrected_error_count_running <= 32'd0;
			window_uncorrectable_error_count_running <= 32'd0;
			stats_window_valid <= 1'b0;
			stats_window_access_count <= 32'd0;
			stats_window_hit_count <= 32'd0;
			stats_window_miss_count <= 32'd0;
			stats_window_corrected_error_count <= 32'd0;
			stats_window_uncorrectable_error_count <= 32'd0;
			probe_access_count_running <= 32'd0;
			probe_hit_count_running <= 32'd0;
			probe_corrected_error_count_running <= 32'd0;
			probe_uncorrectable_error_count_running <= 32'd0;
			probe_window_valid <= 1'b0;
			probe_window_access_count <= 32'd0;
			probe_window_hit_count <= 32'd0;
			probe_window_corrected_error_count <= 32'd0;
			probe_window_uncorrectable_error_count <= 32'd0;
		end
		else begin
			stats_window_valid <= 1'b0;
			probe_window_valid <= 1'b0;
			cache_access_count <= cache_access_count + adaptive_access_events_this_cycle;
			cache_hit_count <= cache_hit_count + adaptive_hit_events_this_cycle;
			cache_miss_count <= cache_miss_count + adaptive_miss_events_this_cycle;
			if (((window_access_count_running + adaptive_access_events_this_cycle) >= ADAPTIVE_WINDOW_SIZE) && (adaptive_access_events_this_cycle != 32'd0)) begin
				stats_window_valid <= 1'b1;
				stats_window_access_count <= window_access_count_running + adaptive_access_events_this_cycle;
				stats_window_hit_count <= window_hit_count_running + adaptive_hit_events_this_cycle;
				stats_window_miss_count <= window_miss_count_running + adaptive_miss_events_this_cycle;
				stats_window_corrected_error_count <= window_corrected_error_count_running + adaptive_corr_error_events_this_cycle;
				stats_window_uncorrectable_error_count <= window_uncorrectable_error_count_running + adaptive_uncorr_error_events_this_cycle;
				window_access_count_running <= 32'd0;
				window_hit_count_running <= 32'd0;
				window_miss_count_running <= 32'd0;
				window_corrected_error_count_running <= 32'd0;
				window_uncorrectable_error_count_running <= 32'd0;
			end
			else begin
				window_access_count_running <= window_access_count_running + adaptive_access_events_this_cycle;
				window_hit_count_running <= window_hit_count_running + adaptive_hit_events_this_cycle;
				window_miss_count_running <= window_miss_count_running + adaptive_miss_events_this_cycle;
				window_corrected_error_count_running <= window_corrected_error_count_running + adaptive_corr_error_events_this_cycle;
				window_uncorrectable_error_count_running <= window_uncorrectable_error_count_running + adaptive_uncorr_error_events_this_cycle;
			end
			if (execution_mode == MODE_RESILIENT) begin
				if (((probe_access_count_running + adaptive_access_events_this_cycle) >= PROBE_WINDOW_SIZE) && (adaptive_access_events_this_cycle != 32'd0)) begin
					probe_window_valid <= 1'b1;
					probe_window_access_count <= probe_access_count_running + adaptive_access_events_this_cycle;
					probe_window_hit_count <= probe_hit_count_running + adaptive_hit_events_this_cycle;
					probe_window_corrected_error_count <= probe_corrected_error_count_running + adaptive_corr_error_events_this_cycle;
					probe_window_uncorrectable_error_count <= probe_uncorrectable_error_count_running + adaptive_uncorr_error_events_this_cycle;
					probe_access_count_running <= 32'd0;
					probe_hit_count_running <= 32'd0;
					probe_corrected_error_count_running <= 32'd0;
					probe_uncorrectable_error_count_running <= 32'd0;
				end
				else begin
					probe_access_count_running <= probe_access_count_running + adaptive_access_events_this_cycle;
					probe_hit_count_running <= probe_hit_count_running + adaptive_hit_events_this_cycle;
					probe_corrected_error_count_running <= probe_corrected_error_count_running + adaptive_corr_error_events_this_cycle;
					probe_uncorrectable_error_count_running <= probe_uncorrectable_error_count_running + adaptive_uncorr_error_events_this_cycle;
				end
			end
			else begin
				probe_access_count_running <= 32'd0;
				probe_hit_count_running <= 32'd0;
				probe_corrected_error_count_running <= 32'd0;
				probe_uncorrectable_error_count_running <= 32'd0;
			end
		end
endmodule
