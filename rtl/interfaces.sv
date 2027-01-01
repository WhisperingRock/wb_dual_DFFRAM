interface wb_dffram_if(input logic clk_i); 
	
	import types_pkg::*;

	logic 			rstn;
	wishram_req_t	pA_req, pB_req;
	wishram_rsp_t	pA_rsp, pB_rsp;

	clocking drv_cb @(posedge clk_i);
		default input #0 output #2ns;
		output	pA_req, pB_req;
		input	pA_rsp, pB_rsp;
	endclocking

	clocking mon_cb @(posedge clk_i);
		//default input #1step output #0;
		input	pA_req, pB_req,
				pA_rsp, pB_rsp;
	endclocking


	modport TEST 
	(
		clocking	drv_cb,
		output		rstn 
	); 

	modport DUT 
	(
		input		clk_i, rstn,
					pA_req, pB_req,	
		output		pA_rsp, pB_rsp	
	); 

	modport MONITOR
	(
		clocking	mon_cb,
		input 		rstn
	); 
endinterface
