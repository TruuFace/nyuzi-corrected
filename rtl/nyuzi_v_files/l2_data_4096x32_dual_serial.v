/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* END AUTO L2 VERILATOR LINT WAIVERS */

// l2_data_4096x32_dual_serial.v
//
// Two CF_SRAM_4096x32 macros providing a 64-bit internal data path.
// A 256-bit Nyuzi L2 cache line is serialised as 4 x 64-bit beats.
// sram4096_lo supplies bits [31:0] of each beat.
// sram4096_hi supplies bits [63:32] of each beat.
//
// SRAM word address = {line_addr[9:0], beat[1:0]}  (12-bit → 4096 entries)
// Effective L2 data capacity: 2 x 16 KB = 32 KB
//
// State machine:
//   IDLE → RBEAT0-3 (read 4 beats) → RPOST (assert read_valid, capture write)
//        → WBEAT0-3 (write 4 beats, if write_en seen in RPOST) → IDLE
//
// busy is high in every state except IDLE.
// The caller must hold read_en stable until busy deasserts.
// write_en is sampled in RPOST only; it must come from a combinational
// path off l2r_request_valid so it is valid one cycle after read_valid fires.
//
// Both macros share address and control; dat_i/dat_o differ.
// reset is active-HIGH to match the rest of the Nyuzi RTL.

`default_nettype none

module l2_data_4096x32_dual_serial (
    input  wire         clk,
    input  wire         reset,      // active-HIGH

    // Read port
    input  wire         read_en,    // pulse: begin 4-beat read
    input  wire [9:0]   read_addr,  // {way[1:0], set[7:0]}
    output wire [255:0] read_data,  // assembled 256-bit cache line (reg output)
    output reg          read_valid, // 1-cycle pulse when read_data is valid

    // Write port (sampled in RPOST, one cycle after read_valid)
    input  wire         write_en,   // driven combinationally from l2u_write_en
    input  wire [9:0]   write_addr, // {way[1:0], set[7:0]}
    input  wire [255:0] write_data, // 256-bit cache line to write

    // Status
    output wire         busy        // high during any operation
);

    // -------------------------------------------------------------------
    // State encoding
    // -------------------------------------------------------------------
    localparam [3:0]
        ST_IDLE   = 4'd0,
        ST_RBEAT0 = 4'd1,
        ST_RBEAT1 = 4'd2,
        ST_RBEAT2 = 4'd3,
        ST_RBEAT3 = 4'd4,
        ST_RPOST  = 4'd5,
        ST_WBEAT0 = 4'd6,
        ST_WBEAT1 = 4'd7,
        ST_WBEAT2 = 4'd8,
        ST_WBEAT3 = 4'd9;

    reg [3:0] state;

    // -------------------------------------------------------------------
    // Latched operation parameters
    // -------------------------------------------------------------------
    reg [9:0]   lat_read_addr;
    reg [9:0]   lat_write_addr;
    reg [255:0] lat_write_data;

    // -------------------------------------------------------------------
    // Read data assembly register
    // -------------------------------------------------------------------
    reg [255:0] read_data_r;
    assign read_data = read_data_r;

    // -------------------------------------------------------------------
    // Beat index (combinational from state)
    // -------------------------------------------------------------------
    reg [1:0] beat;
    always @(*) begin
        case (state)
            ST_RBEAT0, ST_WBEAT0: beat = 2'd0;
            ST_RBEAT1, ST_WBEAT1: beat = 2'd1;
            ST_RBEAT2, ST_WBEAT2: beat = 2'd2;
            ST_RBEAT3, ST_WBEAT3: beat = 2'd3;
            default:              beat = 2'd0;
        endcase
    end

    // -------------------------------------------------------------------
    // Write data mux (case avoids variable-base part-select)
    // -------------------------------------------------------------------
    reg [31:0] wdat_lo, wdat_hi;
    always @(*) begin
        case (beat)
            2'd0: begin wdat_lo = lat_write_data[31:0];    wdat_hi = lat_write_data[63:32];   end
            2'd1: begin wdat_lo = lat_write_data[95:64];   wdat_hi = lat_write_data[127:96];  end
            2'd2: begin wdat_lo = lat_write_data[159:128]; wdat_hi = lat_write_data[191:160]; end
            2'd3: begin wdat_lo = lat_write_data[223:192]; wdat_hi = lat_write_data[255:224]; end
            default: begin wdat_lo = 32'b0; wdat_hi = 32'b0; end
        endcase
    end

    // -------------------------------------------------------------------
    // Wishbone control signals
    // -------------------------------------------------------------------
    reg         wbs_cyc, wbs_stb, wbs_we;
    reg [31:0]  wbs_adr;
    reg [31:0]  wbs_dat_lo_r, wbs_dat_hi_r;
    wire [31:0] wbs_q_lo, wbs_q_hi;
    wire        wbs_ack_lo, wbs_ack_hi;
    wire        wbs_ack;
    assign wbs_ack = wbs_ack_lo & wbs_ack_hi;

    always @(*) begin
        wbs_cyc      = 1'b0;
        wbs_stb      = 1'b0;
        wbs_we       = 1'b0;
        wbs_adr      = 32'b0;
        wbs_dat_lo_r = 32'b0;
        wbs_dat_hi_r = 32'b0;
        case (state)
            ST_RBEAT0, ST_RBEAT1, ST_RBEAT2, ST_RBEAT3: begin
                wbs_cyc = 1'b1;
                wbs_stb = 1'b1;
                wbs_we  = 1'b0;
                // Word address = {line_addr[9:0], beat[1:0]} → 12 bits
                wbs_adr = {20'b0, lat_read_addr, beat};
            end
            ST_WBEAT0, ST_WBEAT1, ST_WBEAT2, ST_WBEAT3: begin
                wbs_cyc      = 1'b1;
                wbs_stb      = 1'b1;
                wbs_we       = 1'b1;
                wbs_adr      = {20'b0, lat_write_addr, beat};
                wbs_dat_lo_r = wdat_lo;
                wbs_dat_hi_r = wdat_hi;
            end
            default: begin end
        endcase
    end

    // -------------------------------------------------------------------
    // State machine + data assembly
    // -------------------------------------------------------------------
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state          <= ST_IDLE;
            read_data_r    <= 256'b0;
            read_valid     <= 1'b0;
            lat_read_addr  <= 10'b0;
            lat_write_addr <= 10'b0;
            lat_write_data <= 256'b0;
        end else begin
            read_valid <= 1'b0;     // default: deasserted

            case (state)
                ST_IDLE: begin
                    if (read_en) begin
                        lat_read_addr <= read_addr;
                        state <= ST_RBEAT0;
                    end else if (write_en) begin
                        // Standalone write (cache invalidation / resilient bypass)
                        lat_write_addr <= write_addr;
                        lat_write_data <= write_data;
                        state <= ST_WBEAT0;
                    end
                end

                ST_RBEAT0: if (wbs_ack) begin
                    read_data_r[63:0]   <= {wbs_q_hi, wbs_q_lo};
                    state <= ST_RBEAT1;
                end
                ST_RBEAT1: if (wbs_ack) begin
                    read_data_r[127:64]  <= {wbs_q_hi, wbs_q_lo};
                    state <= ST_RBEAT2;
                end
                ST_RBEAT2: if (wbs_ack) begin
                    read_data_r[191:128] <= {wbs_q_hi, wbs_q_lo};
                    state <= ST_RBEAT3;
                end
                ST_RBEAT3: if (wbs_ack) begin
                    read_data_r[255:192] <= {wbs_q_hi, wbs_q_lo};
                    read_valid <= 1'b1;
                    state <= ST_RPOST;
                end

                // RPOST: read_valid just fired. write_en is now valid
                // (combinational from l2r_request_valid which became 1 this cycle).
                ST_RPOST: begin
                    if (write_en) begin
                        lat_write_addr <= write_addr;
                        lat_write_data <= write_data;
                        state <= ST_WBEAT0;
                    end else begin
                        state <= ST_IDLE;
                    end
                end

                ST_WBEAT0: if (wbs_ack) state <= ST_WBEAT1;
                ST_WBEAT1: if (wbs_ack) state <= ST_WBEAT2;
                ST_WBEAT2: if (wbs_ack) state <= ST_WBEAT3;
                ST_WBEAT3: if (wbs_ack) state <= ST_IDLE;

                default: state <= ST_IDLE;
            endcase
        end
    end

    // -------------------------------------------------------------------
    // busy
    // -------------------------------------------------------------------
    assign busy = (state != ST_IDLE);

    // -------------------------------------------------------------------
    // SRAM macro instances
    // CF_SRAM_4096x32 Wishbone port names confirmed from blackbox:
    //   wb_clk_i, wb_rst_i, wbs_ack_o, wbs_cyc_i, wbs_stb_i, wbs_we_i,
    //   wbs_adr_i [31:0], wbs_dat_i [31:0], wbs_dat_o [31:0], wbs_sel_i [3:0]
    // -------------------------------------------------------------------
    CF_SRAM_4096x32 sram4096_lo (
        .VGND     (1'b0),
        .VPWR     (1'b1),
        .wb_clk_i (clk),
        .wb_rst_i (reset),
        .wbs_ack_o(wbs_ack_lo),
        .wbs_cyc_i(wbs_cyc),
        .wbs_stb_i(wbs_stb),
        .wbs_we_i (wbs_we),
        .wbs_adr_i(wbs_adr),
        .wbs_dat_i(wbs_dat_lo_r),
        .wbs_dat_o(wbs_q_lo),
        .wbs_sel_i(4'b1111)
    );

    CF_SRAM_4096x32 sram4096_hi (
        .VGND     (1'b0),
        .VPWR     (1'b1),
        .wb_clk_i (clk),
        .wb_rst_i (reset),
        .wbs_ack_o(wbs_ack_hi),
        .wbs_cyc_i(wbs_cyc),
        .wbs_stb_i(wbs_stb),
        .wbs_we_i (wbs_we),
        .wbs_adr_i(wbs_adr),
        .wbs_dat_i(wbs_dat_hi_r),
        .wbs_dat_o(wbs_q_hi),
        .wbs_sel_i(4'b1111)
    );

endmodule

`default_nettype wire
