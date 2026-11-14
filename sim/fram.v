// SPI FRAM model (MB85RS-style), SPI mode 0. Commands: WREN 06, WRITE 02, READ 03, 3-byte address.
// Samples MOSI on SCK rising edge, shifts MISO out on SCK falling edge.
module spi_fram #(parameter BYTES = 1<<18) (input sck, input cs_n, input mosi, output reg miso);
  reg [7:0] mem [0:BYTES-1];
  reg [7:0] cmd, shin, shout;
  reg [23:0] addr;
  reg [2:0] bitn;
  integer state; // 0 cmd,1..3 addr,4 data
  reg wel;
  integer reads, writes, setup_viol;
  realtime mosi_t, miso_t;
  always @(mosi) mosi_t = $realtime;
  initial begin miso = 0; wel = 0; reads = 0; writes = 0; setup_viol = 0; mosi_t = -1; end
  always @(negedge cs_n) begin state = 0; bitn = 0; shin = 0; end
  always @(posedge cs_n) begin
    if (state == 0 && bitn == 0 && cmd == 8'h06) wel = 1;
  end
  always @(posedge sck) if (!cs_n) begin
    if (mosi_t == $realtime) setup_viol = setup_viol + 1;
    shin = {shin[6:0], mosi};
    bitn = bitn + 1;
    if (bitn == 0) begin
      case (state)
        0: begin cmd = shin;
             if (cmd == 8'h06) begin wel = 1; end
             state = (cmd == 8'h03 || cmd == 8'h02) ? 1 : 9;
             if (cmd == 8'h03) reads = reads + 1;
             if (cmd == 8'h02) writes = writes + 1;
           end
        1: begin addr[23:16] = shin; state = 2; end
        2: begin addr[15:8] = shin; state = 3; end
        3: begin addr[7:0] = shin; state = 4; shout = mem[addr % BYTES]; end
        4: begin
             if (cmd == 8'h02 && wel) mem[addr % BYTES] = shin;
             addr = addr + 1;
             shout = mem[addr % BYTES];
           end
      endcase
    end
  end
  // drive MISO: first data bit must be valid before the first data SCK rising edge
  always @(negedge sck) if (!cs_n) begin
    if (state == 4 && cmd == 8'h03) begin
      miso = shout[7 - bitn];
    end
  end
  always @(posedge cs_n) if (cmd == 8'h02) wel = 0;
endmodule
