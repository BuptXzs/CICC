`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/12/28 19:59:41
// Design Name: 
// Module Name: smoke_counter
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


module smoke_counter(
    input 			clk,
    input 			rst,		// 暂时使用同步高复位，不代表已确定复位方案
    input 			en,
    output [3:0] 	count
    );
   	
reg [3:0] count_reg;
assign count = count_reg;

always @(posedge clk) begin
	if(rst) begin
		count_reg <= 4'd0;
	end else if(en) begin
		count_reg <= count_reg + 4'd1;
	end
end

endmodule
