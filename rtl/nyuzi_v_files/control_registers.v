/* BEGIN AUTO VERILATOR LINT WAIVERS */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off UNDRIVEN */
/* verilator lint_off ASCRANGE */
/* verilator lint_off UNUSEDPARAM */
/* END AUTO VERILATOR LINT WAIVERS */
module control_registers (
        clk,
        reset,
        interrupt_req,
        cr_eret_address,
        cr_mmu_en,
        cr_supervisor_en,
        cr_current_asid,
        cr_suspend_thread,
        cr_resume_thread,
        cr_interrupt_pending,
        cr_interrupt_en,
        dt_thread_idx,
        dd_creg_write_en,
        dd_creg_read_en,
        dd_creg_index,
        dd_creg_write_val,
        wb_trap,
        wb_eret,
        wb_trap_cause,
        wb_trap_pc,
        wb_trap_access_vaddr,
        wb_rollback_thread_idx,
        wb_trap_subcycle,
        wb_syscall_index,
        cr_creg_read_val,
        cr_eret_subcycle,
        cr_trap_handler,
        cr_tlb_miss_handler,
        cr_perf_event_select0,
        cr_perf_event_select1,
        perf_event_count0,
        perf_event_count1,
        ocd_data_from_host,
        ocd_data_update,
        cr_data_to_host
);
        parameter CORE_ID = 0;
        parameter NUM_INTERRUPTS = 16;
        parameter NUM_PERF_EVENTS = 8;
        parameter EVENT_IDX_WIDTH = $clog2(NUM_PERF_EVENTS);

        input clk;
        input reset;
        input [NUM_INTERRUPTS - 1:0] interrupt_req;

        output reg [255:0] cr_eret_address;
        output reg [0:7] cr_mmu_en;
        output reg [0:7] cr_supervisor_en;
        output reg [63:0] cr_current_asid;
        output reg [7:0] cr_suspend_thread;
        output reg [7:0] cr_resume_thread;
        output wire [7:0] cr_interrupt_pending;
        output reg [7:0] cr_interrupt_en;

        input wire [2:0] dt_thread_idx;
        input dd_creg_write_en;
        input dd_creg_read_en;
        input wire [4:0] dd_creg_index;
        input wire [31:0] dd_creg_write_val;

        input wb_trap;
        input wb_eret;
        input wire [5:0] wb_trap_cause;
        input wire [31:0] wb_trap_pc;
        input wire [31:0] wb_trap_access_vaddr;
        input wire [2:0] wb_rollback_thread_idx;
        input wire [3:0] wb_trap_subcycle;
        input wire [14:0] wb_syscall_index;

        output reg [31:0] cr_creg_read_val;
        output reg [31:0] cr_eret_subcycle;
        output reg [31:0] cr_trap_handler;
        output reg [31:0] cr_tlb_miss_handler;
        output reg [EVENT_IDX_WIDTH - 1:0] cr_perf_event_select0;
        output reg [EVENT_IDX_WIDTH - 1:0] cr_perf_event_select1;

        input [63:0] perf_event_count0;
        input [63:0] perf_event_count1;
        input wire [31:0] ocd_data_from_host;
        input ocd_data_update;
        output wire [31:0] cr_data_to_host;

        reg [155:0] trap_state_0_0, trap_state_0_1, trap_state_0_2;
        reg [155:0] trap_state_1_0, trap_state_1_1, trap_state_1_2;
        reg [155:0] trap_state_2_0, trap_state_2_1, trap_state_2_2;
        reg [155:0] trap_state_3_0, trap_state_3_1, trap_state_3_2;
        reg [155:0] trap_state_4_0, trap_state_4_1, trap_state_4_2;
        reg [155:0] trap_state_5_0, trap_state_5_1, trap_state_5_2;
        reg [155:0] trap_state_6_0, trap_state_6_1, trap_state_6_2;
        reg [155:0] trap_state_7_0, trap_state_7_1, trap_state_7_2;

        reg [31:0] page_dir_base_0, page_dir_base_1, page_dir_base_2, page_dir_base_3;
        reg [31:0] page_dir_base_4, page_dir_base_5, page_dir_base_6, page_dir_base_7;

        reg [NUM_INTERRUPTS - 1:0] interrupt_mask_0, interrupt_mask_1, interrupt_mask_2, interrupt_mask_3;
        reg [NUM_INTERRUPTS - 1:0] interrupt_mask_4, interrupt_mask_5, interrupt_mask_6, interrupt_mask_7;
        reg [NUM_INTERRUPTS - 1:0] interrupt_edge_latched_0, interrupt_edge_latched_1;
        reg [NUM_INTERRUPTS - 1:0] interrupt_edge_latched_2, interrupt_edge_latched_3;
        reg [NUM_INTERRUPTS - 1:0] interrupt_edge_latched_4, interrupt_edge_latched_5;
        reg [NUM_INTERRUPTS - 1:0] interrupt_edge_latched_6, interrupt_edge_latched_7;

        wire [NUM_INTERRUPTS - 1:0] interrupt_pending_0, interrupt_pending_1;
        wire [NUM_INTERRUPTS - 1:0] interrupt_pending_2, interrupt_pending_3;
        wire [NUM_INTERRUPTS - 1:0] interrupt_pending_4, interrupt_pending_5;
        wire [NUM_INTERRUPTS - 1:0] interrupt_pending_6, interrupt_pending_7;

        reg [NUM_INTERRUPTS - 1:0] int_trigger_type;
        reg [NUM_INTERRUPTS - 1:0] interrupt_req_prev;
        wire [NUM_INTERRUPTS - 1:0] interrupt_edge;
        reg [31:0] cycle_count;
        reg [31:0] jtag_data;

        assign cr_data_to_host = jtag_data;

        localparam [4:0] CR_THREAD_ID = 5'd0;
        localparam [4:0] CR_TRAP_HANDLER = 5'd1;
        localparam [4:0] CR_TRAP_PC = 5'd2;
        localparam [4:0] CR_TRAP_CAUSE = 5'd3;
        localparam [4:0] CR_FLAGS = 5'd4;
        localparam [4:0] CR_TRAP_ADDRESS = 5'd5;
        localparam [4:0] CR_CYCLE_COUNT = 5'd6;
        localparam [4:0] CR_TLB_MISS_HANDLER = 5'd7;
        localparam [4:0] CR_SAVED_FLAGS = 5'd8;
        localparam [4:0] CR_CURRENT_ASID = 5'd9;
        localparam [4:0] CR_PAGE_DIR = 5'd10;
        localparam [4:0] CR_SCRATCHPAD0 = 5'd11;
        localparam [4:0] CR_SCRATCHPAD1 = 5'd12;
        localparam [4:0] CR_SUBCYCLE = 5'd13;
        localparam [4:0] CR_INTERRUPT_ENABLE = 5'd14;
        localparam [4:0] CR_INTERRUPT_ACK = 5'd15;
        localparam [4:0] CR_INTERRUPT_PENDING = 5'd16;
        localparam [4:0] CR_INTERRUPT_TRIGGER = 5'd17;
        localparam [4:0] CR_JTAG_DATA = 5'd18;
        localparam [4:0] CR_SYSCALL_INDEX = 5'd19;
        localparam [4:0] CR_SUSPEND_THREAD = 5'd20;
        localparam [4:0] CR_RESUME_THREAD = 5'd21;
        localparam [4:0] CR_PERF_EVENT_SELECT0 = 5'd22;
        localparam [4:0] CR_PERF_EVENT_SELECT1 = 5'd23;
        localparam [4:0] CR_PERF_EVENT_COUNT0_L = 5'd24;
        localparam [4:0] CR_PERF_EVENT_COUNT0_H = 5'd25;
        localparam [4:0] CR_PERF_EVENT_COUNT1_L = 5'd26;
        localparam [4:0] CR_PERF_EVENT_COUNT1_H = 5'd27;

        localparam [3:0] TT_TLB_MISS = 4'd7;

        function [155:0] ts0;
                input [2:0] idx;
                begin
                        case (idx)
                                3'd0: ts0 = trap_state_0_0;
                                3'd1: ts0 = trap_state_1_0;
                                3'd2: ts0 = trap_state_2_0;
                                3'd3: ts0 = trap_state_3_0;
                                3'd4: ts0 = trap_state_4_0;
                                3'd5: ts0 = trap_state_5_0;
                                3'd6: ts0 = trap_state_6_0;
                                default: ts0 = trap_state_7_0;
                        endcase
                end
        endfunction

        function [155:0] ts1;
                input [2:0] idx;
                begin
                        case (idx)
                                3'd0: ts1 = trap_state_0_1;
                                3'd1: ts1 = trap_state_1_1;
                                3'd2: ts1 = trap_state_2_1;
                                3'd3: ts1 = trap_state_3_1;
                                3'd4: ts1 = trap_state_4_1;
                                3'd5: ts1 = trap_state_5_1;
                                3'd6: ts1 = trap_state_6_1;
                                default: ts1 = trap_state_7_1;
                        endcase
                end
        endfunction

        function [31:0] page_dir_sel;
                input [2:0] idx;
                begin
                        case (idx)
                                3'd0: page_dir_sel = page_dir_base_0;
                                3'd1: page_dir_sel = page_dir_base_1;
                                3'd2: page_dir_sel = page_dir_base_2;
                                3'd3: page_dir_sel = page_dir_base_3;
                                3'd4: page_dir_sel = page_dir_base_4;
                                3'd5: page_dir_sel = page_dir_base_5;
                                3'd6: page_dir_sel = page_dir_base_6;
                                default: page_dir_sel = page_dir_base_7;
                        endcase
                end
        endfunction

        function [NUM_INTERRUPTS - 1:0] interrupt_mask_sel;
                input [2:0] idx;
                begin
                        case (idx)
                                3'd0: interrupt_mask_sel = interrupt_mask_0;
                                3'd1: interrupt_mask_sel = interrupt_mask_1;
                                3'd2: interrupt_mask_sel = interrupt_mask_2;
                                3'd3: interrupt_mask_sel = interrupt_mask_3;
                                3'd4: interrupt_mask_sel = interrupt_mask_4;
                                3'd5: interrupt_mask_sel = interrupt_mask_5;
                                3'd6: interrupt_mask_sel = interrupt_mask_6;
                                default: interrupt_mask_sel = interrupt_mask_7;
                        endcase
                end
        endfunction

        function [NUM_INTERRUPTS - 1:0] interrupt_pending_sel;
                input [2:0] idx;
                begin
                        case (idx)
                                3'd0: interrupt_pending_sel = interrupt_pending_0;
                                3'd1: interrupt_pending_sel = interrupt_pending_1;
                                3'd2: interrupt_pending_sel = interrupt_pending_2;
                                3'd3: interrupt_pending_sel = interrupt_pending_3;
                                3'd4: interrupt_pending_sel = interrupt_pending_4;
                                3'd5: interrupt_pending_sel = interrupt_pending_5;
                                3'd6: interrupt_pending_sel = interrupt_pending_6;
                                default: interrupt_pending_sel = interrupt_pending_7;
                        endcase
                end
        endfunction

        always @(posedge clk or posedge reset)
                if (reset) begin
                        trap_state_0_0 <= {1'b1, 155'b0};
                        trap_state_0_1 <= 0; trap_state_0_2 <= 0;
                        trap_state_1_0 <= {1'b1, 155'b0};
                        trap_state_1_1 <= 0; trap_state_1_2 <= 0;
                        trap_state_2_0 <= {1'b1, 155'b0};
                        trap_state_2_1 <= 0; trap_state_2_2 <= 0;
                        trap_state_3_0 <= {1'b1, 155'b0};
                        trap_state_3_1 <= 0; trap_state_3_2 <= 0;
                        trap_state_4_0 <= {1'b1, 155'b0};
                        trap_state_4_1 <= 0; trap_state_4_2 <= 0;
                        trap_state_5_0 <= {1'b1, 155'b0};
                        trap_state_5_1 <= 0; trap_state_5_2 <= 0;
                        trap_state_6_0 <= {1'b1, 155'b0};
                        trap_state_6_1 <= 0; trap_state_6_2 <= 0;
                        trap_state_7_0 <= {1'b1, 155'b0};
                        trap_state_7_1 <= 0; trap_state_7_2 <= 0;

                        page_dir_base_0 <= 0; page_dir_base_1 <= 0; page_dir_base_2 <= 0; page_dir_base_3 <= 0;
                        page_dir_base_4 <= 0; page_dir_base_5 <= 0; page_dir_base_6 <= 0; page_dir_base_7 <= 0;
                        interrupt_mask_0 <= 0; interrupt_mask_1 <= 0; interrupt_mask_2 <= 0; interrupt_mask_3 <= 0;
                        interrupt_mask_4 <= 0; interrupt_mask_5 <= 0; interrupt_mask_6 <= 0; interrupt_mask_7 <= 0;

                        cr_current_asid <= 0;
                        jtag_data <= 0;
                        cr_tlb_miss_handler <= 0;
                        cr_trap_handler <= 0;
                        cycle_count <= 0;
                        int_trigger_type <= 0;
                        cr_suspend_thread <= 0;
                        cr_resume_thread <= 0;
                        cr_perf_event_select0 <= 0;
                        cr_perf_event_select1 <= 0;
                end else begin
                        cycle_count <= cycle_count + 1;

                        if (wb_trap) begin
                                case (wb_rollback_thread_idx)
                                        3'd0: begin
                                                trap_state_0_2 <= trap_state_0_1;
                                                trap_state_0_1 <= trap_state_0_0;
                                                trap_state_0_0[88-:6] <= wb_trap_cause;
                                                trap_state_0_0[82-:32] <= wb_trap_pc;
                                                trap_state_0_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_0_0[14-:15] <= wb_syscall_index;
                                                trap_state_0_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_0_0[153] <= 1'b0;
                                                trap_state_0_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_0_0[154] <= 1'b0;
                                        end
                                        3'd1: begin
                                                trap_state_1_2 <= trap_state_1_1;
                                                trap_state_1_1 <= trap_state_1_0;
                                                trap_state_1_0[88-:6] <= wb_trap_cause;
                                                trap_state_1_0[82-:32] <= wb_trap_pc;
                                                trap_state_1_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_1_0[14-:15] <= wb_syscall_index;
                                                trap_state_1_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_1_0[153] <= 1'b0;
                                                trap_state_1_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_1_0[154] <= 1'b0;
                                        end
                                        3'd2: begin
                                                trap_state_2_2 <= trap_state_2_1;
                                                trap_state_2_1 <= trap_state_2_0;
                                                trap_state_2_0[88-:6] <= wb_trap_cause;
                                                trap_state_2_0[82-:32] <= wb_trap_pc;
                                                trap_state_2_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_2_0[14-:15] <= wb_syscall_index;
                                                trap_state_2_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_2_0[153] <= 1'b0;
                                                trap_state_2_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_2_0[154] <= 1'b0;
                                        end
                                        3'd3: begin
                                                trap_state_3_2 <= trap_state_3_1;
                                                trap_state_3_1 <= trap_state_3_0;
                                                trap_state_3_0[88-:6] <= wb_trap_cause;
                                                trap_state_3_0[82-:32] <= wb_trap_pc;
                                                trap_state_3_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_3_0[14-:15] <= wb_syscall_index;
                                                trap_state_3_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_3_0[153] <= 1'b0;
                                                trap_state_3_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_3_0[154] <= 1'b0;
                                        end
                                        3'd4: begin
                                                trap_state_4_2 <= trap_state_4_1;
                                                trap_state_4_1 <= trap_state_4_0;
                                                trap_state_4_0[88-:6] <= wb_trap_cause;
                                                trap_state_4_0[82-:32] <= wb_trap_pc;
                                                trap_state_4_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_4_0[14-:15] <= wb_syscall_index;
                                                trap_state_4_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_4_0[153] <= 1'b0;
                                                trap_state_4_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_4_0[154] <= 1'b0;
                                        end
                                        3'd5: begin
                                                trap_state_5_2 <= trap_state_5_1;
                                                trap_state_5_1 <= trap_state_5_0;
                                                trap_state_5_0[88-:6] <= wb_trap_cause;
                                                trap_state_5_0[82-:32] <= wb_trap_pc;
                                                trap_state_5_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_5_0[14-:15] <= wb_syscall_index;
                                                trap_state_5_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_5_0[153] <= 1'b0;
                                                trap_state_5_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_5_0[154] <= 1'b0;
                                        end
                                        3'd6: begin
                                                trap_state_6_2 <= trap_state_6_1;
                                                trap_state_6_1 <= trap_state_6_0;
                                                trap_state_6_0[88-:6] <= wb_trap_cause;
                                                trap_state_6_0[82-:32] <= wb_trap_pc;
                                                trap_state_6_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_6_0[14-:15] <= wb_syscall_index;
                                                trap_state_6_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_6_0[153] <= 1'b0;
                                                trap_state_6_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_6_0[154] <= 1'b0;
                                        end
                                        default: begin
                                                trap_state_7_2 <= trap_state_7_1;
                                                trap_state_7_1 <= trap_state_7_0;
                                                trap_state_7_0[88-:6] <= wb_trap_cause;
                                                trap_state_7_0[82-:32] <= wb_trap_pc;
                                                trap_state_7_0[50-:32] <= wb_trap_access_vaddr;
                                                trap_state_7_0[14-:15] <= wb_syscall_index;
                                                trap_state_7_0[18-:4] <= wb_trap_subcycle;
                                                trap_state_7_0[153] <= 1'b0;
                                                trap_state_7_0[155] <= 1'b1;
                                                if (wb_trap_cause[3-:4] == TT_TLB_MISS) trap_state_7_0[154] <= 1'b0;
                                        end
                                endcase
                        end

                        if (wb_eret) begin
                                case (wb_rollback_thread_idx)
                                        3'd0: begin trap_state_0_0 <= trap_state_0_1; trap_state_0_1 <= trap_state_0_2; end
                                        3'd1: begin trap_state_1_0 <= trap_state_1_1; trap_state_1_1 <= trap_state_1_2; end
                                        3'd2: begin trap_state_2_0 <= trap_state_2_1; trap_state_2_1 <= trap_state_2_2; end
                                        3'd3: begin trap_state_3_0 <= trap_state_3_1; trap_state_3_1 <= trap_state_3_2; end
                                        3'd4: begin trap_state_4_0 <= trap_state_4_1; trap_state_4_1 <= trap_state_4_2; end
                                        3'd5: begin trap_state_5_0 <= trap_state_5_1; trap_state_5_1 <= trap_state_5_2; end
                                        3'd6: begin trap_state_6_0 <= trap_state_6_1; trap_state_6_1 <= trap_state_6_2; end
                                        default: begin trap_state_7_0 <= trap_state_7_1; trap_state_7_1 <= trap_state_7_2; end
                                endcase
                        end

                        cr_suspend_thread <= 0;
                        cr_resume_thread <= 0;

                        if (dd_creg_write_en)
                                case (dd_creg_index)
                                        CR_FLAGS:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd1: trap_state_1_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd2: trap_state_2_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd3: trap_state_3_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd4: trap_state_4_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd5: trap_state_5_0[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd6: trap_state_6_0[155-:3] <= dd_creg_write_val[2:0];
                                                        default: trap_state_7_0[155-:3] <= dd_creg_write_val[2:0];
                                                endcase
                                        CR_SAVED_FLAGS:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd1: trap_state_1_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd2: trap_state_2_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd3: trap_state_3_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd4: trap_state_4_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd5: trap_state_5_1[155-:3] <= dd_creg_write_val[2:0];
                                                        3'd6: trap_state_6_1[155-:3] <= dd_creg_write_val[2:0];
                                                        default: trap_state_7_1[155-:3] <= dd_creg_write_val[2:0];
                                                endcase
                                        CR_TRAP_PC:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_0[82-:32] <= dd_creg_write_val;
                                                        3'd1: trap_state_1_0[82-:32] <= dd_creg_write_val;
                                                        3'd2: trap_state_2_0[82-:32] <= dd_creg_write_val;
                                                        3'd3: trap_state_3_0[82-:32] <= dd_creg_write_val;
                                                        3'd4: trap_state_4_0[82-:32] <= dd_creg_write_val;
                                                        3'd5: trap_state_5_0[82-:32] <= dd_creg_write_val;
                                                        3'd6: trap_state_6_0[82-:32] <= dd_creg_write_val;
                                                        default: trap_state_7_0[82-:32] <= dd_creg_write_val;
                                                endcase
                                        CR_TRAP_HANDLER: cr_trap_handler <= dd_creg_write_val;
                                        CR_TLB_MISS_HANDLER: cr_tlb_miss_handler <= dd_creg_write_val;
                                        CR_SCRATCHPAD0:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_0[152-:32] <= dd_creg_write_val;
                                                        3'd1: trap_state_1_0[152-:32] <= dd_creg_write_val;
                                                        3'd2: trap_state_2_0[152-:32] <= dd_creg_write_val;
                                                        3'd3: trap_state_3_0[152-:32] <= dd_creg_write_val;
                                                        3'd4: trap_state_4_0[152-:32] <= dd_creg_write_val;
                                                        3'd5: trap_state_5_0[152-:32] <= dd_creg_write_val;
                                                        3'd6: trap_state_6_0[152-:32] <= dd_creg_write_val;
                                                        default: trap_state_7_0[152-:32] <= dd_creg_write_val;
                                                endcase
                                        CR_SCRATCHPAD1:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_0[120-:32] <= dd_creg_write_val;
                                                        3'd1: trap_state_1_0[120-:32] <= dd_creg_write_val;
                                                        3'd2: trap_state_2_0[120-:32] <= dd_creg_write_val;
                                                        3'd3: trap_state_3_0[120-:32] <= dd_creg_write_val;
                                                        3'd4: trap_state_4_0[120-:32] <= dd_creg_write_val;
                                                        3'd5: trap_state_5_0[120-:32] <= dd_creg_write_val;
                                                        3'd6: trap_state_6_0[120-:32] <= dd_creg_write_val;
                                                        default: trap_state_7_0[120-:32] <= dd_creg_write_val;
                                                endcase
                                        CR_SUBCYCLE:
                                                case (dt_thread_idx)
                                                        3'd0: trap_state_0_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd1: trap_state_1_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd2: trap_state_2_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd3: trap_state_3_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd4: trap_state_4_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd5: trap_state_5_0[18-:4] <= dd_creg_write_val[3:0];
                                                        3'd6: trap_state_6_0[18-:4] <= dd_creg_write_val[3:0];
                                                        default: trap_state_7_0[18-:4] <= dd_creg_write_val[3:0];
                                                endcase
                                        CR_CURRENT_ASID: cr_current_asid[(7 - dt_thread_idx) * 8+:8] <= dd_creg_write_val[7:0];
                                        CR_PAGE_DIR:
                                                case (dt_thread_idx)
                                                        3'd0: page_dir_base_0 <= dd_creg_write_val;
                                                        3'd1: page_dir_base_1 <= dd_creg_write_val;
                                                        3'd2: page_dir_base_2 <= dd_creg_write_val;
                                                        3'd3: page_dir_base_3 <= dd_creg_write_val;
                                                        3'd4: page_dir_base_4 <= dd_creg_write_val;
                                                        3'd5: page_dir_base_5 <= dd_creg_write_val;
                                                        3'd6: page_dir_base_6 <= dd_creg_write_val;
                                                        default: page_dir_base_7 <= dd_creg_write_val;
                                                endcase
                                        CR_INTERRUPT_ENABLE:
                                                case (dt_thread_idx)
                                                        3'd0: interrupt_mask_0 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd1: interrupt_mask_1 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd2: interrupt_mask_2 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd3: interrupt_mask_3 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd4: interrupt_mask_4 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd5: interrupt_mask_5 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        3'd6: interrupt_mask_6 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                        default: interrupt_mask_7 <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                                endcase
                                        CR_INTERRUPT_TRIGGER: int_trigger_type <= dd_creg_write_val[NUM_INTERRUPTS - 1:0];
                                        CR_JTAG_DATA: jtag_data <= dd_creg_write_val;
                                        CR_SUSPEND_THREAD: cr_suspend_thread <= dd_creg_write_val[7:0];
                                        CR_RESUME_THREAD: cr_resume_thread <= dd_creg_write_val[7:0];
                                        CR_PERF_EVENT_SELECT0: cr_perf_event_select0 <= dd_creg_write_val[EVENT_IDX_WIDTH - 1:0];
                                        CR_PERF_EVENT_SELECT1: cr_perf_event_select1 <= dd_creg_write_val[EVENT_IDX_WIDTH - 1:0];
                                        default: ;
                                endcase
                        else if (ocd_data_update)
                                jtag_data <= ocd_data_from_host;
                end

        always @(posedge clk or posedge reset)
                if (reset)
                        interrupt_req_prev <= 0;
                else
                        interrupt_req_prev <= interrupt_req;

        assign interrupt_edge = interrupt_req & ~interrupt_req_prev;

        wire do_interrupt_ack_0 = ((dt_thread_idx == 3'd0) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_1 = ((dt_thread_idx == 3'd1) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_2 = ((dt_thread_idx == 3'd2) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_3 = ((dt_thread_idx == 3'd3) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_4 = ((dt_thread_idx == 3'd4) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_5 = ((dt_thread_idx == 3'd5) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_6 = ((dt_thread_idx == 3'd6) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);
        wire do_interrupt_ack_7 = ((dt_thread_idx == 3'd7) && dd_creg_write_en) && (dd_creg_index == CR_INTERRUPT_ACK);

        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_0 = {NUM_INTERRUPTS {do_interrupt_ack_0}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_1 = {NUM_INTERRUPTS {do_interrupt_ack_1}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_2 = {NUM_INTERRUPTS {do_interrupt_ack_2}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_3 = {NUM_INTERRUPTS {do_interrupt_ack_3}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_4 = {NUM_INTERRUPTS {do_interrupt_ack_4}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_5 = {NUM_INTERRUPTS {do_interrupt_ack_5}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_6 = {NUM_INTERRUPTS {do_interrupt_ack_6}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];
        wire [NUM_INTERRUPTS - 1:0] interrupt_ack_7 = {NUM_INTERRUPTS {do_interrupt_ack_7}} & dd_creg_write_val[NUM_INTERRUPTS - 1:0];

        always @(posedge clk or posedge reset)
                if (reset) begin
                        interrupt_edge_latched_0 <= 0;
                        interrupt_edge_latched_1 <= 0;
                        interrupt_edge_latched_2 <= 0;
                        interrupt_edge_latched_3 <= 0;
                end else begin
                        interrupt_edge_latched_0 <= (interrupt_edge_latched_0 & ~interrupt_ack_0) | interrupt_edge;
                        interrupt_edge_latched_1 <= (interrupt_edge_latched_1 & ~interrupt_ack_1) | interrupt_edge;
                        interrupt_edge_latched_2 <= (interrupt_edge_latched_2 & ~interrupt_ack_2) | interrupt_edge;
                        interrupt_edge_latched_3 <= (interrupt_edge_latched_3 & ~interrupt_ack_3) | interrupt_edge;
                        interrupt_edge_latched_4 <= (interrupt_edge_latched_4 & ~interrupt_ack_4) | interrupt_edge;
                        interrupt_edge_latched_5 <= (interrupt_edge_latched_5 & ~interrupt_ack_5) | interrupt_edge;
                        interrupt_edge_latched_6 <= (interrupt_edge_latched_6 & ~interrupt_ack_6) | interrupt_edge;
                        interrupt_edge_latched_7 <= (interrupt_edge_latched_7 & ~interrupt_ack_7) | interrupt_edge;
                end

        assign interrupt_pending_0 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_0);
        assign interrupt_pending_1 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_1);
        assign interrupt_pending_2 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_2);
        assign interrupt_pending_3 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_3);
        assign interrupt_pending_4 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_4);
        assign interrupt_pending_5 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_5);
        assign interrupt_pending_6 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_6);
        assign interrupt_pending_7 = (int_trigger_type & interrupt_req) | (~int_trigger_type & interrupt_edge_latched_7);

        assign cr_interrupt_pending[0] = |(interrupt_pending_0 & interrupt_mask_0);
        assign cr_interrupt_pending[1] = |(interrupt_pending_1 & interrupt_mask_1);
        assign cr_interrupt_pending[2] = |(interrupt_pending_2 & interrupt_mask_2);
        assign cr_interrupt_pending[3] = |(interrupt_pending_3 & interrupt_mask_3);
        assign cr_interrupt_pending[4] = |(interrupt_pending_4 & interrupt_mask_4);
        assign cr_interrupt_pending[5] = |(interrupt_pending_5 & interrupt_mask_5);
        assign cr_interrupt_pending[6] = |(interrupt_pending_6 & interrupt_mask_6);
        assign cr_interrupt_pending[7] = |(interrupt_pending_7 & interrupt_mask_7);

        always @(*) begin
                cr_interrupt_en[0] = trap_state_0_0[153];
                cr_interrupt_en[1] = trap_state_1_0[153];
                cr_interrupt_en[2] = trap_state_2_0[153];
                cr_interrupt_en[3] = trap_state_3_0[153];
                cr_interrupt_en[4] = trap_state_4_0[153];
                cr_interrupt_en[5] = trap_state_5_0[153];
                cr_interrupt_en[6] = trap_state_6_0[153];
                cr_interrupt_en[7] = trap_state_7_0[153];

                cr_supervisor_en[0] = trap_state_0_0[155];
                cr_supervisor_en[1] = trap_state_1_0[155];
                cr_supervisor_en[2] = trap_state_2_0[155];
                cr_supervisor_en[3] = trap_state_3_0[155];
                cr_supervisor_en[4] = trap_state_4_0[155];
                cr_supervisor_en[5] = trap_state_5_0[155];
                cr_supervisor_en[6] = trap_state_6_0[155];
                cr_supervisor_en[7] = trap_state_7_0[155];

                cr_mmu_en[0] = trap_state_0_0[154];
                cr_mmu_en[1] = trap_state_1_0[154];
                cr_mmu_en[2] = trap_state_2_0[154];
                cr_mmu_en[3] = trap_state_3_0[154];
                cr_mmu_en[4] = trap_state_4_0[154];
                cr_mmu_en[5] = trap_state_5_0[154];
                cr_mmu_en[6] = trap_state_6_0[154];
                cr_mmu_en[7] = trap_state_7_0[154];

                cr_eret_subcycle[28+:4] = trap_state_0_0[18-:4];
                cr_eret_subcycle[24+:4] = trap_state_1_0[18-:4];
                cr_eret_subcycle[20+:4] = trap_state_2_0[18-:4];
                cr_eret_subcycle[16+:4] = trap_state_3_0[18-:4];
                cr_eret_subcycle[12+:4] = trap_state_4_0[18-:4];
                cr_eret_subcycle[8+:4]  = trap_state_5_0[18-:4];
                cr_eret_subcycle[4+:4]  = trap_state_6_0[18-:4];
                cr_eret_subcycle[0+:4]  = trap_state_7_0[18-:4];

                cr_eret_address[224+:32] = trap_state_0_0[82-:32];
                cr_eret_address[192+:32] = trap_state_1_0[82-:32];
                cr_eret_address[160+:32] = trap_state_2_0[82-:32];
                cr_eret_address[128+:32] = trap_state_3_0[82-:32];
                cr_eret_address[96+:32]  = trap_state_4_0[82-:32];
                cr_eret_address[64+:32]  = trap_state_5_0[82-:32];
                cr_eret_address[32+:32]  = trap_state_6_0[82-:32];
                cr_eret_address[0+:32]   = trap_state_7_0[82-:32];
        end

        reg [155:0] trap_state_read_0;
        reg [155:0] trap_state_read_1;
        reg [NUM_INTERRUPTS - 1:0] interrupt_pending_read;
        reg [NUM_INTERRUPTS - 1:0] interrupt_mask_read;
        reg [31:0] page_dir_read;

        always @(*) begin
                trap_state_read_0 = ts0(dt_thread_idx);
                trap_state_read_1 = ts1(dt_thread_idx);
                interrupt_pending_read = interrupt_pending_sel(dt_thread_idx);
                interrupt_mask_read = interrupt_mask_sel(dt_thread_idx);
                page_dir_read = page_dir_sel(dt_thread_idx);
        end

        always @(posedge clk)
                if (dd_creg_read_en)
                        case (dd_creg_index)
                                CR_FLAGS: cr_creg_read_val <= {29'b0, trap_state_read_0[155-:3]};
                                CR_SAVED_FLAGS: cr_creg_read_val <= {29'b0, trap_state_read_1[155-:3]};
                                CR_THREAD_ID: cr_creg_read_val <= {CORE_ID, dt_thread_idx};
                                CR_TRAP_PC: cr_creg_read_val <= trap_state_read_0[82-:32];
                                CR_TRAP_CAUSE: cr_creg_read_val <= {26'b0, trap_state_read_0[88-:6]};
                                CR_TRAP_HANDLER: cr_creg_read_val <= cr_trap_handler;
                                CR_TRAP_ADDRESS: cr_creg_read_val <= trap_state_read_0[50-:32];
                                CR_TLB_MISS_HANDLER: cr_creg_read_val <= cr_tlb_miss_handler;
                                CR_CYCLE_COUNT: cr_creg_read_val <= cycle_count;
                                CR_SCRATCHPAD0: cr_creg_read_val <= trap_state_read_0[152-:32];
                                CR_SCRATCHPAD1: cr_creg_read_val <= trap_state_read_0[120-:32];
                                CR_SUBCYCLE: cr_creg_read_val <= {28'b0, trap_state_read_0[18-:4]};
                                CR_CURRENT_ASID: cr_creg_read_val <= {24'b0, cr_current_asid[(7 - dt_thread_idx) * 8+:8]};
                                CR_PAGE_DIR: cr_creg_read_val <= page_dir_read;
                                CR_INTERRUPT_PENDING: cr_creg_read_val <= {{(32 - NUM_INTERRUPTS){1'b0}}, interrupt_pending_read & interrupt_mask_read};
                                CR_INTERRUPT_ENABLE: cr_creg_read_val <= {{(32 - NUM_INTERRUPTS){1'b0}}, interrupt_mask_read};
                                CR_INTERRUPT_TRIGGER: cr_creg_read_val <= {{(32 - NUM_INTERRUPTS){1'b0}}, int_trigger_type};
                                CR_JTAG_DATA: cr_creg_read_val <= jtag_data;
                                CR_SYSCALL_INDEX: cr_creg_read_val <= {17'b0, trap_state_read_0[14-:15]};
                                CR_PERF_EVENT_COUNT0_L: cr_creg_read_val <= perf_event_count0[31:0];
                                CR_PERF_EVENT_COUNT0_H: cr_creg_read_val <= perf_event_count0[63:32];
                                CR_PERF_EVENT_COUNT1_L: cr_creg_read_val <= perf_event_count1[31:0];
                                CR_PERF_EVENT_COUNT1_H: cr_creg_read_val <= perf_event_count1[63:32];
                                default: cr_creg_read_val <= 32'hffffffff;
                        endcase
endmodule
