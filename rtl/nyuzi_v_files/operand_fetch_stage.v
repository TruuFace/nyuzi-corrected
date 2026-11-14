`default_nettype none
module operand_fetch_stage (
        clk,
        reset,
        ts_instruction_valid,
        ts_instruction,
        ts_thread_idx,
        ts_subcycle,
        of_operand1,
        of_operand2,
        of_mask_value,
        of_store_value,
        of_instruction,
        of_instruction_valid,
        of_thread_idx,
        of_subcycle,
        wb_rollback_en,
        wb_rollback_thread_idx,
        wb_writeback_en,
        wb_writeback_thread_idx,
        wb_writeback_vector,
        wb_writeback_value,
        wb_writeback_mask,
        wb_writeback_reg,
        of_suspend_thread,
        of_resume_thread,
        vccd1,
        vssd1
);
        localparam NUM_VECTOR_LANES = 8;
        localparam NUM_THREADS      = 8;

        input  wire         clk;
        input  wire         reset;
        input  wire         ts_instruction_valid;
        input  wire [141:0] ts_instruction;
        input  wire [2:0]   ts_thread_idx;
        input  wire [2:0]   ts_subcycle;
        output reg  [255:0] of_operand1;
        output reg  [255:0] of_operand2;
        output reg  [7:0]   of_mask_value;
        output wire [255:0] of_store_value;
        output reg  [141:0] of_instruction;
        output reg          of_instruction_valid;
        output reg  [2:0]   of_thread_idx;
        output reg  [2:0]   of_subcycle;
        input  wire         wb_rollback_en;
        input  wire [2:0]   wb_rollback_thread_idx;
        input  wire         wb_writeback_en;
        input  wire [2:0]   wb_writeback_thread_idx;
        input  wire         wb_writeback_vector;
        input  wire [255:0] wb_writeback_value;
        input  wire [7:0]  wb_writeback_mask;
        input  wire [4:0]   wb_writeback_reg;
        output wire [7:0]   of_suspend_thread;
        output wire [7:0]   of_resume_thread;
        inout  wire         vccd1;
        inout  wire         vssd1;

        // -------------------------------------------------------
        // Scalar register file (FF-based, tiny, keep as-is)
        // -------------------------------------------------------
        wire [31:0] scalar_val1;
        wire [31:0] scalar_val2;

        sram_2r1w_macro #(
                .DATA_WIDTH(32),
                .SIZE(256),
                ._sv2v_width_READ_DURING_WRITE(72),
                .READ_DURING_WRITE("DONT_CARE")
        ) scalar_registers (
                .read1_en(ts_instruction_valid && ts_instruction[101]),
                .read1_addr({ts_thread_idx, ts_instruction[100-:5]}),
                .read1_data(scalar_val1),
                .read2_en(ts_instruction_valid && ts_instruction[95]),
                .read2_addr({ts_thread_idx, ts_instruction[94-:5]}),
                .read2_data(scalar_val2),
                .write_en(wb_writeback_en && !wb_writeback_vector),
                .write_addr({wb_writeback_thread_idx, wb_writeback_reg}),
                .write_data(wb_writeback_value[0+:32]),
                .clk(clk),
                .vccd1(vccd1),
                .vssd1(vssd1)
        );

        // -------------------------------------------------------
        // Vector register file (SRAM-backed, Target 1.5)
        // -------------------------------------------------------
        wire [255:0] vector_val1;
        wire [255:0] vector_val2;
        wire         vrf_rd1_busy;
        wire         vrf_rd2_busy;

        wire vrf_rd1_en = ts_instruction_valid && ts_instruction[89];
        wire vrf_rd2_en = ts_instruction_valid && ts_instruction[83];
        wire vrf_busy   = vrf_rd1_busy || vrf_rd2_busy;

        vector_rf_backing vrf (
                .clk(clk),
                .reset(reset),
                .vccd1(vccd1),
                .vssd1(vssd1),
                .rd1_en(vrf_rd1_en),
                .rd1_thread(ts_thread_idx),
                .rd1_reg(ts_instruction[88-:5]),
                .rd1_data(vector_val1),
                .rd1_busy(vrf_rd1_busy),
                .rd2_en(vrf_rd2_en),
                .rd2_thread(ts_thread_idx),
                .rd2_reg(ts_instruction[82-:5]),
                .rd2_data(vector_val2),
                .rd2_busy(vrf_rd2_busy),
                .wr_en(wb_writeback_en && wb_writeback_vector),
                .wr_thread(wb_writeback_thread_idx),
                .wr_reg(wb_writeback_reg),
                .wr_mask(wb_writeback_mask[7:0]),
                .wr_data(wb_writeback_value)
        );

        // -------------------------------------------------------
        // Thread suspend/resume from vector RF busy
        // Track which thread triggered the refill
        // -------------------------------------------------------
        reg [2:0] suspended_thread_idx;
        reg       vrf_was_busy;

        always @(posedge clk or posedge reset) begin
            if (reset) begin
                suspended_thread_idx <= 3'd0;
                vrf_was_busy         <= 1'b0;
            end else begin
                vrf_was_busy <= vrf_busy;
                if (vrf_busy && !vrf_was_busy)
                    // Latch thread index when refill starts
                    suspended_thread_idx <= ts_thread_idx;
            end
        end

        wire vrf_done = vrf_was_busy && !vrf_busy;

        assign of_suspend_thread = vrf_busy ? (8'b1 << suspended_thread_idx) : 8'b0;
        assign of_resume_thread  = vrf_done ? (8'b1 << suspended_thread_idx) : 8'b0;

        // -------------------------------------------------------
        // Pipeline registers
        // Suppress of_instruction_valid while RF refill in progress
        // -------------------------------------------------------
        always @(posedge clk or posedge reset) begin
                if (reset)
                        of_instruction_valid <= 1'b0;
                else begin
                        if (vrf_busy)
                                of_instruction_valid <= 1'b0;
                        else
                                of_instruction_valid <= ts_instruction_valid &&
                                    (!wb_rollback_en || (wb_rollback_thread_idx != ts_thread_idx));
                end
        end

        always @(posedge clk) begin
                of_instruction <= ts_instruction;
                of_thread_idx  <= ts_thread_idx;
                of_subcycle    <= ts_subcycle;
        end

        assign of_store_value = (of_instruction[59] ? vector_val2 : {{7{32'd0}}, scalar_val2});

        localparam [1:0] MASK_SRC_SCALAR1 = 2'd0;
        localparam [1:0] MASK_SRC_SCALAR2 = 2'd1;
        localparam [0:0] OP1_SRC_VECTOR1  = 1'd0;
        localparam [1:0] OP2_SRC_SCALAR2  = 2'd0;
        localparam [1:0] OP2_SRC_VECTOR2  = 2'd1;

        always @(*) begin
                case (of_instruction[62])
                        OP1_SRC_VECTOR1: of_operand1 = vector_val1;
                        default:         of_operand1 = {NUM_VECTOR_LANES{scalar_val1}};
                endcase
                case (of_instruction[61-:2])
                        OP2_SRC_SCALAR2: of_operand2 = {NUM_VECTOR_LANES{scalar_val2}};
                        OP2_SRC_VECTOR2: of_operand2 = vector_val2;
                        default:         of_operand2 = {NUM_VECTOR_LANES{of_instruction[58-:32]}};
                endcase
                case (of_instruction[64-:2])
                        MASK_SRC_SCALAR1: of_mask_value = scalar_val1[7:0];
                        MASK_SRC_SCALAR2: of_mask_value = scalar_val2[7:0];
                        default:          of_mask_value = {NUM_VECTOR_LANES{1'b1}};
                endcase
        end

endmodule
`default_nettype wire
