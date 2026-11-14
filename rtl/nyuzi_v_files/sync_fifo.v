module sync_fifo (
	clk,
	reset,
	flush_en,
	full,
	almost_full,
	enqueue_en,
	enqueue_value,
	empty,
	almost_empty,
	dequeue_en,
	dequeue_value
);
	parameter WIDTH = 64;
	parameter SIZE = 4;
	parameter ALMOST_FULL_THRESHOLD = SIZE;
	parameter ALMOST_EMPTY_THRESHOLD = 1;
	input clk;
	input reset;
	input flush_en;
	output wire full;
	output wire almost_full;
	input enqueue_en;
	input [WIDTH - 1:0] enqueue_value;
	output wire empty;
	output wire almost_empty;
	input dequeue_en;
	output wire [WIDTH - 1:0] dequeue_value;
	localparam ADDR_WIDTH = $clog2(SIZE);
	reg [ADDR_WIDTH - 1:0] head;
	reg [ADDR_WIDTH - 1:0] tail;
	reg [ADDR_WIDTH:0] count;
	reg [WIDTH - 1:0] data [0:SIZE - 1];
	function automatic signed [(ADDR_WIDTH >= 0 ? ADDR_WIDTH + 1 : 1 - ADDR_WIDTH) - 1:0] sv2v_cast_64D19_signed;
		input reg signed [(ADDR_WIDTH >= 0 ? ADDR_WIDTH + 1 : 1 - ADDR_WIDTH) - 1:0] inp;
		sv2v_cast_64D19_signed = inp;
	endfunction
	assign almost_full = count >= sv2v_cast_64D19_signed(ALMOST_FULL_THRESHOLD);
	assign almost_empty = count <= sv2v_cast_64D19_signed(ALMOST_EMPTY_THRESHOLD);
	assign full = count == SIZE;
	assign empty = count == 0;
	assign dequeue_value = data[head];
	always @(posedge clk or posedge reset)
		if (reset) begin
			head <= 0;
			tail <= 0;
			count <= 0;
		end
		else if (flush_en) begin
			head <= 0;
			tail <= 0;
			count <= 0;
		end
		else begin
			if (enqueue_en) begin
				tail <= tail + 1;
				data[tail] <= enqueue_value;
			end
			if (dequeue_en)
				head <= head + 1;
			if (enqueue_en && !dequeue_en)
				count <= count + 1;
			else if (dequeue_en && !enqueue_en)
				count <= count - 1;
		end
endmodule
