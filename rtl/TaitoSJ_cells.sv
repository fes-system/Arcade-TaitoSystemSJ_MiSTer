// SPDX-License-Identifier: GPL-3.0-or-later
// FES: written for fes-system. The two cells that the core uses of upstream's
// ttl_chips.v and TaitoSJ_ram.v, on one clock with an enable, and the strobe
// detector that stands in for registers clocked by a decoded write.

// Three 8-bit shift registers with a parallel load. PE and clr are active low.
module ls166x3 (
	input  logic       clk,
	input  logic       ce,
	input  logic [7:0] pinA,
	input  logic [7:0] pinB,
	input  logic [7:0] pinC,
	input  logic       PE,
	input  logic       clr,
	output logic [2:0] QH
);
	logic [7:0] a, b, c;

	always_ff @(posedge clk) if (ce) begin
		if (!clr)     {a, b, c} <= '0;
		else if (!PE) {a, b, c} <= {pinA, pinB, pinC};
		else          {a, b, c} <= {a >> 1, b >> 1, c >> 1};
	end

	assign QH = {c[0], b[0], a[0]};
endmodule

// 256x4 line buffer. It writes while nWE is high and reads while it is low.
module m5501_ram (
	input  logic [3:0] data,
	input  logic       clk,
	input  logic [7:0] addr,
	input  logic       nWE,
	output logic [3:0] q
);
	logic [3:0] memory [256];

	always_ff @(posedge clk) begin
		if (nWE) memory[addr] <= data;
		else     q <= memory[addr];
	end
endmodule

// High for the first clock after each bit of d has gone high.
module strobe_rise #(parameter WIDTH = 1) (
	input  logic             clk,
	input  logic [WIDTH-1:0] d,
	output logic [WIDTH-1:0] rise
);
	logic [WIDTH-1:0] last = '1;

	always_ff @(posedge clk) last <= d;

	assign rise = d & ~last;
endmodule
