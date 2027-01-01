`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/25/2026 06:38:30 PM
// Design Name: 
// Module Name: tb_utils_pkg
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

package tb_utils_pkg;

    /*
        Class testcase
        
        - Purpose : track test number and number of errors
    
    
    */
    class testcase_imm;
        // ~~ attributes ~~
        int unsigned err_cnt;
        int unsigned testnum;
        
        // ~~ constructors ~~
        function new();
            this.err_cnt = 0;
            this.testnum = 0;
        endfunction
        
        // ~~ methods ~~
        function void new_test(input string mes);
            this.testnum = this.testnum + 1;
            this.err_cnt = 0;
            $display("\nStarting IMM TC%0d : %s", this.testnum, mes);
        endfunction
        
        function void err(); 
            this.err_cnt = this.err_cnt + 1; 
        endfunction: err 

        function void test_done();
            if(err_cnt > 0) begin
                $display(" ~ IMM TC%0d complete : %0d ERRORS\n", this.testnum, this.err_cnt);
            end
            
            else begin
                $display(" ~ IMM TC%0d complete : SUCCESS\n", this.testnum);
            end
        endfunction
        
        function int get_testnum();
            return this.testnum; 
        endfunction
        
        function void print_subtest(input string mes);
            $display("|-%s", mes);
        endfunction
        
    endclass
 
	class testcase_conc;
        // ~~ attributes ~~
        int unsigned err_cnt;
        
        // ~~ constructors ~~
        function new();
            this.err_cnt = 0;
        endfunction
        
        // ~~ methods ~~
        function void new_test();
            this.err_cnt = 0;
            $display("\n| ============= Concurrents Running ============= |\n");
        endfunction
        
        function void err(); 
            this.err_cnt = this.err_cnt + 1; 
        endfunction: err 

        function void test_done();
            if(err_cnt > 0) begin
                $display("\n\n| ======= Concurrents FAILED w/ %0d ERRORS ====== |\n", this.err_cnt);
            end
            else begin
                $display("\n\n| ============ Concurrents SUCCEEDED ============ |\n");
            end
        endfunction

    endclass
   
endpackage
