// ======================================================================== //
// Module Name: instr_dec
// Author:      Arthur Araújo Martins
// Date:        2026-11-24
//
// Description: Instruction decoder. Turns the 8-bit opcode into the
//              7-bit control word {imm, ld, we, op_ula[3:0]}. For the
//              conditional jumps (JIZ, JNZ), ld comes from the zero
//              flag. imm = 1 (LDI, ADI) makes ALU operand B the
//              sign-extended operand instead of the RAM data.
//              Opcodes must match program/montador.py.
// ======================================================================== //
// Opcodes em grupos pelo digito hexadecimal de cima. Nos grupos 0 e 1, o
// digito de baixo e o codigo da operacao da ULA (op_ula).
//   0x0X  ULA, operando B da memoria       0x2X  saltos
//   0x1X  ULA, operando B imediato         0x3X  escrita na memoria

// ULA com memoria
`define ADD                     8'h00
`define SUB                     8'h01
`define MUL                     8'h02
`define DIV                     8'h03
`define LOD                     8'h04
`define NOP                     8'h05
`define AND                     8'h06
`define OR                      8'h07
`define XOR                     8'h08
`define NOT                     8'h09
// ULA com imediato
`define ADI                     8'h10
`define LDI                     8'h14
// Saltos (HLT e um salto para a propria linha)
`define JMP                     8'h20
`define JIZ                     8'h21
`define JNZ                     8'h22
`define HLT                     8'h2F
// Escrita na memoria
`define SET                     8'h30

module instr_dec(
    input   [7:0] opcode,
    input         zero,         
    output        we,ld,imm,
    output  [3:0] op_ula
);
    
    reg [6:0] data;      // {imm, ld, we, op_ula[3:0]}

    always @(*) begin
        case (opcode)
        //                   imm ld we op_ula
        // ULA com memoria: operando B = RAM[operand]
            `ADD:    data = 7'b0_0_0_0000;
            `SUB:    data = 7'b0_0_0_0001;
            `MUL:    data = 7'b0_0_0_0010;
            `DIV:    data = 7'b0_0_0_0011;
            `LOD:    data = 7'b0_0_0_0100;
            `NOP:    data = 7'b0_0_0_0101;
            `AND:    data = 7'b0_0_0_0110;
            `OR:     data = 7'b0_0_0_0111;
            `XOR:    data = 7'b0_0_0_1000;
            `NOT:    data = 7'b0_0_0_1001;   
        // ULA com imediato: operando B = operand estendido
            `ADI:    data = 7'b1_0_0_0000;
            `LDI:    data = 7'b1_0_0_0100;
        // Saltos: a ULA fica em NOP para o acc nao mudar
            `JMP:    data = 7'b0_1_0_0101;
            `JIZ:    data = {1'b0,  zero, 1'b0, 4'b0101};  // acc == 0
            `JNZ:    data = {1'b0, ~zero, 1'b0, 4'b0101};  // acc != 0
            `HLT:    data = 7'b0_1_0_0101;   // salta para a propria linha
        // Escrita na memoria
            `SET:    data = 7'b0_0_1_0101;   // RAM[operand] = acc
            default: data = 7'b0_0_0_0101;   // codigo nao usado: NOP
        endcase
    end

    assign imm    = data[6];
    assign ld     = data[5];
    assign we     = data[4];
    assign op_ula = data[3:0];
endmodule
