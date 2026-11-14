/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* END AUTO L2 VERILATOR LINT WAIVERS */

// l2_data_1024x32_quad.v
//
// Four CF_SRAM_1024x32 macros providing a 128-bit internal data path.
// A 256-bit Nyuzi L2 cache line is transferred as 2 x 128-bit beats.
//
// mac0: bits [31:0]    mac1: bits [63:32]
// mac2: bits [95:64]   mac3: bits [127:96]
//
// SRAM word address = {line_addr[8:0], beat[0]}  (10 bits -> 1024 entries)
// Effective L2 data capacity: 4 x 4KB = 16 KB
// Read latency: 3 cycles (cmd beat0, cmd beat1 + capture beat0, capture beat1 + valid)
// Write latency: 2 cycles
//
// Interface identical to l2_data_4096x32_dual_serial except:
//   read_addr/write_addr are 9 bits (128 sets x 4 ways)
//
// reset is active-HIGH.

`default_nettype none

module l2_data_1024x32_quad (
    input  wire         clk,
    input  wire         reset,

    // Read port
    input  wire         read_en,
    input  wire [8:0]   read_addr,
    output wire [255:0] read_data,
    output reg          read_valid,

    // Write port
    input  wire         write_en,
    input  wire [8:0]   write_addr,
    input  wire [255:0] write_data,

    // Status
    output wire         busy
);

    // -----------------------------------------------------------------------
    // State encoding
    // -----------------------------------------------------------------------
    localparam [3:0]
        ST_IDLE   = 4'd0,
        ST_RCMD0  = 4'd1,   // issue read addr beat 0
        ST_RCMD1  = 4'd2,   // issue read addr beat 1; capture beat 0 output
        ST_RPOST  = 4'd3,   // capture beat 1 output; assert read_valid
        ST_WBEAT0 = 4'd4,   // write beat 0
        ST_WBEAT1 = 4'd5;   // write beat 1

    reg [3:0] state;

    // Latched parameters
    reg [8:0]   lat_read_addr;
    reg [8:0]   lat_write_addr;
    reg [255:0] lat_write_data;

    // Read assembly
    reg [255:0] read_data_r;
    assign read_data = read_data_r;

    // -----------------------------------------------------------------------
    // SRAM control
    // -----------------------------------------------------------------------
    reg         sram_en;
    reg         sram_rwb;       // 1=read, 0=write
    reg [9:0]   sram_ad;
    reg [31:0]  sram_di0, sram_di1, sram_di2, sram_di3;
    wire [31:0] sram_do0, sram_do1, sram_do2, sram_do3;

    // -----------------------------------------------------------------------
    // State machine
    // -----------------------------------------------------------------------
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state          <= ST_IDLE;
            read_data_r    <= 256'b0;
            read_valid     <= 1'b0;
            lat_read_addr  <= 9'b0;
            lat_write_addr <= 9'b0;
            lat_write_data <= 256'b0;
        end else begin
            read_valid <= 1'b0;

            case (state)
                ST_IDLE: begin
                    if (read_en) begin
                        lat_read_addr <= read_addr;
                        state <= ST_RCMD0;
                    end else if (write_en) begin
                        lat_write_addr <= write_addr;
                        lat_write_data <= write_data;
                        state <= ST_WBEAT0;
                    end
                end

                ST_RCMD0: state <= ST_RCMD1;  // addr beat 0 issued, wait for output

                ST_RCMD1: begin
                    // Capture beat 0 output (available this cycle)
                    read_data_r[127:0] <= {sram_do3, sram_do2, sram_do1, sram_do0};
                    state <= ST_RPOST;
                end

                ST_RPOST: begin
                    // Capture beat 1 output
                    read_data_r[255:128] <= {sram_do3, sram_do2, sram_do1, sram_do0};
                    read_valid <= 1'b1;
                    if (write_en) begin
                        lat_write_addr <= write_addr;
                        lat_write_data <= write_data;
                        state <= ST_WBEAT0;
                    end else begin
                        state <= ST_IDLE;
                    end
                end

                ST_WBEAT0: state <= ST_WBEAT1;
                ST_WBEAT1: state <= ST_IDLE;

                default: state <= ST_IDLE;
            endcase
        end
    end

    // -----------------------------------------------------------------------
    // SRAM control combinational
    // -----------------------------------------------------------------------
    always @(*) begin
        sram_en   = 1'b0;
        sram_rwb  = 1'b1;
        sram_ad   = 10'b0;
        sram_di0  = 32'b0;
        sram_di1  = 32'b0;
        sram_di2  = 32'b0;
        sram_di3  = 32'b0;

        case (state)
            ST_RCMD0: begin
                sram_en  = 1'b1;
                sram_rwb = 1'b1;
                sram_ad  = {lat_read_addr, 1'b0};
            end
            ST_RCMD1: begin
                sram_en  = 1'b1;
                sram_rwb = 1'b1;
                sram_ad  = {lat_read_addr, 1'b1};
            end
            ST_WBEAT0: begin
                sram_en  = 1'b1;
                sram_rwb = 1'b0;
                sram_ad  = {lat_write_addr, 1'b0};
                sram_di0 = lat_write_data[31:0];
                sram_di1 = lat_write_data[63:32];
                sram_di2 = lat_write_data[95:64];
                sram_di3 = lat_write_data[127:96];
            end
            ST_WBEAT1: begin
                sram_en  = 1'b1;
                sram_rwb = 1'b0;
                sram_ad  = {lat_write_addr, 1'b1};
                sram_di0 = lat_write_data[159:128];
                sram_di1 = lat_write_data[191:160];
                sram_di2 = lat_write_data[223:192];
                sram_di3 = lat_write_data[255:224];
            end
            default: begin end
        endcase
    end

    assign busy = (state != ST_IDLE);

    wire scanout0, scanout1, scanout2, scanout3;
    supply1 pwr_vdd;
    supply0 pwr_gnd;


    // -----------------------------------------------------------------------
    // Macro instantiations
    // CF_SRAM_1024x32 ports: AD[9:0], DI[31:0], DO[31:0], EN, R_WB,
    //                        BEN[31:0], CLKin, + power pins
    // -----------------------------------------------------------------------
    CF_SRAM_1024x32 mac0 (
        .DO(sram_do0), .AD(sram_ad), .DI(sram_di0),
        .EN(sram_en), .R_WB(sram_rwb), .BEN(32'hffffffff), .CLKin(clk),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .ScanOutCC(scanout0),
        .vgnd(pwr_gnd), .vnb(pwr_gnd), .vpb(pwr_vdd),
        .vpwra(pwr_vdd), .vpwrac(pwr_vdd), .vpwrm(pwr_vdd), .vpwrp(pwr_vdd), .vpwrpc(pwr_vdd)
    );
    CF_SRAM_1024x32 mac1 (
        .DO(sram_do1), .AD(sram_ad), .DI(sram_di1),
        .EN(sram_en), .R_WB(sram_rwb), .BEN(32'hffffffff), .CLKin(clk),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .ScanOutCC(scanout1),
        .vgnd(pwr_gnd), .vnb(pwr_gnd), .vpb(pwr_vdd),
        .vpwra(pwr_vdd), .vpwrac(pwr_vdd), .vpwrm(pwr_vdd), .vpwrp(pwr_vdd), .vpwrpc(pwr_vdd)
    );
    CF_SRAM_1024x32 mac2 (
        .DO(sram_do2), .AD(sram_ad), .DI(sram_di2),
        .EN(sram_en), .R_WB(sram_rwb), .BEN(32'hffffffff), .CLKin(clk),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .ScanOutCC(scanout2),
        .vgnd(pwr_gnd), .vnb(pwr_gnd), .vpb(pwr_vdd),
        .vpwra(pwr_vdd), .vpwrac(pwr_vdd), .vpwrm(pwr_vdd), .vpwrp(pwr_vdd), .vpwrpc(pwr_vdd)
    );
    CF_SRAM_1024x32 mac3 (
        .DO(sram_do3), .AD(sram_ad), .DI(sram_di3),
        .EN(sram_en), .R_WB(sram_rwb), .BEN(32'hffffffff), .CLKin(clk),
        .ScanInCC(1'b0), .ScanInDL(1'b0), .ScanInDR(1'b0),
        .SM(1'b0), .TM(1'b0), .WLBI(1'b0), .WLOFF(1'b0),
        .ScanOutCC(scanout3),
        .vgnd(pwr_gnd), .vnb(pwr_gnd), .vpb(pwr_vdd),
        .vpwra(pwr_vdd), .vpwrac(pwr_vdd), .vpwrm(pwr_vdd), .vpwrp(pwr_vdd), .vpwrpc(pwr_vdd)
    );

endmodule

`default_nettype wire
