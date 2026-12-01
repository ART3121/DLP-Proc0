// ======================================================================== //
// Module Name: instr_dec
// Author:      Arthur Araújo Martins
// Date:        2026-11-24
//
// Description: Instruction decoder. Turns the 4-bit opcode into the
//              control word {imm, ld, we, op_ula}. For the conditional
//              jumps (JIZ, JNZ), ld comes from the zero flag. imm = 1
//              (LDI, ADI) makes ALU operand B the sign-extended 4-bit
//              field of the instruction instead of the RAM data.
//              Opcodes must match program/montador.py.
// ======================================================================== //
`define ADD                     4'b0000
`define SUB                     4'b0001
`define MUL                     4'b0010
`define DIV                     4'b0011 
`define LOD                     4'b0100
`define NOP                     4'b0101
`define SET                     4'b0110
`define JMP                     4'b0111
`define JIZ                     4'b1000
`define JNZ                     4'b1001
`define HLT                     4'b1010
`define LDI                     4'b1011
`define ADI                     4'b1100

module instr_dec(
    input   [3:0] opcode,
    input         zero,         
    output        we,ld,imm,
    output  [2:0] op_ula
);
    
    reg [5:0] data;
always @(*)begin
    case(opcode)
        `ADD: data = 6'b000000; // ADD
        `SUB: data = 6'b000001; // SUB
        `MUL: data = 6'b000010; // MLT
        `DIV: data = 6'b000011; // DIV
        `LOD: data = 6'b000100; // LOD
        `NOP: data = 6'b000101; // NOP
        `SET: data = 6'b001101; // SET
        `JMP: data = 6'b010101; // JMP
        `JIZ: data = {1'b0, zero, 4'b0101}; // salta se acc == 0
        `JNZ: data = {1'b0,~zero, 4'b0101}; // salta se acc != 0
        `HLT: data = 6'b010101; // HLT
        `LDI: data = 6'b100100; // LDI
        `ADI: data = 6'b100000; // ADI
        default: data = 6'b000101;
    endcase
end

    assign imm    = data[5];
    assign we     = data[3];    
    assign ld     = data[4];
    assign op_ula = data[2:0];
endmodule
