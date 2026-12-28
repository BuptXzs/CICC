`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/12/28 20:04:41
// Design Name: 
// Module Name: tb_smoke_count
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


module tb_smoke_count();

reg clk,rst,en;
wire [3:0] count;
integer error;
smoke_counter u1(
		.clk	(clk),
		.rst	(rst),
		.en		(en),
		.count	(count)
);

always #5 clk = ~clk;

initial begin
	error = 0;
	clk = 1;
	rst = 1;
	en  = 0;
	#51
	rst = 0;
	en  = 1;
	#10
	check(1);
	#10
	check(2);
	#10
	check(3);
	#10
	check(4);
	#10
	check(5);
	#10
	check(6);
	#10
	check(7);
	#10
	check(8);
	
	en  = 0;
	#80
	en 	= 1;
	
	#10
	check(9);
	#10
	check(10);
	#10
	check(11);
	#10
	check(12);
	#10
	check(13);
	#10
	check(14);
	#10
	check(15);
	#10
	check(0);
	#51
	rst = 1;
	#10;
	if(count !== 4'd0)begin
		error = error + 1;
	end
	if(error == 0) begin
		$display("PASS");
	end else begin
		$display("FAIL");
	end
	$finish;
end

task check;
	input [3:0] num;
	
	begin
		if(count !== num) begin
			$display("error! time=%t count should be %d, but %d", $realtime, num, count);
			error = error + 1;
		end
	end
endtask

endmodule
