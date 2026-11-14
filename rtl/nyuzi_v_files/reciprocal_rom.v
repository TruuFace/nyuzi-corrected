module reciprocal_rom (
	significand,
	reciprocal_estimate
);
	input [5:0] significand;
	output reg [5:0] reciprocal_estimate;
	always @(*)
		case (significand)
			6'h00: reciprocal_estimate = 6'h00;
			6'h01: reciprocal_estimate = 6'h3e;
			6'h02: reciprocal_estimate = 6'h3c;
			6'h03: reciprocal_estimate = 6'h3a;
			6'h04: reciprocal_estimate = 6'h38;
			6'h05: reciprocal_estimate = 6'h36;
			6'h06: reciprocal_estimate = 6'h35;
			6'h07: reciprocal_estimate = 6'h33;
			6'h08: reciprocal_estimate = 6'h31;
			6'h09: reciprocal_estimate = 6'h30;
			6'h0a: reciprocal_estimate = 6'h2e;
			6'h0b: reciprocal_estimate = 6'h2d;
			6'h0c: reciprocal_estimate = 6'h2b;
			6'h0d: reciprocal_estimate = 6'h2a;
			6'h0e: reciprocal_estimate = 6'h29;
			6'h0f: reciprocal_estimate = 6'h27;
			6'h10: reciprocal_estimate = 6'h26;
			6'h11: reciprocal_estimate = 6'h25;
			6'h12: reciprocal_estimate = 6'h23;
			6'h13: reciprocal_estimate = 6'h22;
			6'h14: reciprocal_estimate = 6'h21;
			6'h15: reciprocal_estimate = 6'h20;
			6'h16: reciprocal_estimate = 6'h1f;
			6'h17: reciprocal_estimate = 6'h1e;
			6'h18: reciprocal_estimate = 6'h1d;
			6'h19: reciprocal_estimate = 6'h1c;
			6'h1a: reciprocal_estimate = 6'h1b;
			6'h1b: reciprocal_estimate = 6'h1a;
			6'h1c: reciprocal_estimate = 6'h19;
			6'h1d: reciprocal_estimate = 6'h18;
			6'h1e: reciprocal_estimate = 6'h17;
			6'h1f: reciprocal_estimate = 6'h16;
			6'h20: reciprocal_estimate = 6'h15;
			6'h21: reciprocal_estimate = 6'h14;
			6'h22: reciprocal_estimate = 6'h13;
			6'h23: reciprocal_estimate = 6'h12;
			6'h24: reciprocal_estimate = 6'h11;
			6'h25: reciprocal_estimate = 6'h11;
			6'h26: reciprocal_estimate = 6'h10;
			6'h27: reciprocal_estimate = 6'h0f;
			6'h28: reciprocal_estimate = 6'h0e;
			6'h29: reciprocal_estimate = 6'h0e;
			6'h2a: reciprocal_estimate = 6'h0d;
			6'h2b: reciprocal_estimate = 6'h0c;
			6'h2c: reciprocal_estimate = 6'h0b;
			6'h2d: reciprocal_estimate = 6'h0b;
			6'h2e: reciprocal_estimate = 6'h0a;
			6'h2f: reciprocal_estimate = 6'h09;
			6'h30: reciprocal_estimate = 6'h09;
			6'h31: reciprocal_estimate = 6'h08;
			6'h32: reciprocal_estimate = 6'h07;
			6'h33: reciprocal_estimate = 6'h07;
			6'h34: reciprocal_estimate = 6'h06;
			6'h35: reciprocal_estimate = 6'h06;
			6'h36: reciprocal_estimate = 6'h05;
			6'h37: reciprocal_estimate = 6'h04;
			6'h38: reciprocal_estimate = 6'h04;
			6'h39: reciprocal_estimate = 6'h03;
			6'h3a: reciprocal_estimate = 6'h03;
			6'h3b: reciprocal_estimate = 6'h02;
			6'h3c: reciprocal_estimate = 6'h02;
			6'h3d: reciprocal_estimate = 6'h01;
			6'h3e: reciprocal_estimate = 6'h01;
			6'h3f: reciprocal_estimate = 6'h00;
			default: reciprocal_estimate = 6'h00;
		endcase
endmodule
