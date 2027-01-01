// tb_dp_wishbone.sv

module tb_dp_wishbone(wb_dffram_if.MONITOR d); 

	// ~~~~ locals ~~~~

	`ifdef LOCALTEST
		import tb_utils_pkg::*;
		testcase_conc tcc; 
	`endif

	// ~~~~ functions ~~~~

	// ~~~~ tasks ~~~~

	// ~~~~ concurrents ~~~~
	`ifdef USE_SVA

		// ~~ sequences ~~
		sequence pA_active; 
			d.mon_cb.pA_req.cyc_i &&
			d.mon_cb.pA_req.stb_i;
		endsequence

		sequence pB_active; 
			d.mon_cb.pB_req.cyc_i &&
			d.mon_cb.pB_req.stb_i;
		endsequence

		sequence dual_active; 
			pA_active && pB_active; 
		endsequence

		sequence same_block; 
			d.mon_cb.pA_req.ri.addr_i.block ===
			d.mon_cb.pB_req.ri.addr_i.block;
		endsequence

		sequence collision_occuring; 
			dual_active && same_block; 
		endsequence

		sequence one_stall; 
			d.mon_cb.pA_rsp.stall_o ^
			d.mon_cb.pB_rsp.stall_o
		endsequence

		// ~~ properties ~~

		// "If ACK, then must have been previously requested"
		property pA_ACK_trigger; 
			@(d.mon_cb) disable iff(!d.rstn)
				d.mon_cb.pA_rsp.ack_o |->	$past(pA_active, 1) ||
											$past(pA_active, 2);
		endproperty
		property pB_ACK_trigger; 
			@(d.mon_cb) disable iff(!d.rstn)
				d.mon_cb.pB_rsp.ack_o |->	$past(pB_active, 1) ||
											$past(pB_active, 2);
		endproperty

		// "ACK only valid for one cycle"
		property pA_ACK_duration; 
			@(d.mon_cb) disable iff(!d.rstn)
				(!pA_active && d.mon_cb.pA_rsp.ack_o) |=> 
					(d.mon_cb.pA_rsp.ack_o === 1'b0);
		endproperty
		property pB_ACK_duration; 
			@(d.mon_cb) disable iff(!d.rstn)
				(!pB_active && d.mon_cb.pB_rsp.ack_o) |=>
				   	(d.mon_cb.pB_rsp.ack_o === 1'b0);
		endproperty

		// "Requested will eventually ACK"
		property pA_eventual_ACK; 
			@(d.mon_cb) disable iff(!d.rstn)
				pA_active |=> ##[0:2] d.mon_cb.pA_rsp.ack_o;
		endproperty
		property pB_eventual_ACK; 
			@(d.mon_cb) disable iff(!d.rstn)
				pB_active |=> ##[0:2] d.mon_cb.pB_rsp.ack_o;
		endproperty

		property collision_to_stall; 
			@(d.mon_cb) disable iff(!d.rstn)
				collision_occuring |-> one_stall
		endproperty

		property manager_holds_pA; 
			@(d.mon_cb) disable iff(!d.rstn)
				(pA_active && d.mon_cb.pA_rsp.stall_o) |=>	
					$stable(pA_active) && $stable(d.mon_cb.pA_req) 
		endproperty

		property manager_holds_pB; 
			@(d.mon_cb) disable iff(!d.rstn)
				(pB_active && d.mon_cb.pB_rsp.stall_o) |=>	
					$stable(pB_active) && $stable(d.mon_cb.pB_req) 
		endproperty


		// ~~ assertions ~~
		W00A : assert property(pA_ACK_trigger) else begin
			$display("| == WB CONC == | %0t : FAIL pA_ACK_trigger", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end
		W00B : assert property(pB_ACK_trigger) else begin
			$display("| == WB CONC == | %0t : FAIL pB_ACK_trigger", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end

		W01A : assert property(pA_eventual_ACK) else begin
			$display("| == WB CONC == | %0t : FAIL pA_eventual_ACK", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end
		W01B : assert property(pB_eventual_ACK) else begin
			$display("| == WB CONC == | %0t : FAIL pB_eventual_ACK", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end

		W03 : assert property(collision_to_stall) else begin
			$display("| == WB CONC == | %0t : FAIL Incorrect stall on collision", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end

		W04A : assert property(pA_ACK_duration) else begin
			$display("| == WB CONC == | %0t : FAIL pA_ACK_duration", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end
		W04B : assert property(pB_ACK_duration) else begin
			$display("| == WB CONC == | %0t : FAIL pB_ACK_duration", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end

		W06A: assert property(manager_holds_pA) else begin
			$display("| == WB CONC == | %0t : FAIL manager didn't hold pA when stalled", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end
		W06B: assert property(manager_holds_pB) else begin
			$display("| == WB CONC == | %0t : FAIL manager didn't hold pB when stalled", $time); 
			`ifdef 	LOCALTEST tcc.err(); `endif
		end

		initial begin
			`ifdef LOCALTEST 
				tcc	= new(); 
				tcc.new_test();
			`endif
		end
		final begin
			`ifdef LOCALTEST tcc.test_done(); `endif
		end

	`endif

endmodule
