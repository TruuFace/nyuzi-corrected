`timescale 1ns/1ps
`define MPRJ_IO_PADS 38
module tb;
  reg clk = 0;
  reg rst = 1;
  always #10 clk = ~clk;   // 50 MHz user_clock2

  wire [37:0] io_out, io_oeb;
  reg  [37:0] io_in;
  wire [2:0] user_irq;
  wire miso;
  always @(*) begin io_in = 38'd0; io_in[34] = miso; end

  user_project_wrapper dut (
    .wb_clk_i(clk), .wb_rst_i(rst), .wbs_stb_i(1'b0), .wbs_cyc_i(1'b0), .wbs_we_i(1'b0),
    .wbs_sel_i(4'b0), .wbs_dat_i(32'b0), .wbs_adr_i(32'b0), .wbs_ack_o(), .wbs_dat_o(),
    .la_data_in(128'b0), .la_data_out(), .la_oenb(128'b0),
    .io_in(io_in), .io_out(io_out), .io_oeb(io_oeb), .analog_io(),
    .user_clock2(clk), .user_irq(user_irq));

  spi_fram fram(.sck(io_out[32]), .cs_n(io_out[35]), .mosi(io_out[33]), .miso(miso));

  integer force_mode;
  integer done_at = 0, drain = 200, dump_addr = 0, dump_len = 0, di;
  integer cycles = 0, max_cycles = 200000, reset_cycles = 20;
  integer sck_edges = 0, io_writes = 0, corr_ev = 0, uncorr_ev = 0;
  reg [1023:0] hexfile;
  reg last_sck = 0;
  reg trace = 0;
  initial trace = $test$plusargs("TRACE");
  integer fd;
  initial begin
    if (!$value$plusargs("CYCLES=%d", max_cycles)) max_cycles = 200000;
    if (!$value$plusargs("RESET=%d", reset_cycles)) reset_cycles = 20;
    if (!$value$plusargs("DUMP=%h", dump_addr)) dump_addr = 0;
    if (!$value$plusargs("DUMPLEN=%d", dump_len)) dump_len = 0;
    if ($value$plusargs("HEX=%s", hexfile)) $readmemh(hexfile, fram.mem);
    if (!$value$plusargs("FORCEMODE=%d", force_mode)) force_mode = -1;
    repeat (reset_cycles) @(posedge clk);
    #1 rst = 0;
  end
  always @(posedge clk) begin
    cycles <= cycles + 1;
    if (io_out[32] && !last_sck) sck_edges <= sck_edges + 1;
    last_sck <= io_out[32];
    if (!rst && dut.nyuzi.io_write_en) begin
      io_writes <= io_writes + 1;
      $display("[%0d] IOWRITE addr=%08x data=%08x", cycles, dut.nyuzi.io_address, dut.nyuzi.io_write_data);
      if (dut.nyuzi.io_address[15:0] == 16'h0200 || dut.nyuzi.io_address[15:0] == 16'h0204)
        inject(dut.nyuzi.io_write_data[23:0], dut.nyuzi.io_write_data[31:24], dut.nyuzi.io_address[15:0] == 16'h0204);
      if (dut.nyuzi.io_address[15:0] == 16'h0208)
        inject_l2(dut.nyuzi.io_write_data[23:0]);
      if (dut.nyuzi.io_address[15:0] == 16'h0100) begin
        $display("[%0d] TEST_DONE code=%08x", cycles, dut.nyuzi.io_write_data);
        done_at <= cycles;
      end
    end
    if (trace && !rst && dut.nyuzi.wb_writeback_en_w)
      $display("[%0d] WB t%0d r%0d vec=%0d val=%08x", cycles, dut.nyuzi.wb_writeback_thread_idx_w, dut.nyuzi.wb_writeback_reg_w, dut.nyuzi.wb_writeback_vector_w, dut.nyuzi.wb_writeback_value_w[31:0]);
    if (trace && !rst && dut.nyuzi.wb_rollback_en_w)
      $display("[%0d] ROLLBACK t%0d pc=%08x", cycles, dut.nyuzi.wb_rollback_thread_idx_w, dut.nyuzi.core_gen[0].core.wb_rollback_pc);
    if (trace && !rst && dut.nyuzi.core_gen[0].core.ifd_instruction_valid)
      $display("[%0d] FETCH pc=%08x inst=%08x", cycles, dut.nyuzi.core_gen[0].core.ifd_pc, dut.nyuzi.core_gen[0].core.ifd_instruction);
    if (trace && !rst && dut.nyuzi.l2_cache.l2t_request_valid)
      $display("[%0d] L2T type=%0d line=%07x fill=%0d hit=%0d valid=%b fillway=%0d", cycles, dut.nyuzi.l2_cache.l2t_request[605:603], dut.nyuzi.l2_cache.l2t_request[601:576], dut.nyuzi.l2_cache.l2t_l2_fill, dut.nyuzi.l2_cache.l2_cache_read_stage.cache_hit, dut.nyuzi.l2_cache.l2t_valid, dut.nyuzi.l2_cache.l2t_fill_way);
    if (trace && !rst && dut.nyuzi.l2_cache.l2u_write_en)
      $display("[%0d] L2U write idx=%03x data=%064x", cycles, dut.nyuzi.l2_cache.l2u_write_addr, dut.nyuzi.l2_cache.l2u_write_data);
    if (trace && !rst && dut.nyuzi.l2_response_valid)
      $display("[%0d] L2RSP type=%0d line=%07x data=%064x", cycles, dut.nyuzi.l2_response[541:539], dut.nyuzi.l2_response[537:512], dut.nyuzi.l2_response[255:0]);
    if (trace && !rst && dut.nyuzi.axi_m_arvalid && dut.nyuzi.axi_s_arready)
      $display("[%0d] AXI AR addr=%08x", cycles, dut.nyuzi.axi_m_araddr);
    if (trace && !rst && dut.nyuzi.axi_m_awvalid && dut.nyuzi.axi_s_awready)
      $display("[%0d] AXI AW addr=%08x", cycles, dut.nyuzi.axi_m_awaddr);
    if (trace && !rst && dut.nyuzi.core_gen[0].core.dd_store_en)
      $display("[%0d] SQ enq addr=%07x paddr=%08x mask=%08x", cycles, dut.nyuzi.core_gen[0].core.dd_store_addr, dut.nyuzi.core_gen[0].core.dcache_data_stage.dt_request_paddr, dut.nyuzi.core_gen[0].core.dd_store_mask);
    if (trace && !rst && dut.nyuzi.ts_instruction_valid_w)
      $display("[%0d] ISSUE t%0d pc=%08x", cycles, dut.nyuzi.ts_thread_idx_w, dut.nyuzi.ts_instruction_w[141:110]);
    if (trace && !rst && (dut.nyuzi.of_suspend_thread_w != 0 || dut.nyuzi.of_resume_thread_w != 0 || dut.nyuzi.core_suspend_thread != 0 || dut.nyuzi.core_resume_thread != 0))
      $display("[%0d] of_susp=%b of_res=%b core_susp=%b core_res=%b thread_en=%b", cycles, dut.nyuzi.of_suspend_thread_w, dut.nyuzi.of_resume_thread_w, dut.nyuzi.core_suspend_thread, dut.nyuzi.core_resume_thread, dut.nyuzi.thread_en);
    if (trace && !rst && dut.nyuzi.of_instruction_valid_w)
      $display("[%0d] OF t%0d pc=%08x", cycles, dut.nyuzi.of_thread_idx_w, dut.nyuzi.of_instruction_w[141:110]);
    if (trace && !rst && dut.nyuzi.core_gen[0].core.ix_instruction_valid)
      $display("[%0d] IX pc=%08x", cycles, dut.nyuzi.core_gen[0].core.ix_instruction[141:110]);
    if (trace && !rst && dut.nyuzi.core_gen[0].core.dd_instruction_valid)
      $display("[%0d] DD pc=%08x", cycles, dut.nyuzi.core_gen[0].core.dd_instruction[141:110]);
    if (trace && !rst && dut.nyuzi.core_gen[0].core.l2i_ddata_update_en)
      $display("[%0d] L1D update way=%0d set=%0d", cycles, dut.nyuzi.core_gen[0].core.l2i_ddata_update_way, dut.nyuzi.core_gen[0].core.l2i_ddata_update_set);
    if (!rst && dut.nyuzi.adaptive_dcache_corr_error_event) corr_ev <= corr_ev + 1;
    if (!rst && dut.nyuzi.adaptive_dcache_uncorr_error_event) uncorr_ev <= uncorr_ev + 1;
    if (!rst && dut.nyuzi.mode_request_valid)
      $display("[%0d] MODE_REQ -> %0d (current %0d)", cycles, dut.nyuzi.mode_request_from_adaptive, dut.nyuzi.execution_mode);
    if (done_at != 0 && cycles >= done_at + drain && !io_out[35] == 0 && dut.axi_spi_master.state == 0) begin
      report(); dump(); $finish;
    end
    if (cycles >= max_cycles) begin
      $display("[%0d] TIMEOUT", cycles); report(); $finish;
    end
  end
  integer w, found, lane, bitn;
  reg [21:0] tg;
  reg [3:0] st;
  task inject(input [23:0] a, input [7:0] b, input dbl); begin
    found = -1;
    st = a[8:5]; tg = a[30:9];
    if (dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[0].line_valid[st] && dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[0].sram_tags.mem[st] == tg) found = 0;
    if (dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[1].line_valid[st] && dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[1].sram_tags.mem[st] == tg) found = 1;
    if (dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[2].line_valid[st] && dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[2].sram_tags.mem[st] == tg) found = 2;
    if (dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[3].line_valid[st] && dut.nyuzi.core_gen[0].core.dcache_tag_stage.way_tag_gen[3].sram_tags.mem[st] == tg) found = 3;
    if (found < 0) $display("[%0d] INJECT addr=%06x: line not in L1D", cycles, a);
    else begin
      lane = 7 - a[4:2]; bitn = lane * 32 + b;
      dut.nyuzi.core_gen[0].core.dcache_data_stage.l1d_data.mem[{found[1:0], st}][bitn] = ~dut.nyuzi.core_gen[0].core.dcache_data_stage.l1d_data.mem[{found[1:0], st}][bitn];
      if (dbl) dut.nyuzi.core_gen[0].core.dcache_data_stage.l1d_data.mem[{found[1:0], st}][bitn+1] = ~dut.nyuzi.core_gen[0].core.dcache_data_stage.l1d_data.mem[{found[1:0], st}][bitn+1];
      $display("[%0d] INJECT addr=%06x way=%0d set=%0d bit=%0d %s", cycles, a, found, st, b, dbl ? "DOUBLE" : "SINGLE");
    end
  end endtask
  // I/O write 0x208 (data = address): flip one bit of that line's copy in the L2 data SRAM.
  // Used to check the RESILIENT probe (L2 copy compared with FRAM).
  integer l2way, probe_err = 0;
  reg [6:0] l2set;
  reg [18:0] l2tag;
  task inject_l2(input [23:0] a); begin
    l2way = -1; l2set = a[11:5]; l2tag = {7'd0, a[23:12]};
    if (dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[0].sram_valid.mem[l2set] && dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[0].sram_tags.mem[l2set] == l2tag) l2way = 0;
    if (dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[1].sram_valid.mem[l2set] && dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[1].sram_tags.mem[l2set] == l2tag) l2way = 1;
    if (dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[2].sram_valid.mem[l2set] && dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[2].sram_tags.mem[l2set] == l2tag) l2way = 2;
    if (dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[3].sram_valid.mem[l2set] && dut.nyuzi.l2_cache.l2_cache_tag_stage.way_tags_gen[3].sram_tags.mem[l2set] == l2tag) l2way = 3;
    if (l2way < 0) $display("[%0d] INJECT_L2 addr=%06x: line not in L2", cycles, a);
    else begin
      dut.nyuzi.l2_cache.l2_cache_read_stage.sram_l2_data.mac0.mem[{l2way[1:0], l2set, 1'b0}][0] = ~dut.nyuzi.l2_cache.l2_cache_read_stage.sram_l2_data.mac0.mem[{l2way[1:0], l2set, 1'b0}][0];
      $display("[%0d] INJECT_L2 addr=%06x way=%0d set=%0d", cycles, a, l2way, l2set);
    end
  end endtask
  integer tlo, thi;
  initial begin if (!$value$plusargs("TLO=%d", tlo)) tlo = -1; if (!$value$plusargs("THI=%d", thi)) thi = -1; end
  always @(posedge clk) if (cycles >= tlo && cycles <= thi) begin
    if (dut.nyuzi.l2_cache.l2a_request_valid) $display("[%0d] L2A type=%0d ct=%0d addr=%07x fill=%0d walk=%0d", cycles, dut.nyuzi.l2_cache.l2a_request[605:603], dut.nyuzi.l2_cache.l2a_request[602], {dut.nyuzi.l2_cache.l2a_request[601:576],5'd0}, dut.nyuzi.l2_cache.l2a_l2_fill, dut.nyuzi.l2_cache.l2a_walk);
    if (dut.nyuzi.l2_cache.l2r_request_valid) $display("[%0d] L2R hit=%0d fill=%0d byp=%0d probe=%0d wb=%0d", cycles, dut.nyuzi.l2_cache.l2r_cache_hit, dut.nyuzi.l2_cache.l2r_l2_fill, dut.nyuzi.l2_cache.l2r_bypass_fill, dut.nyuzi.l2_cache.l2r_probe_check, dut.nyuzi.l2_cache.l2r_needs_writeback);
  end
  always @(posedge clk) if (dut.nyuzi.l2_probe_error) begin probe_err = probe_err + 1; $display("[%0d] PROBE_ERROR", cycles); end
  // Per-window report: one line each time a stats window or a RESILIENT probe window closes.
  integer last_win = 0, last_probe = 0;
  always @(posedge clk) begin
    if (dut.nyuzi.stats_window_valid) begin
      $display("[%0d] WINDOW mode=%0d cycles=%0d acc=%0d hit=%0d miss=%0d corr=%0d uncorr=%0d", cycles, dut.nyuzi.execution_mode,
        cycles - last_win, dut.nyuzi.stats_window_access_count, dut.nyuzi.stats_window_hit_count, dut.nyuzi.stats_window_miss_count,
        dut.nyuzi.stats_window_corrected_error_count, dut.nyuzi.stats_window_uncorrectable_error_count);
      last_win = cycles;
    end
    if (dut.nyuzi.probe_window_valid) begin
      $display("[%0d] PROBEWIN mode=%0d cycles=%0d acc=%0d corr=%0d uncorr=%0d", cycles, dut.nyuzi.execution_mode,
        cycles - last_probe, dut.nyuzi.probe_window_access_count, dut.nyuzi.probe_window_corrected_error_count, dut.nyuzi.probe_window_uncorrectable_error_count);
      last_probe = cycles;
    end
  end
  // +FORCEMODE=n holds the execution mode at n (0 NORMAL, 1 PROTECTED, 2 RESILIENT) for cost measurements.
  always @(negedge clk) if (force_mode >= 0) begin
    dut.nyuzi.mode_ctrl_tmr.emc0.execution_mode <= force_mode[1:0];
    dut.nyuzi.mode_ctrl_tmr.emc1.execution_mode <= force_mode[1:0];
    dut.nyuzi.mode_ctrl_tmr.emc2.execution_mode <= force_mode[1:0];
  end
  // I/O write 0x20C: upset one copy of the TMR mode controller.
  //   data[9:8] = copy (0-2), data[7:4] = target (0 mode register, 1 healthy-window counter), data[2:0] = bit.
  // The flip is applied on the following falling edge so the DUT's own clock edge cannot overwrite it.
  reg tmr_pend = 0;
  reg [31:0] tmr_data;
  integer tmr_flips = 0;
  reg last_mismatch = 0;
  always @(posedge clk) if (!rst && dut.nyuzi.io_write_en && dut.nyuzi.io_address[15:0] == 16'h020c) begin
    tmr_pend <= 1; tmr_data <= dut.nyuzi.io_write_data;
  end
  always @(negedge clk) if (tmr_pend) begin
    tmr_pend <= 0;
    tmr_flips <= tmr_flips + 1;
    case ({tmr_data[9:8], tmr_data[4]})
      3'b000: dut.nyuzi.mode_ctrl_tmr.emc0.execution_mode[tmr_data[0]] <= ~dut.nyuzi.mode_ctrl_tmr.emc0.execution_mode[tmr_data[0]];
      3'b010: dut.nyuzi.mode_ctrl_tmr.emc1.execution_mode[tmr_data[0]] <= ~dut.nyuzi.mode_ctrl_tmr.emc1.execution_mode[tmr_data[0]];
      3'b100: dut.nyuzi.mode_ctrl_tmr.emc2.execution_mode[tmr_data[0]] <= ~dut.nyuzi.mode_ctrl_tmr.emc2.execution_mode[tmr_data[0]];
      3'b001: dut.nyuzi.mode_ctrl_tmr.amm0.healthy_window_count[tmr_data[1:0]] <= ~dut.nyuzi.mode_ctrl_tmr.amm0.healthy_window_count[tmr_data[1:0]];
      3'b011: dut.nyuzi.mode_ctrl_tmr.amm1.healthy_window_count[tmr_data[1:0]] <= ~dut.nyuzi.mode_ctrl_tmr.amm1.healthy_window_count[tmr_data[1:0]];
      3'b101: dut.nyuzi.mode_ctrl_tmr.amm2.healthy_window_count[tmr_data[1:0]] <= ~dut.nyuzi.mode_ctrl_tmr.amm2.healthy_window_count[tmr_data[1:0]];
      default: ;
    endcase
    $display("[%0d] TMR_FLIP copy=%0d %s bit=%0d", cycles, tmr_data[9:8], tmr_data[4] ? "healthy_count" : "mode_reg", tmr_data[2:0]);
  end
  always @(posedge clk) if (!rst) begin
    last_mismatch <= dut.nyuzi.mode_ctrl_tmr.tmr_mismatch;
    if (dut.nyuzi.mode_ctrl_tmr.tmr_mismatch && !last_mismatch)
      $display("[%0d] TMR_MISMATCH modes=%0d,%0d,%0d voted=%0d healthy=%0d,%0d,%0d", cycles,
        dut.nyuzi.mode_ctrl_tmr.mode_0, dut.nyuzi.mode_ctrl_tmr.mode_1, dut.nyuzi.mode_ctrl_tmr.mode_2, dut.nyuzi.execution_mode,
        dut.nyuzi.mode_ctrl_tmr.healthy_0, dut.nyuzi.mode_ctrl_tmr.healthy_1, dut.nyuzi.mode_ctrl_tmr.healthy_2);
    if (!dut.nyuzi.mode_ctrl_tmr.tmr_mismatch && last_mismatch)
      $display("[%0d] TMR_RESYNC voted=%0d", cycles, dut.nyuzi.execution_mode);
  end
  task dump; begin
    for (di = 0; di < dump_len; di = di + 4)
      $display("FRAM %08x = %02x%02x%02x%02x", dump_addr + di, fram.mem[dump_addr+di+3], fram.mem[dump_addr+di+2], fram.mem[dump_addr+di+1], fram.mem[dump_addr+di]);
  end endtask
  task report; begin
    $display("SUMMARY cycles=%0d sck_edges=%0d fram_reads=%0d fram_writes=%0d io_writes=%0d mode=%0d irq=%b corr_ev=%0d uncorr_ev=%0d probe_err=%0d mosi_setup_viol=%0d",
      cycles, sck_edges, fram.reads, fram.writes, io_writes, dut.nyuzi.execution_mode, user_irq, corr_ev, uncorr_ev, probe_err, fram.setup_viol);
  end endtask
endmodule
