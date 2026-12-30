/*
*	Purpose :	Vertically combine two DFFRAM256x32 macros
*				for 512x32 = 2k RAM module. Collision avoidance
*				included.
*	
*	Author :	WhisperingRock
*
*	Version:	0.1
*
*	NOTE:	Byte offset in addr not used for word offset
*/ 
`timescale 1ns/1ps

module dp_wb_DFFRAM_512x32(wb_dffram_if.DUT d);

	// ~~~~ local vars ~~~~
	localparam NPORTS	= 2;
	localparam RAMB0	= 1'b0;
	localparam RAMB1	= 1'b1;
	localparam PORTA	= 1'b0; 

	// ~~ active signals ~~
	wire 		pA_active		= 	d.pA_req.cyc_i &&
									d.pA_req.stb_i &&
									d.rstn; 

	wire		pB_active		= 	d.pB_req.cyc_i &&
									d.pB_req.stb_i &&
									d.rstn; 

	wire		dual_active		= 	pA_active && pB_active;

	wire		pA_block_req	= 	d.pA_req.ri.addr_i.block; 
	wire		pB_block_req	= 	d.pB_req.ri.addr_i.block; 
	wire		same_block		=	(pA_block_req === pB_block_req);

	wire [7:0]	pA_local_addr	= 	d.pA_req.ri.addr_i.laddr;
	wire [7:0]	pB_local_addr	= 	d.pB_req.ri.addr_i.laddr;

	wire 		collision		=	dual_active && same_block;

	// ~~ reactive signals ~~ 
	logic [NPORTS-1:0][3:0]		we;
	logic [NPORTS-1:0]			en;
	logic [NPORTS-1:0][7:0]		addr;
	logic [NPORTS-1:0][31:0]	din;
	logic [NPORTS-1:0][31:0]	dout;

	logic						sel_in,
								sel_out,
								R0_en, R0_ACK_next,
								R1_en, R1_ACK_next,
								stale_port_curr,
								stale_port_next;

	assign en[RAMB0] 			= R0_en; 
	assign en[RAMB1] 			= R1_en; 

	// ~~~~ instantiations ~~~~
	genvar i; 
	generate
		for(i = 0; i < NPORTS; i=i+1) begin
			DFFRAM256x32 RAM(
				.CLK	(d.clk_i),
				.WE0	(we[i]),
				.EN0	(en[i]),
				.Di0	(din[i]),
				.Do0	(dout[i]),
				.A0		(addr[i])
			);
		end
	endgenerate

	// ~~~~ synch logic ~~~~
	always @(posedge d.clk_i) begin

		// priority 0 : reset
		if(d.rstn === 1'b0) begin
			stale_port_curr <= PORTA;
			sel_out			<= 1'b0; 
			R0_ACK_next		<= 1'b0;
			R1_ACK_next		<= 1'b0;
		end

		// priority 1 : pipe flow
		else begin
			sel_out			<= sel_in;
			R0_ACK_next		<= R0_en;
			R1_ACK_next		<= R1_en;
			stale_port_curr	<= stale_port_next;
		end
	end

	// ~~~~ comb logic ~~~~
	always_comb begin

		// ~~ defaults ~~
		sel_in				= 1'b0;
		R0_en				= 1'b0; 
		R1_en				= 1'b0;

		d.pA_rsp.stall_o	= 1'b1;
		d.pB_rsp.stall_o	= 1'b1;
		stale_port_next		= PORTA;



		// ~~ collision control ~~
		if(collision) begin
			sel_in			= pA_block_req ^ stale_port_curr;
			R0_en			= !pA_block_req; 
			R1_en			= pA_block_req; 

			d.pA_rsp.stall_o= stale_port_curr;
			d.pB_rsp.stall_o= !stale_port_curr;
			stale_port_next	= !stale_port_curr; // alternate priority
		end

		else begin
			if(dual_active) begin sel_in		= pA_block_req; end
			else begin
				sel_in		= (pA_active && pA_block_req) ||
								(pB_active && !pB_block_req);
			end

			R0_en			= (pA_active && !pA_block_req) ||
								(pB_active && !pB_block_req);

			R1_en			= (pA_active && pA_block_req) ||
								(pB_active && pB_block_req);

			d.pA_rsp.stall_o= !pA_active;
			d.pB_rsp.stall_o= !pB_active;
			stale_port_next	= stale_port_curr; // retain priority
		end




		// ~~ input mux logic ~~
		if(sel_in === 1'b0) begin
			we	[RAMB0]		= d.pA_req.ri.we_i;
			addr[RAMB0]		= pA_local_addr;
			din	[RAMB0]		= d.pA_req.ri.din_i;

			we	[RAMB1]		= d.pB_req.ri.we_i;
			addr[RAMB1]		= pB_local_addr;
			din	[RAMB1]		= d.pB_req.ri.din_i;
		end
		else begin
			we	[RAMB0]		= d.pB_req.ri.we_i;
			addr[RAMB0]		= pB_local_addr;
			din	[RAMB0]		= d.pB_req.ri.din_i;

			we	[RAMB1]		= d.pA_req.ri.we_i;
			addr[RAMB1]		= pA_local_addr;
			din	[RAMB1]		= d.pA_req.ri.din_i;
		end

		// ~~ output mux logic ~~
		if(sel_out === 1'b0) begin
			{
				d.pB_rsp.ack_o, 
				d.pB_rsp.ro.dout_o, 
				d.pA_rsp.ack_o, 
				d.pA_rsp.ro.dout_o
			} = 
			{
				{R1_ACK_next, dout[RAMB1]},
				{R0_ACK_next, dout[RAMB0]}
			};
		end
		else begin
			{
				d.pB_rsp.ack_o, 
				d.pB_rsp.ro.dout_o, 
				d.pA_rsp.ack_o, 
				d.pA_rsp.ro.dout_o
			} = 
			{
				{R0_ACK_next, dout[RAMB0]},
				{R1_ACK_next, dout[RAMB1]}

			};
		end
	end

endmodule
