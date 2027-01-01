`timescale 1ns/1ps

package types_pkg; 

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

endpackage
