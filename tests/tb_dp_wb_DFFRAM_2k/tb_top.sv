
module tb_top();

	timeunit 				1ns; 
	timeprecision			1ps; 

	logic					clk = 1'b0;

	// ~~ gate-level ~~
	`ifdef GATELEVEL
		wire VPWR;
		wire VGND;
		assign VPWR = 1'b1;
		assign VGND = 1'b0;
	`endif

	// ~~ heartbeat ~~
	always #10 clk = ~clk;

	// ~~ interface ~~
	wb_dffram_if wbram_if(clk);

	// ~~ instantiations ~~
	dp_wb_DFFRAM_512x32 dut1
	(
		.d				(wbram_if.DUT)

		`ifdef GATELEVEL
		,
		.VPWR			(VPWR),
		.VGND			(VGND)
		`endif
	); 

	// ~~ test driver ~~
	tb_dp_wb_DFFRAM_2k ram_tb
	(
		.d				(wbram_if.TEST)
	);

	// ~~ bus monitor testing ~~
	tb_dp_wishbone bus_tb
	(
		.d				(wbram_if.MONITOR)
	); 	

endmodule
