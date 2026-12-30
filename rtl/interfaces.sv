typedef struct packed
{
	logic 			block;		//MSB
	logic [7:0]		laddr;
	logic [1:0]		byte_offset;
} addr_t;

typedef struct packed 
{
	logic [3:0] 	we_i;
	addr_t			addr_i;
	logic [31:0]	din_i;
} rami_t;

typedef struct packed 
{
	logic [31:0]	dout_o;
} ramo_t;

typedef struct packed 
{
	logic			cyc_i; 
	logic			stb_i;
	rami_t			ri;
} wishram_req_t;

typedef struct packed 
{
	logic			stall_o; 
	logic			ack_o;
	ramo_t			ro;
} wishram_rsp_t;


interface wb_dffram_if(input logic clk_i); 

	logic 			rstn;
	wishram_req_t	pA_req, pB_req;
	wishram_rsp_t	pA_rsp, pB_rsp;

	clocking drv_cb @(posedge clk_i);
		default input #0 output #0;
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
