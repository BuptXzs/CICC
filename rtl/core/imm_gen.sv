`timescale 1ns / 1ps

module imm_gen (
    input   logic [31:0] instr      ,
    input   logic [2:0]  imm_type   ,
    output  logic [31:0] imm_out    
);

enum logic [2:0] {
    IMM_I       = 3'b000,
    IMM_S       = 3'b001,
    IMM_B       = 3'b010,
    IMM_U       = 3'b011,
    IMM_J       = 3'b100,
    IMM_SHAMT   = 3'b101    // 偏移量立即数指令在RSIC-V中被归为I型，但是在提取字段时不同于I型(RV32I只提取5位数字，RV64I只提取6位数字)，所以必须单独列出
} imm_type_e;

always_comb begin
    case (imm_type)
        IMM_I:      imm_out = {{20{instr[31]}}, instr[31:20]};
        IMM_S:      imm_out = {{20{instr[31]}}, instr[31:25], instr[11:7]};
        IMM_B:      imm_out = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
        IMM_U:      imm_out = {instr[31:12], 12'b0};
        IMM_J:      imm_out = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
        IMM_SHAMT:  imm_out = {27'b0, instr[24:20]};
        default:    imm_out = 32'b0;
    endcase
end

endmodule