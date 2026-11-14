// SPDX-License-Identifier: Apache-2.0
`default_nettype none

module user_project_wrapper #(
    parameter BITS = 32
) (
`ifdef USE_POWER_PINS
    inout vdda1,
    inout vdda2,
    inout vssa1,
    inout vssa2,
    inout vccd1,
    inout vccd2,
    inout vssd1,
    inout vssd2,
`endif
    // Wishbone
    input wb_clk_i,
    input wb_rst_i,
    input wbs_stb_i,
    input wbs_cyc_i,
    input wbs_we_i,
    input [3:0] wbs_sel_i,
    input [31:0] wbs_dat_i,
    input [31:0] wbs_adr_i,
    output wbs_ack_o,
    output [31:0] wbs_dat_o,

    // Logic Analyzer
    input  [127:0] la_data_in,
    output [127:0] la_data_out,
    input  [127:0] la_oenb,

    // IOs
    input  [`MPRJ_IO_PADS-1:0] io_in,
    output [`MPRJ_IO_PADS-1:0] io_out,
    output [`MPRJ_IO_PADS-1:0] io_oeb,

    // Analog
    inout [`MPRJ_IO_PADS-10:0] analog_io,

    // Independent clock
    input user_clock2,

    // IRQ
    output [2:0] user_irq
);

    // -----------------------------------------------------------------------
    // SPI pin assignments (GPIO 32-35, west side)
    // 32: SCK  (output)
    // 33: MOSI (output)
    // 34: MISO (input)
    // 35: CS_N (output)
    // -----------------------------------------------------------------------
    wire spi_sck;
    wire uncorr_error_sig;
    wire mode_change_sig;
    wire mode_resilient_sig;
    wire spi_mosi;
    wire spi_miso;
    wire spi_cs_n;

    // AXI wires between nyuzi and axi_spi_master
    wire [31:0] axi_m_awaddr;
    wire [7:0]  axi_m_awlen;
    wire [2:0]  axi_m_awprot;
    wire        axi_m_awvalid;
    wire        axi_s_awready;
    wire [31:0] axi_m_wdata;
    wire        axi_m_wlast;
    wire        axi_m_wvalid;
    wire        axi_s_wready;
    wire        axi_s_bvalid;
    wire        axi_m_bready;
    wire [31:0] axi_m_araddr;
    wire [7:0]  axi_m_arlen;
    wire [2:0]  axi_m_arprot;
    wire        axi_m_arvalid;
    wire        axi_s_arready;
    wire [31:0] axi_s_rdata;
    wire        axi_s_rvalid;
    wire        axi_m_rready;
    wire        axi_m_aclk;
    wire        axi_m_aresetn;

    // IO interconnect wires
    wire        io_write_en;
    wire        io_read_en;
    wire [31:0] io_address;
    wire [31:0] io_write_data;
    wire [31:0] io_read_data;

    // Unused outputs
    assign wbs_ack_o    = 1'b0;
    assign wbs_dat_o    = 32'b0;
    assign la_data_out  = 128'b0;
    // user_irq[0] = uncorrectable ECC error
    // user_irq[1] = mode change triggered
    // user_irq[2] = resilient mode active
    assign user_irq = {mode_resilient_sig, mode_change_sig, uncorr_error_sig};

    // Default all GPIO to input except SPI pins
    // SPI GPIO connections (GPIO 32=SCK, 33=MOSI, 34=MISO, 35=CS_N)
    assign spi_miso = io_in[34];

    genvar i;
    generate
        for (i = 0; i < `MPRJ_IO_PADS; i = i + 1) begin : io_assign
            if (i == 32) begin
                assign io_out[i] = spi_sck;
                assign io_oeb[i] = 1'b0;
            end else if (i == 33) begin
                assign io_out[i] = spi_mosi;
                assign io_oeb[i] = 1'b0;
            end else if (i == 34) begin
                assign io_out[i] = 1'b0;
                assign io_oeb[i] = 1'b1;
            end else if (i == 35) begin
                assign io_out[i] = spi_cs_n;
                assign io_oeb[i] = 1'b0;
            end else begin
                assign io_out[i] = 1'b0;
                assign io_oeb[i] = 1'b1;
            end
        end
    endgenerate

    // IO read data — tie to 0 for now (no external IO peripheral)
    assign io_read_data = 32'b0;

    // -----------------------------------------------------------------------
    // Nyuzi processor
    // -----------------------------------------------------------------------
    nyuzi nyuzi (
`ifdef USE_POWER_PINS
        .vccd1(vccd1),
        .vssd1(vssd1),
`endif
        .clk(user_clock2),
        .reset(wb_rst_i),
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
        .io_write_en(io_write_en),
        .io_read_en(io_read_en),
        .io_address(io_address),
        .io_write_data(io_write_data),
        .io_read_data(io_read_data),
        .jtag_tck(1'b0),
        .jtag_trst_n(1'b1),
        .jtag_tdi(1'b0),
        .jtag_tms(1'b0),
        .jtag_tdo(),
        .interrupt_req(16'b0),
        .adaptive_uncorr_error_out(uncorr_error_sig),
        .mode_change_out(mode_change_sig),
        .mode_resilient_out(mode_resilient_sig)
    );

    // -----------------------------------------------------------------------
    // AXI SPI Master — bridges L2 AXI bus to off-chip FRAM
    // -----------------------------------------------------------------------
    axi_spi_master #(.CLK_DIV(2)) axi_spi_master (
        .clk(user_clock2),
        .reset(wb_rst_i),
        .axi_s_awaddr(axi_m_awaddr),
        .axi_s_awvalid(axi_m_awvalid),
        .axi_m_awready(axi_s_awready),
        .axi_s_wdata(axi_m_wdata),
        .axi_s_wvalid(axi_m_wvalid),
        .axi_m_wready(axi_s_wready),
        .axi_m_bvalid(axi_s_bvalid),
        .axi_s_bready(axi_m_bready),
        .axi_s_araddr(axi_m_araddr),
        .axi_s_arvalid(axi_m_arvalid),
        .axi_m_arready(axi_s_arready),
        .axi_m_rdata(axi_s_rdata),
        .axi_m_rvalid(axi_s_rvalid),
        .axi_s_rready(axi_m_rready),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_cs_n)
    );

endmodule
`default_nettype wire
