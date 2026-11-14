module rr_arbiter (
    clk,
    reset,
    request,
    update_lru,
    grant_oh
);
    parameter NUM_REQUESTERS = 4;

    input clk;
    input reset;
    input [NUM_REQUESTERS - 1:0] request;
    input update_lru;
    output reg [NUM_REQUESTERS - 1:0] grant_oh;

    reg [NUM_REQUESTERS - 1:0] priority_oh;
    wire [NUM_REQUESTERS - 1:0] priority_oh_nxt;

    integer i;
    integer j;
    integer idx;
    reg found;

    always @(*) begin
        grant_oh = {NUM_REQUESTERS{1'b0}};
        found = 1'b0;

        for (i = 0; i < NUM_REQUESTERS; i = i + 1) begin
            for (j = 0; j < NUM_REQUESTERS; j = j + 1) begin
                idx = i + j;
                if (idx >= NUM_REQUESTERS)
                    idx = idx - NUM_REQUESTERS;

                if (priority_oh[i] && request[idx] && !found) begin
                    grant_oh[idx] = 1'b1;
                    found = 1'b1;
                end
            end
        end
    end

    assign priority_oh_nxt = {grant_oh[NUM_REQUESTERS - 2:0], grant_oh[NUM_REQUESTERS - 1]};

    always @(posedge clk or posedge reset) begin
        if (reset)
            priority_oh <= {{(NUM_REQUESTERS - 1){1'b0}}, 1'b1};
        else if ((request != {NUM_REQUESTERS{1'b0}}) && update_lru)
            priority_oh <= priority_oh_nxt;
    end

endmodule
