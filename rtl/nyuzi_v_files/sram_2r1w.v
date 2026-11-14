/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
`default_nettype none
module sram_2r1w (
        clk,
        read1_en,
        read1_addr,
        read1_data,
        read2_en,
        read2_addr,
        read2_data,
        write_en,
        write_addr,
        write_data
);
        parameter DATA_WIDTH = 32;
        parameter SIZE = 1024;
        parameter _sv2v_width_READ_DURING_WRITE = 64;
        parameter [_sv2v_width_READ_DURING_WRITE - 1:0] READ_DURING_WRITE = "NEW_DATA";
        parameter ADDR_WIDTH = $clog2(SIZE);
        input clk;
        input read1_en;
        input [ADDR_WIDTH - 1:0] read1_addr;
        output reg [DATA_WIDTH - 1:0] read1_data;
        input read2_en;
        input [ADDR_WIDTH - 1:0] read2_addr;
        output reg [DATA_WIDTH - 1:0] read2_data;
        input write_en;
        input [ADDR_WIDTH - 1:0] write_addr;
        input [DATA_WIDTH - 1:0] write_data;

        reg [DATA_WIDTH - 1:0] mem [0:SIZE-1];

        always @(posedge clk) begin
                if (write_en)
                        mem[write_addr] <= write_data;
                if (read1_en)
                        read1_data <= (write_en && read1_addr == write_addr) ? write_data : mem[read1_addr];
                if (read2_en)
                        read2_data <= (write_en && read2_addr == write_addr) ? write_data : mem[read2_addr];
        end
endmodule
`default_nettype wire
