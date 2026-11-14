`default_nettype none
module axi_spi_master (
    clk,
    reset,
    axi_s_awaddr,
    axi_s_awvalid,
    axi_m_awready,
    axi_s_wdata,
    axi_s_wvalid,
    axi_m_wready,
    axi_m_bvalid,
    axi_s_bready,
    axi_s_araddr,
    axi_s_arvalid,
    axi_m_arready,
    axi_m_rdata,
    axi_m_rvalid,
    axi_s_rready,
    spi_sck,
    spi_mosi,
    spi_miso,
    spi_cs_n
);
    parameter CLK_DIV = 4;
    parameter BURST_WORDS = 8;

    input wire clk;
    input wire reset;
    input wire [31:0] axi_s_awaddr;
    input wire axi_s_awvalid;
    output wire axi_m_awready;
    input wire [31:0] axi_s_wdata;
    input wire axi_s_wvalid;
    output wire axi_m_wready;
    output reg axi_m_bvalid;
    input wire axi_s_bready;
    input wire [31:0] axi_s_araddr;
    input wire axi_s_arvalid;
    output wire axi_m_arready;
    output reg [31:0] axi_m_rdata;
    output reg axi_m_rvalid;
    input wire axi_s_rready;
    output reg spi_sck;
    output reg spi_mosi;
    input wire spi_miso;
    output reg spi_cs_n;

    localparam FRAM_WREN  = 8'h06;
    localparam FRAM_WRITE = 8'h02;
    localparam FRAM_READ  = 8'h03;

    localparam [3:0]
        IDLE     = 4'd0,
        WREN     = 4'd1,
        CMD      = 4'd2,
        ADDR2    = 4'd3,
        ADDR1    = 4'd4,
        ADDR0    = 4'd5,
        DATA_SPI = 4'd6,
        RD_RESP  = 4'd7,
        DONE     = 4'd8,
        WR_BURST = 4'd9;

    reg [3:0]   state;
    reg [31:0]  addr_reg;
    reg         is_write;
    reg [7:0]   spi_shift;
    reg [7:0]   spi_rx;
    reg [2:0]   bit_cnt;
    reg [7:0]   clk_div_cnt;
    reg         spi_clk_en;
    reg         spi_clk_phase;

    // Burst buffer — holds full 256-bit cache line
    reg [31:0]  burst_buf [0:BURST_WORDS-1];
    reg [2:0]   burst_word;   // which 32-bit word we're on (0-7)
    reg [1:0]   byte_idx;     // which byte within word (0-3)
    reg [2:0]   wr_beat;      // AXI write beat counter

    integer i;

    // Clock divider
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            clk_div_cnt <= 8'd0;
            spi_clk_en  <= 1'b0;
        end else begin
            spi_clk_en <= 1'b0;
            if (clk_div_cnt == (CLK_DIV - 1)) begin
                clk_div_cnt <= 8'd0;
                spi_clk_en  <= 1'b1;
            end else
                clk_div_cnt <= clk_div_cnt + 1'b1;
        end
    end

    // Handshake signals
    assign axi_m_awready = (state == IDLE) && !is_write;
    assign axi_m_wready  = (state == WR_BURST);
    assign axi_m_arready = (state == IDLE) && !axi_s_awvalid;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state         <= IDLE;
            spi_cs_n      <= 1'b1;
            spi_sck       <= 1'b0;
            spi_mosi      <= 1'b0;
            axi_m_bvalid  <= 1'b0;
            axi_m_rvalid  <= 1'b0;
            axi_m_rdata   <= 32'b0;
            bit_cnt       <= 3'd7;
            burst_word    <= 3'd0;
            byte_idx      <= 2'd0;
            wr_beat       <= 3'd0;
            is_write      <= 1'b0;
            spi_clk_phase <= 1'b0;
            for (i = 0; i < BURST_WORDS; i = i + 1)
                burst_buf[i] <= 32'd0;
        end else begin
            axi_m_bvalid <= 1'b0;
            axi_m_rvalid <= 1'b0;

            case (state)
                // ----------------------------------------------------------
                IDLE: begin
                    spi_cs_n  <= 1'b1;
                    spi_sck   <= 1'b0;
                    bit_cnt   <= 3'd7;
                    wr_beat   <= 3'd0;
                    if (axi_s_awvalid) begin
                        addr_reg  <= axi_s_awaddr;
                        is_write  <= 1'b1;
                        state     <= WR_BURST;
                    end else if (axi_s_arvalid) begin
                        addr_reg  <= axi_s_araddr;
                        is_write  <= 1'b0;
                        spi_cs_n  <= 1'b0;
                        spi_shift <= FRAM_READ;
                        state     <= CMD;
                    end
                end

                // ----------------------------------------------------------
                // Collect all 8 AXI write beats before starting SPI
                WR_BURST: begin
                    if (axi_s_wvalid) begin
                        // FIX S2: reads return burst_buf[7] first (beat 0 = lowest address), and
                        // the SPI write sends burst_buf[7] first. Store write beats the same way
                        // so a line written to FRAM reads back in the same word order.
                        burst_buf[(BURST_WORDS - 1) - wr_beat] <= axi_s_wdata;
                        if (wr_beat == (BURST_WORDS - 1)) begin
                            wr_beat   <= 3'd0;
                            spi_cs_n  <= 1'b0;
                            spi_shift <= FRAM_WREN;
                            state     <= WREN;
                        end else
                            wr_beat <= wr_beat + 1'b1;
                    end
                end

                // ----------------------------------------------------------
                WREN:
                    if (spi_clk_en) begin
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= spi_shift[7];
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                spi_cs_n  <= 1'b1;
                                bit_cnt   <= 3'd7;
                                spi_shift <= FRAM_WRITE;
                                state     <= CMD;
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                CMD:
                    if (spi_clk_en) begin
                        spi_cs_n <= 1'b0;
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= spi_shift[7];
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                bit_cnt   <= 3'd7;
                                spi_shift <= addr_reg[23:16];
                                state     <= ADDR2;
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                ADDR2:
                    if (spi_clk_en) begin
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= spi_shift[7];
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                bit_cnt   <= 3'd7;
                                spi_shift <= addr_reg[15:8];
                                state     <= ADDR1;
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                ADDR1:
                    if (spi_clk_en) begin
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= spi_shift[7];
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                bit_cnt   <= 3'd7;
                                spi_shift <= addr_reg[7:0];
                                state     <= ADDR0;
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                ADDR0:
                    if (spi_clk_en) begin
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= spi_shift[7];
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                bit_cnt    <= 3'd7;
                                burst_word <= 3'd7;
                                byte_idx   <= 2'd3; // MSB first
                                spi_shift  <= is_write ?
                                    burst_buf[7][31:24] : 8'h00;
                                state <= DATA_SPI;
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                // Transfer all BURST_WORDS x 4 bytes over SPI
                DATA_SPI:
                    if (spi_clk_en) begin
                        if (!spi_clk_phase) begin
                            spi_sck  <= 1'b1;
                            spi_mosi <= is_write ? spi_shift[7] : 1'b0;
                        end else begin
                            spi_sck   <= 1'b0;
                            spi_rx    <= {spi_rx[6:0], spi_miso};
                            spi_shift <= {spi_shift[6:0], 1'b0};
                            if (bit_cnt == 0) begin
                                bit_cnt <= 3'd7;
                                // Capture received byte.
                                // FIX S1: spi_rx is updated by a nonblocking assignment on this same
                                // edge, so capturing spi_rx dropped the last bit (byte shifted right
                                // by one, 0xA0 read as 0x50). Capture the completed byte directly.
                                if (!is_write)
                                    case (byte_idx)
                                        2'd3: burst_buf[burst_word][31:24] <= {spi_rx[6:0], spi_miso};
                                        2'd2: burst_buf[burst_word][23:16] <= {spi_rx[6:0], spi_miso};
                                        2'd1: burst_buf[burst_word][15:8]  <= {spi_rx[6:0], spi_miso};
                                        2'd0: burst_buf[burst_word][7:0]   <= {spi_rx[6:0], spi_miso};
                                    endcase

                                if (byte_idx == 2'd0) begin
                                    // Finished this word
                                    byte_idx <= 2'd3;
                                    if (burst_word == 3'd0) begin
                                        // All words done
                                        spi_cs_n <= 1'b1;
                                        if (is_write) begin
                                            axi_m_bvalid <= 1'b1;
                                            state <= DONE;
                                        end else begin
                                            burst_word <= 3'd7;
                                            state <= RD_RESP;
                            burst_word <= 3'd7;
                                        end
                                    end else begin
                                        burst_word <= burst_word - 1'b1;
                                        spi_shift  <= is_write ?
                                            burst_buf[burst_word - 1][31:24] :
                                            8'h00;
                                    end
                                end else begin
                                    byte_idx  <= byte_idx - 1'b1;
                                    spi_shift <= is_write ?
                                        (byte_idx == 2'd1 ? burst_buf[burst_word][7:0] :
                                         byte_idx == 2'd2 ? burst_buf[burst_word][15:8] :
                                         burst_buf[burst_word][23:16]) : 8'h00;
                                end
                            end else
                                bit_cnt <= bit_cnt - 1'b1;
                        end
                        spi_clk_phase <= ~spi_clk_phase;
                    end

                // ----------------------------------------------------------
                // Deliver 8 read beats back over AXI
                RD_RESP: begin
                    axi_m_rdata  <= burst_buf[burst_word];
                    axi_m_rvalid <= 1'b1;
                    if (axi_s_rready) begin
                        if (burst_word == 3'd0)
                            state <= DONE;
                        else
                            burst_word <= burst_word - 1'b1;
                    end
                end

                // ----------------------------------------------------------
                DONE: begin
                    spi_cs_n <= 1'b1;
                    spi_sck  <= 1'b0;
                    state    <= IDLE;
                    is_write <= 1'b0;
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
`default_nettype wire
