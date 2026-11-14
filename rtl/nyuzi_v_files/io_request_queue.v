module io_request_queue (
	clk,
	reset,
	dd_io_write_en,
	dd_io_read_en,
	dd_io_thread_idx,
	dd_io_addr,
	dd_io_write_value,
	ior_read_value,
	ior_rollback_en,
	ior_pending,
	ior_wake_bitmap,
	ii_ready,
	ii_response_valid,
	ii_response,
	ior_request_valid,
	ior_request
);
	parameter CORE_ID = 0;
	input clk;
	input reset;
	input dd_io_write_en;
	input dd_io_read_en;
	input wire [2:0] dd_io_thread_idx;
	input wire [31:0] dd_io_addr;
	input wire [31:0] dd_io_write_value;
	output reg [31:0] ior_read_value;
	output reg ior_rollback_en;
	output wire [7:0] ior_pending;
	output wire [7:0] ior_wake_bitmap;
	input ii_ready;
	input ii_response_valid;
	input wire [38:0] ii_response;
	output wire ior_request_valid;
	output wire [67:0] ior_request;
	reg pending_request_valid [0:7];
	reg pending_request_request_sent [0:7];
	reg pending_request_store [0:7];
	reg [31:0] pending_request_address [0:7];
	reg [31:0] pending_request_value [0:7];
	wire [7:0] wake_thread_oh;
	wire [7:0] send_request;
	wire [7:0] send_grant_oh;
	wire [2:0] send_grant_idx;
	genvar thread_idx;
	generate
		for (thread_idx = 0; thread_idx < 8; thread_idx = thread_idx + 1) begin : io_request_gen
			assign send_request[thread_idx] = pending_request_valid[thread_idx] && !pending_request_request_sent[thread_idx];
			assign ior_pending[thread_idx] = (pending_request_valid[thread_idx] && pending_request_request_sent[thread_idx]) || send_grant_oh[thread_idx];
			function automatic [2:0] sv2v_cast_3;
				input reg [2:0] inp;
				sv2v_cast_3 = inp;
			endfunction
			always @(posedge clk or posedge reset)
				if (reset) begin
					pending_request_valid[thread_idx] <= 0;
					pending_request_request_sent[thread_idx] <= 0;
					pending_request_store[thread_idx] <= 0;
					pending_request_address[thread_idx] <= 0;
					pending_request_value[thread_idx] <= 0;
				end
				else begin
					if ((dd_io_write_en | dd_io_read_en) && (dd_io_thread_idx == sv2v_cast_3(thread_idx)))
						if (pending_request_valid[thread_idx])
							pending_request_valid[thread_idx] <= 0;
						else begin
							pending_request_valid[thread_idx] <= 1;
							pending_request_store[thread_idx] <= dd_io_write_en;
							pending_request_address[thread_idx] <= dd_io_addr;
							pending_request_value[thread_idx] <= dd_io_write_value;
							pending_request_request_sent[thread_idx] <= 0;
						end
					if ((ii_response_valid && (ii_response[38-:4] == CORE_ID)) && (ii_response[34-:3] == sv2v_cast_3(thread_idx)))
						pending_request_value[thread_idx] <= ii_response[31-:32];
					if ((ii_ready && |send_grant_oh) && (send_grant_idx == sv2v_cast_3(thread_idx)))
						pending_request_request_sent[thread_idx] <= 1;
				end
		end
	endgenerate
	rr_arbiter #(.NUM_REQUESTERS(8)) request_arbiter(
		.request(send_request),
		.update_lru(1'b1),
		.grant_oh(send_grant_oh),
		.clk(clk),
		.reset(reset)
	);
	oh_to_idx #(.NUM_SIGNALS(8)) oh_to_idx_send_thread(
		.one_hot(send_grant_oh),
		.index(send_grant_idx)
	);
	idx_to_oh #(.NUM_SIGNALS(8)) idx_to_oh_wake_thread(
		.index(ii_response[34-:3]),
		.one_hot(wake_thread_oh)
	);
	assign ior_wake_bitmap = (ii_response_valid && (ii_response[38-:4] == CORE_ID) ? wake_thread_oh : 8'd0);
	assign ior_request_valid = |send_request;
	assign ior_request[67] = pending_request_store[send_grant_idx];
	assign ior_request[63-:32] = pending_request_address[send_grant_idx];
	assign ior_request[31-:32] = pending_request_value[send_grant_idx];
	assign ior_request[66-:3] = send_grant_idx;
	always @(posedge clk or posedge reset)
		if (reset)
			ior_rollback_en <= 1'b0;
		else if ((dd_io_write_en || dd_io_read_en) && !pending_request_valid[dd_io_thread_idx])
			ior_rollback_en <= 1;
		else
			ior_rollback_en <= 0;
	always @(posedge clk) ior_read_value <= pending_request_value[dd_io_thread_idx];
endmodule
