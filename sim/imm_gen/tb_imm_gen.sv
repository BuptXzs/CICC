`timescale 1ns / 1ps

module tb_imm_gen();

logic [31:0] instr;
logic [2:0]  imm_type;
logic [31:0] imm_out;

imm_gen dut (
    .instr      (instr),
    .imm_type   (imm_type),
    .imm_out    (imm_out)
);

integer errors = 0;

task automatic test_imm_gen(input logic [31:0] instr_in, input logic [2:0] imm_type_in, input logic [31:0] expected_imm_out);
    begin
        instr = instr_in;
        imm_type = imm_type_in;
        #1; // Wait for combinational logic to settle
        if (imm_out !== expected_imm_out) begin
            $display("Test FAIL for instr: %h, imm_type: %b. Expected: %h, Got: %h", instr_in, imm_type_in, expected_imm_out, imm_out);
            errors++;
        end else begin
            $display("Test PASS for instr: %h, imm_type: %b. Output: %h", instr_in, imm_type_in, imm_out);
        end
    end
endtask

initial begin
    test_imm_gen(32'h7ff00000, 3'b000, 32'h000007ff); // 未标明指令形式即不是完整指令机器码，仅用于测试立即数生成
    test_imm_gen(32'h80000000, 3'b000, 32'hfffff800);
    test_imm_gen(32'hfff00000, 3'b000, 32'hffffffff); 

    test_imm_gen(32'h00532623, 3'b001, 32'h0000000C); // SW x5, 12(x6)
    test_imm_gen(32'hfe000f80, 3'b001, 32'hffffffff);
    
    test_imm_gen(32'h00419263, 3'b010, 32'h00000008); // BNE x3, x4, +8
    test_imm_gen(32'hfe000800, 3'b010, 32'hfffffff8);

    test_imm_gen(32'h12345337, 3'b011, 32'h12345000); // LUI x6, 0x12345

    test_imm_gen(32'h008000ef, 3'b100, 32'h00000008); // JAL x1, +8
    test_imm_gen(32'h8f1ab000, 3'b100, 32'hfffab8f0); // 1 1010 1011 1000 1111 0000
    
    test_imm_gen(32'h40005013, 3'b101, 32'h00000000); // SRAI x0, x0, 0
    test_imm_gen(32'h41f05013, 3'b101, 32'h0000001f); // SRAI x0, x0, 31

    test_imm_gen(32'hffffffff, 3'b110, 32'h00000000); // Invalid imm_type, should return 0
    test_imm_gen(32'hffffffff, 3'b111, 32'h00000000); // Invalid imm_type, should return 0

    if (errors == 0) begin
        $display("All tests PASSED!");
    end else begin
        $display("%0d tests FAILED.", errors);
    end
    
    $finish;
end

endmodule
