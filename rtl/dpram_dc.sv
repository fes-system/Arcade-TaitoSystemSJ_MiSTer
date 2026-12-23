// SPDX-License-Identifier: GPL-3.0-or-later
// FES: written for fes-system in place of upstream's dpram_dc.vhd, which
// carries no licence. Two-port RAM: reads are registered and a port that
// writes reads back the new data. Upstream's byte enables, output registers
// and init file are left out, as no instance in this core uses them.
// Agilex 5 has no two-port block RAM with two clocks. This core runs on one
// clock, so clock_a clocks both ports.
module dpram_dc #(
	parameter widthad_a = 8,
	parameter width_a   = 8
) (
	input  logic                 clock_a,
	input  logic [widthad_a-1:0] address_a,
	input  logic [width_a-1:0]   data_a = '0,
	input  logic                 wren_a = 1'b0,
	output logic [width_a-1:0]   q_a,

	input  logic                 clock_b,
	input  logic [widthad_a-1:0] address_b = '0,
	input  logic [width_a-1:0]   data_b = '0,
	input  logic                 wren_b = 1'b0,
	output logic [width_a-1:0]   q_b
);
	logic [width_a-1:0] memory [2**widthad_a];

	always @(posedge clock_a) begin
		if (wren_a) begin
			memory[address_a] <= data_a;
			q_a <= data_a;
		end
		else
			q_a <= memory[address_a];
	end

	always @(posedge clock_a) begin
		if (wren_b) begin
			memory[address_b] <= data_b;
			q_b <= data_b;
		end
		else
			q_b <= memory[address_b];
	end
endmodule

// FES: the same RAM for an instance that writes from both ports. Agilex 5 has
// no block RAM with two write ports that returns the old word when one port
// reads what the other writes, so without no_rw_check Quartus builds this from
// registers. Upstream's altsyncram left that case undefined too.
module dpram_dc_2w #(
	parameter widthad_a = 8,
	parameter width_a   = 8
) (
	input  logic                 clock_a,
	input  logic [widthad_a-1:0] address_a,
	input  logic [width_a-1:0]   data_a,
	input  logic                 wren_a,
	output logic [width_a-1:0]   q_a,

	input  logic                 clock_b,
	input  logic [widthad_a-1:0] address_b,
	input  logic [width_a-1:0]   data_b,
	input  logic                 wren_b,
	output logic [width_a-1:0]   q_b
);
	(* ramstyle = "M20K, no_rw_check" *) logic [width_a-1:0] memory [2**widthad_a];

	always @(posedge clock_a) begin
		if (wren_a) begin
			memory[address_a] <= data_a;
			q_a <= data_a;
		end
		else
			q_a <= memory[address_a];
	end

	always @(posedge clock_a) begin
		if (wren_b) begin
			memory[address_b] <= data_b;
			q_b <= data_b;
		end
		else
			q_b <= memory[address_b];
	end
endmodule

// FES: the same RAM for an instance that writes from port B only and reads
// from both. Agilex 5 has no block RAM that reads and writes on one port and
// returns the old word on the other, so this keeps two copies, one for each
// reader. Every read is defined, and matches dpram_dc clock for clock.
module dpram_dc_2r #(
	parameter widthad_a = 8,
	parameter width_a   = 8
) (
	input  logic                 clock_a,
	input  logic [widthad_a-1:0] address_a,
	output logic [width_a-1:0]   q_a,

	input  logic                 clock_b,
	input  logic [widthad_a-1:0] address_b,
	input  logic [width_a-1:0]   data_b,
	input  logic                 wren_b,
	output logic [width_a-1:0]   q_b
);
	dpram_dc #(.widthad_a(widthad_a), .width_a(width_a)) copy_a (
		.clock_a(clock_a), .address_a(address_a), .data_a('0), .wren_a(1'b0), .q_a(q_a),
		.clock_b(clock_b), .address_b(address_b), .data_b(data_b), .wren_b(wren_b), .q_b()
	);
	dpram_dc #(.widthad_a(widthad_a), .width_a(width_a)) copy_b (
		.clock_a(clock_a), .address_a(address_b), .data_a(data_b), .wren_a(wren_b), .q_a(q_b),
		.clock_b(clock_b), .address_b('0), .data_b('0), .wren_b(1'b0), .q_b()
	);
endmodule
