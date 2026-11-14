/* BEGIN AUTO L2 VERILATOR LINT WAIVERS */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO L2 VERILATOR LINT WAIVERS */
`default_nettype none
module sram_1r1w (
        clk,
        read_en,
        read_addr,
        read_data,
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
        input read_en;
        input [ADDR_WIDTH - 1:0] read_addr;
        output reg [DATA_WIDTH - 1:0] read_data;
        input write_en;
        input [ADDR_WIDTH - 1:0] write_addr;
        input [DATA_WIDTH - 1:0] write_data;

        reg [DATA_WIDTH - 1:0] mem [0:SIZE-1];

        always @(posedge clk) begin
                if (write_en)
                        mem[write_addr] <= write_data;
                // FIX M1: honor READ_DURING_WRITE = "NEW_DATA" (all instances use it), as the
                // original Nyuzi sram_1r1w does. Without the bypass, a lookup in the same cycle
                // as an update to the same set returned the old tag/valid/data.
                if (read_en)
                        read_data <= (write_en && read_addr == write_addr) ? write_data : mem[read_addr];
        end
endmodule
`default_nettype wire
