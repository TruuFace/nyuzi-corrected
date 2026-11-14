// Behavioral model of CF_SRAM_1024x32 for simulation only.
// Synchronous: on posedge CLKin with EN=1, R_WB=1 reads AD into DO, R_WB=0 writes DI (bit-masked by BEN).
module CF_SRAM_1024x32 (
    output reg [31:0] DO, output ScanOutCC,
    input [9:0] AD, input [31:0] BEN, input CLKin, input [31:0] DI,
    input EN, input R_WB, input ScanInCC, input ScanInDL, input ScanInDR,
    input SM, input TM, input WLBI, input WLOFF,
    inout vnb, inout vpwrm, inout vpwra, inout vpwrp, inout vgnd, inout vpb,
    input vpwrpc, input vpwrac);
  reg [31:0] mem [0:1023];
  integer k;
  initial begin
    for (k = 0; k < 1024; k = k + 1) mem[k] = $random;
    DO = $random;
  end
  assign ScanOutCC = 1'b0;
  always @(posedge CLKin) if (EN) begin
    if (R_WB) DO <= mem[AD];
    else mem[AD] <= (mem[AD] & ~BEN) | (DI & BEN);
  end
endmodule
