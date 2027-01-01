

module tb_dp_wb_DFFRAM_2k(wb_dffram_if.TEST d);

	// ~~~~ imports ~~~~
	import types_pkg::*; 

	// ~~~~ testing ~~~~
	`ifdef LOCALTEST
		import tb_utils_pkg::*;
		testcase_imm tci; 
		logic [31:0] tnum;
	`endif

	// ~~~~ locals ~~~~
	localparam int unsigned RAND_SEED		= 42;
	localparam logic [8:0] 	SOLO_BLOCK_DEPTH= 256;  
	logic 	pA_prev_stall, pA_curr_stall,
			pB_prev_stall, pB_curr_stall; 


	// ~~~~	functions ~~~~
	function automatic void single_p_load(
		input bit 		is_pB, 
		input rami_t	data
	);
		if(is_pB == 1'b0) begin
			d.drv_cb.pA_req.cyc_i		<= 1'b1;
			d.drv_cb.pA_req.stb_i		<= 1'b1; 
			d.drv_cb.pA_req.ri.we_i		<= data.we_i;
			d.drv_cb.pA_req.ri.din_i	<= data.din_i;
			d.drv_cb.pA_req.ri.addr_i	<= data.addr_i;
		end
		else begin
			d.drv_cb.pB_req.cyc_i		<= 1'b1;
			d.drv_cb.pB_req.stb_i		<= 1'b1; 
			d.drv_cb.pB_req.ri.we_i		<= data.we_i;
			d.drv_cb.pB_req.ri.din_i	<= data.din_i;
			d.drv_cb.pB_req.ri.addr_i	<= data.addr_i;
		end
	endfunction

	// ~~~~	tasks ~~~~
	
	// Purpose : write zeros to entire RAM block
	task automatic zero_memory();
		d.drv_cb.pA_req.cyc_i <= 1'b1; 
		d.drv_cb.pB_req.cyc_i <= 1'b1; 

		for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
			@(d.drv_cb); 
			d.drv_cb.pA_req.stb_i		<= 1'b1; 
			d.drv_cb.pA_req.ri.we_i		<= 4'hF;
			d.drv_cb.pA_req.ri.addr_i	<= {1'b0, i[7:0], 2'b00};
			d.drv_cb.pA_req.ri.din_i	<= 32'd0; 

			d.drv_cb.pB_req.stb_i		<= 1'b1; 
			d.drv_cb.pB_req.ri.we_i		<= 4'hF;
			d.drv_cb.pB_req.ri.addr_i	<= {1'b1, i[7:0], 2'b00};
			d.drv_cb.pB_req.ri.din_i	<= 32'd0; 
		end

		d.drv_cb.pA_req.cyc_i <= 1'b0; 
		d.drv_cb.pB_req.cyc_i <= 1'b0; 
	endtask

	// Purpose : write the same value for entire RAM block
	task automatic blanket_port_write(
		input bit 			use_portB, 
		input logic [31:0]	value
	);
		if(use_portB === 1'b0) begin
			d.drv_cb.pA_req.cyc_i			<= 1'b1;
			d.drv_cb.pA_req.ri.din_i		<= value; 
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pA_req.stb_i		<= 1'b1; 
				d.drv_cb.pA_req.ri.we_i		<= 4'hF;
				d.drv_cb.pA_req.ri.addr_i	<= {1'b0, i[7:0], 2'b00};
			end
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pA_req.stb_i		<= 1'b1; 
				d.drv_cb.pA_req.ri.we_i		<= 4'hF;
				d.drv_cb.pA_req.ri.addr_i	<= {1'b1, i[7:0], 2'b00};
			end
			d.drv_cb.pA_req.cyc_i 			<= 1'b0; 
		end
		else begin
			d.drv_cb.pB_req.cyc_i			<= 1'b1;
			d.drv_cb.pB_req.ri.din_i		<= value; 
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pB_req.stb_i		<= 1'b1; 
				d.drv_cb.pB_req.ri.we_i		<= 4'hF;
				d.drv_cb.pB_req.ri.addr_i	<= {1'b0, i[7:0], 2'b00};
			end
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pB_req.stb_i		<= 1'b1; 
				d.drv_cb.pB_req.ri.we_i		<= 4'hF;
				d.drv_cb.pB_req.ri.addr_i	<= {1'b1, i[7:0], 2'b00};
			end
			d.drv_cb.pB_req.cyc_i 			<= 1'b0; 
		end
	endtask

	// Purpose : assert uniform value across entire RAM block
	task automatic blanket_port_compare(
		input bit 			use_portB, 
		input logic [31:0]	expected,
		input string err_mes
	);
		if(use_portB === 1'b0) begin
			// pre-load
			d.drv_cb.pA_req.cyc_i			<= 1'b1;
			d.drv_cb.pA_req.stb_i			<= 1'b1; 
			d.drv_cb.pA_req.ri.din_i		<= 32'd0;
			d.drv_cb.pA_req.ri.we_i			<= 4'h0;
			d.drv_cb.pA_req.ri.addr_i		<= {1'b0, 8'h0, 2'b00};

			// read all 256 on block 0
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pA_req.ri.addr_i	<= {1'b0, i[7:0], 2'b00};
				assert(d.drv_cb.pA_rsp.ro.dout_o === expected) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t||  %s | E(%0h) != S(%0h)\n\n", 
						$time, 
						err_mes, 
						expected, 
						$sampled(d.drv_cb.pA_rsp.ro.dout_o)
					);
				end
			end

			// pre-load
			d.drv_cb.pA_req.ri.addr_i		<= {1'b1, 8'h0, 2'b00};
			// read all 256 on block 1
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pA_req.ri.addr_i	<= {1'b1, i[7:0], 2'b00};
				assert(d.drv_cb.pA_rsp.ro.dout_o === expected) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t||  %s | E(%0h) != S(%0h)\n\n", 
						$time, 
						err_mes, 
						expected, 
						$sampled(d.drv_cb.pA_rsp.ro.dout_o)
					);
				end
			end
			d.drv_cb.pA_req.cyc_i 			<= 1'b0; 
		end

		else begin
			// pre-load
			d.drv_cb.pB_req.cyc_i			<= 1'b1;
			d.drv_cb.pB_req.stb_i			<= 1'b1; 
			d.drv_cb.pB_req.ri.din_i		<= 32'd0;
			d.drv_cb.pB_req.ri.we_i			<= 4'h0;
			d.drv_cb.pB_req.ri.addr_i		<= {1'b0, 8'h0, 2'b00};

			// read all 256 on block 0
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pB_req.ri.addr_i	<= {1'b0, i[7:0], 2'b00};
				assert(d.drv_cb.pB_rsp.ro.dout_o === expected) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t||  %s | E(%0h) != S(%0h)\n\n", 
						$time, 
						err_mes, 
						expected, 
						$sampled(d.drv_cb.pB_rsp.ro.dout_o)
					);
				end					
			end

			// pre-load
			d.drv_cb.pB_req.ri.addr_i		<= {1'b1, 8'h0, 2'b00};
			// read all 256 on block 1
			for(logic [8:0] i = 9'h000; i < SOLO_BLOCK_DEPTH; i=i+9'h01) begin
				@(d.drv_cb); 
				d.drv_cb.pB_req.ri.addr_i	<= {1'b1, i[7:0], 2'b00};
				assert(d.drv_cb.pB_rsp.ro.dout_o === expected) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t||  %s | E(%0h) != S(%0h)\n\n", 
						$time, 
						err_mes, 
						expected, 
						$sampled(d.drv_cb.pB_rsp.ro.dout_o)
					);
				end
			end
			d.drv_cb.pB_req.cyc_i 			<= 1'b0; 

		end
	endtask

	task automatic single_p_write(
		input bit 		is_pB, 
		input rami_t	data
	);
		if(is_pB == 1'b0) begin
			d.drv_cb.pA_req.cyc_i		<= 1'b1;
			d.drv_cb.pA_req.stb_i		<= 1'b1; 
			d.drv_cb.pA_req.ri.we_i		<= data.we_i;
			d.drv_cb.pA_req.ri.din_i	<= data.din_i;
			d.drv_cb.pA_req.ri.addr_i	<= data.addr_i;
			@(d.drv_cb); 
			d.drv_cb.pA_req.cyc_i		<= 1'b0;
		end
		else begin
			d.drv_cb.pB_req.cyc_i		<= 1'b1;
			d.drv_cb.pB_req.stb_i		<= 1'b1; 
			d.drv_cb.pB_req.ri.we_i		<= data.we_i;
			d.drv_cb.pB_req.ri.din_i	<= data.din_i;
			d.drv_cb.pB_req.ri.addr_i	<= data.addr_i;
			@(d.drv_cb); 
			d.drv_cb.pB_req.cyc_i		<= 1'b0;
		end
	endtask

	always_ff @(d.drv_cb) begin
		pA_prev_stall <= pA_curr_stall; 
		pB_prev_stall <= pB_curr_stall; 
		pA_curr_stall <= d.drv_cb.pA_rsp.stall_o; 
		pB_curr_stall <= d.drv_cb.pB_rsp.stall_o; 
	end


	// ~~~~ consume time ~~~~
	initial begin 
		

		// ~~ waveforms ~~
		$dumpfile("tb_driver_DFFRAM_2k.vcd");
		$dumpvars(0);

		// ~~ class instances ~~
		`ifdef LOCALTEST tci= new(); `endif

		// ~~ defaults ~~
		d.rstn = 1'b0;

		// ~~ fresh start ~~
		repeat(100) begin @(d.drv_cb); end
		d.rstn = 1'b1;
		repeat(100) begin @(d.drv_cb); end
		zero_memory();
		@(d.drv_cb);

		// ~~ immediate tests ~~

		// ======== T01 ========
		`ifdef LOCALTEST
		tci.new_test("D00a : Each port can access entire RAM range");
		tnum = tci.get_testnum();
		`endif

			// ~ pA writes to entire RAM block and pB confirms ~
			// note : pA is outputting old contents (zero)
			blanket_port_write(
				.use_portB	(1'b0), 
				.value		(32'hDEAD_BEEF)
			); 
			repeat(10) begin @(d.drv_cb); end
			blanket_port_compare(
				.use_portB	(1'b1), 
				.expected	(32'hDEAD_BEEF),
				.err_mes	("pA write is not what pB read")
			);
			repeat(10) begin @(d.drv_cb); end


			// ~ then pB writes to entire RAM block and pA confirms ~
			blanket_port_write(
				.use_portB	(1'b1), 
				.value		(32'h0101_0101)
			); 
			repeat(10) begin @(d.drv_cb); end
			blanket_port_compare(
				.use_portB	(1'b0), 
				.expected	(32'h0101_0101),
				.err_mes	("pB write is not what pA read")
			);
			repeat(10) begin @(d.drv_cb); end

		`ifdef LOCALTEST tci.test_done(); `endif


		// ======== T02 ========
		`ifdef LOCALTEST
		tci.new_test("D00b : Ports free to NA/R/W independent of other if no collision");
		tnum = tci.get_testnum();
		`endif
			// note1 : tested most NA/R/W perms except R&W, W&R, and R&R.
			// note2 : cannot be the same block s.t. collision occurs

			// === pA writes while pB reads ===
			single_p_load
			(
				.is_pB	(1'b0),
				.data	({4'b1111, {1'b0, 8'h12, 2'b00}, 32'hAA55_BBAA})
			); 
			single_p_load
			(
				.is_pB	(1'b1),
				.data	({4'b0000, {1'b1, 8'h12, 2'b00}, 32'h0000_0000})
			); 
			@(d.drv_cb); 

			// checking previous data was retrieved
			assert(d.drv_cb.pA_rsp.ro.dout_o === 32'h0101_0101) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pA failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'h0101_0101, 
					$sampled(d.drv_cb.pA_rsp.ro.dout_o)
				);
			end

			assert(d.drv_cb.pB_rsp.ro.dout_o === 32'h0101_0101) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pB failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'h0101_0101, 
					$sampled(d.drv_cb.pA_rsp.ro.dout_o)
				);
			end

			// ensuring new data was retrieved on same port
			single_p_load
			(
				.is_pB	(1'b0),
				.data	({4'b0000, {1'b0, 8'h12, 2'b00}, 32'h0000_0000})
			); 
			@(d.drv_cb); 

			assert(d.drv_cb.pA_rsp.ro.dout_o === 32'hAA55_BBAA) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pA failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'hAA55_BBAA, 
					$sampled(d.drv_cb.pA_rsp.ro.dout_o)
				);
			end

			// ensuring pB can read the same port
			d.drv_cb.pA_req.cyc_i <= 1'b0; 
			single_p_load
			(
				.is_pB	(1'b1),
				.data	({4'b0000, {1'b0, 8'h12, 2'b00}, 32'h0000_0000})
			); 
			@(d.drv_cb); 

			assert(d.drv_cb.pB_rsp.ro.dout_o === 32'hAA55_BBAA) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pB failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'hAA55_BBAA, 
					$sampled(d.drv_cb.pB_rsp.ro.dout_o)
				);
			end

			d.drv_cb.pB_req.cyc_i <= 1'b0; 
			repeat(10) begin @(d.drv_cb); end


			// === pA reads while pB reads ===
			single_p_load
			(
				.is_pB	(1'b0),
				.data	({4'b0000, {1'b1, 8'h12, 2'b00}, 32'h0000_0000})
			); 
			single_p_load
			(
				.is_pB	(1'b1),
				.data	({4'b0000, {1'b0, 8'h12, 2'b00}, 32'h0000_0000})
			); 
			@(d.drv_cb); 

			// checking previous data was retrieved
			assert(d.drv_cb.pA_rsp.ro.dout_o === 32'h0101_0101) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pA failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'h0101_0101, 
					$sampled(d.drv_cb.pA_rsp.ro.dout_o)
				);
			end

			assert(d.drv_cb.pB_rsp.ro.dout_o === 32'hAA55_BBAA) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| pB failed E(%0h) != S(%0h)\n\n", 
					$time, 
					32'hAA55_BBAA, 
					$sampled(d.drv_cb.pA_rsp.ro.dout_o)
				);
			end

			d.drv_cb.pA_req.cyc_i <= 1'b0; 
			d.drv_cb.pB_req.cyc_i <= 1'b0; 
			repeat(10) begin @(d.drv_cb); end

		`ifdef LOCALTEST tci.test_done(); `endif

		// ======== T03 ========
		`ifdef LOCALTEST
		tci.new_test("D01a : Single collisions demand one must wait AND stall");
		tnum = tci.get_testnum();
		`endif

			single_p_load
			(
				.is_pB	(1'b0),
				.data	({4'b1111, {1'b1, 8'hAA, 2'b00}, 32'hAA55_BBAA})
			); 
			single_p_load
			(
				.is_pB	(1'b1),
				.data	({4'b1111, {1'b1, 8'hAA, 2'b00}, 32'h55AA_AABB})
			); 
	
			@(d.drv_cb);

			// stall must occur this cycle
			assert(d.drv_cb.pA_rsp.stall_o !== d.drv_cb.pB_rsp.stall_o) else begin
				`ifdef 	LOCALTEST tci.err(); `endif
				$display("\n%0t|| stall failed pA(%0h) != pB(%0h)\n\n", 
					$time, 
					$sampled(d.drv_cb.pA_rsp.stall_o), 
					$sampled(d.drv_cb.pB_rsp.stall_o)
				);
			end

			d.drv_cb.pA_req.cyc_i <= 1'b0; 
			@(d.drv_cb);
			d.drv_cb.pB_req.cyc_i <= 1'b0; 
			repeat(10) begin @(d.drv_cb); end
		`ifdef LOCALTEST tci.test_done(); `endif


		// ======== T04 ========
		`ifdef LOCALTEST
		tci.new_test("D01b : Continuous collisions demand alternating stalls");
		tnum = tci.get_testnum();
		`endif

			single_p_load
			(
				.is_pB	(1'b0),
				.data	({4'b1111, {1'b1, 8'hAA, 2'b00}, 32'hAA55_BBAA})
			); 
			single_p_load
			(
				.is_pB	(1'b1),
				.data	({4'b1111, {1'b1, 8'hAA, 2'b00}, 32'h55AA_AABB})
			); 
	
			@(d.drv_cb);
			@(d.drv_cb); // avoid tb artifact hiccup

			repeat(25) begin
				
				#1; //avoid race cond

				assert(d.drv_cb.pA_rsp.stall_o !== d.drv_cb.pB_rsp.stall_o) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t|| stall failed pA(%0h) != pB(%0h)\n\n", 
						$time, 
						$sampled(d.drv_cb.pA_rsp.stall_o), 
						$sampled(d.drv_cb.pB_rsp.stall_o)
					);
				end

				assert(d.drv_cb.pA_rsp.stall_o !== pA_prev_stall) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t|| pA stall failed to alternate past(%0h) != curr(%0h)\n\n", 
						$time, 
						pA_prev_stall, 
						$sampled(d.drv_cb.pA_rsp.stall_o)
					);
				end

				assert(d.drv_cb.pB_rsp.stall_o !== pB_prev_stall) else begin
					`ifdef 	LOCALTEST tci.err(); `endif
					$display("\n%0t|| pB stall failed to alternate past(%0h) != curr(%0h)\n\n", 
						$time, 
						pB_prev_stall, 
						$sampled(d.drv_cb.pB_rsp.stall_o)
					);
				end

				@(d.drv_cb);
			end

			d.drv_cb.pA_req.cyc_i <= 1'b0; 
			@(d.drv_cb); // manager holds to process pB request
			d.drv_cb.pB_req.cyc_i <= 1'b0; 
			repeat(10) begin @(d.drv_cb); end


		`ifdef LOCALTEST tci.test_done(); `endif

		$finish; 
	end
endmodule
