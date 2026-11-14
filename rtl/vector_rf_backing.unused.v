`default_nettype none
// vector_rf_backing.v
// SRAM-backed vector register file for Nyuzi GPGPU
// 2x CF_SRAM_1024x32: addr = {thread[2:0], reg[4:0], lane[2:0]} = 10 bits
// SRAM0 = even lanes (0,2,4,6), SRAM1 = odd lanes (1,3,5,7)
// Read:  4 cycles per register (2 lanes/cycle), thread suspended during refill
// Write: write-through, 4 cycles to drain pending-write buffer
// Pending-write buffer: per-thread, bypasses SRAM on RAW hazard
module vector_rf_backing (
    input  wire         clk,
    input  wire         reset,
    inout  wire         vccd1,
    inout  wire         vssd1,

    // Read port 1
    input  wire         rd1_en,
    input  wire [2:0]   rd1_thread,
    input  wire [4:0]   rd1_reg,
    output reg  [255:0] rd1_data,
    output wire         rd1_busy,

    // Read port 2
    input  wire         rd2_en,
    input  wire [2:0]   rd2_thread,
    input  wire [4:0]   rd2_reg,
    output reg  [255:0] rd2_data,
    output wire         rd2_busy,

    // Write port (write-through from writeback)
    input  wire         wr_en,
    input  wire [2:0]   wr_thread,
    input  wire [4:0]   wr_reg,
    input  wire [7:0]   wr_mask,
    input  wire [255:0] wr_data
);

    localparam NUM_THREADS = 8;
    localparam NUM_LANES   = 8;

    // ---------------------------------------------------------------
    // Pending-write buffer: one entry per thread
    // ---------------------------------------------------------------
    reg          pwb_valid [0:NUM_THREADS-1];
    reg  [4:0]   pwb_reg   [0:NUM_THREADS-1];
    reg  [255:0] pwb_data  [0:NUM_THREADS-1];

    integer t;
    always @(posedge clk or posedge reset) begin : pwb_proc
        integer l;
        if (reset) begin
            for (t = 0; t < NUM_THREADS; t = t + 1)
                pwb_valid[t] <= 1'b0;
        end else begin
            // New write: latch into pwb immediately
            if (wr_en) begin
                pwb_valid[wr_thread] <= 1'b1;
                pwb_reg[wr_thread]   <= wr_reg;
                for (l = 0; l < NUM_LANES; l = l + 1)
                    if (wr_mask[l])
                        pwb_data[wr_thread][l*32 +: 32] <= wr_data[l*32 +: 32];
            end
            // Clear after SRAM write completes, unless new write arriving same cycle
            if (wr_active && (wr_phase == 2'd3) &&
                !(wr_en && wr_thread == wr_thread_r))
                pwb_valid[wr_thread_r] <= 1'b0;
        end
    end

    // ---------------------------------------------------------------
    // SRAM write FSM: drain pwb over 4 cycles
    // ---------------------------------------------------------------
    reg        wr_active;
    reg [1:0]  wr_phase;
    reg [2:0]  wr_thread_r;
    reg [4:0]  wr_reg_r;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            wr_active <= 1'b0;
            wr_phase  <= 2'd0;
        end else begin
            if (!wr_active && wr_en) begin
                wr_active   <= 1'b1;
                wr_phase    <= 2'd0;
                wr_thread_r <= wr_thread;
                wr_reg_r    <= wr_reg;
            end else if (wr_active) begin
                if (wr_phase == 2'd3)
                    wr_active <= 1'b0;
                else
                    wr_phase <= wr_phase + 2'd1;
            end
        end
    end

    // Write data mux: select lane pair by wr_phase (fixed width, no variable bit select)
    reg [31:0] sram0_wdata, sram1_wdata;
    always @(*) begin
        case (wr_phase)
            2'd0: begin sram0_wdata = pwb_data[wr_thread_r][31:0];   sram1_wdata = pwb_data[wr_thread_r][63:32];   end
            2'd1: begin sram0_wdata = pwb_data[wr_thread_r][95:64];  sram1_wdata = pwb_data[wr_thread_r][127:96];  end
            2'd2: begin sram0_wdata = pwb_data[wr_thread_r][159:128];sram1_wdata = pwb_data[wr_thread_r][191:160]; end
            2'd3: begin sram0_wdata = pwb_data[wr_thread_r][223:192];sram1_wdata = pwb_data[wr_thread_r][255:224]; end
            default: begin sram0_wdata = 32'b0; sram1_wdata = 32'b0; end
        endcase
    end

    // ---------------------------------------------------------------
    // Read FSM: 9 states (0=idle, 1-4=rd1, 5-8=rd2)
    // Each state reads one lane pair (even via SRAM0, odd via SRAM1)
    // ---------------------------------------------------------------
    reg [3:0]  rd_phase;
    reg [2:0]  rd1_thread_r, rd2_thread_r;
    reg [4:0]  rd1_reg_r,    rd2_reg_r;
    reg        rd2_pending;
    reg [255:0] rd1_acc, rd2_acc;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            rd_phase    <= 4'd0;
            rd2_pending <= 1'b0;
        end else begin
            case (rd_phase)
            4'd0: begin
                if (rd1_en) begin
                    if (pwb_valid[rd1_thread] && pwb_reg[rd1_thread] == rd1_reg) begin
                        // rd1 bypass from pwb
                        rd1_data <= pwb_data[rd1_thread];
                        if (rd2_en) begin
                            if (pwb_valid[rd2_thread] && pwb_reg[rd2_thread] == rd2_reg)
                                rd2_data <= pwb_data[rd2_thread];
                            else begin
                                rd_phase     <= 4'd5;
                                rd2_thread_r <= rd2_thread;
                                rd2_reg_r    <= rd2_reg;
                            end
                        end
                    end else begin
                        // rd1 needs SRAM
                        rd_phase     <= 4'd1;
                        rd1_thread_r <= rd1_thread;
                        rd1_reg_r    <= rd1_reg;
                        if (rd2_en) begin
                            rd2_pending  <= 1'b1;
                            rd2_thread_r <= rd2_thread;
                            rd2_reg_r    <= rd2_reg;
                        end else
                            rd2_pending <= 1'b0;
                    end
                end else if (rd2_en) begin
                    if (pwb_valid[rd2_thread] && pwb_reg[rd2_thread] == rd2_reg)
                        rd2_data <= pwb_data[rd2_thread];
                    else begin
                        rd_phase     <= 4'd5;
                        rd2_thread_r <= rd2_thread;
                        rd2_reg_r    <= rd2_reg;
                    end
                end
            end
            // rd1 accumulate lane pairs
            4'd1: begin rd1_acc[63:0]    <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd2; end
            4'd2: begin rd1_acc[127:64]  <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd3; end
            4'd3: begin rd1_acc[191:128] <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd4; end
            4'd4: begin
                rd1_data <= {sram1_rdata, sram0_rdata, rd1_acc[191:0]};
                if (rd2_pending) begin
                    if (pwb_valid[rd2_thread_r] && pwb_reg[rd2_thread_r] == rd2_reg_r) begin
                        rd2_data    <= pwb_data[rd2_thread_r];
                        rd2_pending <= 1'b0;
                        rd_phase    <= 4'd0;
                    end else begin
                        rd_phase    <= 4'd5;
                        rd2_pending <= 1'b0;
                    end
                end else
                    rd_phase <= 4'd0;
            end
            // rd2 accumulate lane pairs
            4'd5: begin rd2_acc[63:0]    <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd6; end
            4'd6: begin rd2_acc[127:64]  <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd7; end
            4'd7: begin rd2_acc[191:128] <= {sram1_rdata, sram0_rdata}; rd_phase <= 4'd8; end
            4'd8: begin
                rd2_data <= {sram1_rdata, sram0_rdata, rd2_acc[191:0]};
                rd_phase <= 4'd0;
            end
            default: rd_phase <= 4'd0;
            endcase
        end
    end

    assign rd1_busy = (rd_phase >= 4'd1 && rd_phase <= 4'd4);
    assign rd2_busy = (rd_phase >= 4'd5 && rd_phase <= 4'd8) || rd2_pending;

    // ---------------------------------------------------------------
    // SRAM address/control mux
    // rd phases 1-4: lane pairs 0-3 for rd1
    // rd phases 5-8: lane pairs 0-3 for rd2
    // wr phases 0-3: lane pairs 0-3 for write
    // Lane pair index = (rd_phase - 1) & 3 for reads, wr_phase for writes
    // ---------------------------------------------------------------
    wire        rd_active_now = (rd_phase >= 4'd1 && rd_phase <= 4'd8);
    wire        doing_rd2     = (rd_phase >= 4'd5);

    // Lane pair: phases 1,5->0  2,6->1  3,7->2  4,8->3
    wire [1:0]  rd_lane_pair  = rd_phase[1:0] - 2'd1; // works for both rd1 and rd2

    wire [1:0]  active_lp = rd_active_now ? rd_lane_pair : wr_phase;
    wire [2:0]  active_th = rd_active_now ? (doing_rd2 ? rd2_thread_r : rd1_thread_r) : wr_thread_r;
    wire [4:0]  active_rg = rd_active_now ? (doing_rd2 ? rd2_reg_r    : rd1_reg_r)    : wr_reg_r;

    wire [9:0]  sram0_addr = {active_th, active_rg, active_lp, 1'b0}; // even lane
    wire [9:0]  sram1_addr = {active_th, active_rg, active_lp, 1'b1}; // odd lane

    wire        sram_wr = wr_active && !rd_active_now;
    wire        sram_en = rd_active_now || wr_active;

    wire [31:0] sram0_rdata;
    wire [31:0] sram1_rdata;
    wire        sram0_scan_out, sram1_scan_out;

    // ---------------------------------------------------------------
    // CF_SRAM_1024x32 instances
    // ---------------------------------------------------------------
    CF_SRAM_1024x32 sram0 (
        .DO(sram0_rdata), .ScanOutCC(sram0_scan_out),
        .AD(sram0_addr), .BEN(32'hffffffff),
        .CLKin(clk), .DI(sram0_wdata),
        .EN(sram_en), .R_WB(~sram_wr),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .vgnd(vssd1), .vnb(vssd1), .vpb(vccd1),
        .vpwra(vccd1), .vpwrac(vccd1), .vpwrm(vccd1),
        .vpwrp(vccd1), .vpwrpc(vccd1)
    );

    CF_SRAM_1024x32 sram1 (
        .DO(sram1_rdata), .ScanOutCC(sram1_scan_out),
        .AD(sram1_addr), .BEN(32'hffffffff),
        .CLKin(clk), .DI(sram1_wdata),
        .EN(sram_en), .R_WB(~sram_wr),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .vgnd(vssd1), .vnb(vssd1), .vpb(vccd1),
        .vpwra(vccd1), .vpwrac(vccd1), .vpwrm(vccd1),
        .vpwrp(vccd1), .vpwrpc(vccd1)
    );

endmodule
`default_nettype wire
