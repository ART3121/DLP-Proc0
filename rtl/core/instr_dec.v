// ======================================================================== //
// Module Name: instr_dec
// Author:      Arthur Araújo Martins
// Date:        2026-11-24
//
// Description: Instruction decoder. Turns the 4-bit opcode into the
//              control word {ld, we, op_ula}. For the conditional jumps
//              (JIZ, JNZ), ld comes from the zero flag.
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

module instr_dec(
    input   [3:0] opcode,
    input         zero,         
    output        we,ld,
    output  [2:0] op_ula
);
reg [4:0] data;

always @(*)begin
    case(opcode)
        `ADD: data = 5'b00000; // ADD
        `SUB: data = 5'b00001; // SUB
        `MUL: data = 5'b00010; // MLT
        `DIV: data = 5'b00011; // DIV
        `LOD: data = 5'b00100; // LOD
        `NOP: data = 5'b00101; // NOP
        `SET: data = 5'b01101; // SET
        `JMP: data = 5'b10101; // JMP
        `JIZ: data = { zero, 4'b0101}; // salta se acc == 0
        `JNZ: data = {~zero, 4'b0101}; // salta se acc != 0
        `HLT: data = 5'b10101; // HLT
        default: data = 5'b00101;
    endcase
end

assign op_ula = data[2:0];
assign we = data[3];
assign ld = data[4];

endmodule
