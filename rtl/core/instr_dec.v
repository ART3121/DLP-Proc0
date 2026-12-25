// ======================================================================== //
// Module Name: instr_dec
// Author:      Arthur Araújo Martins
// Date:        2026-12-25
//
// Description: Instruction decoder. Turns the 8-bit opcode into the
//              10-bit control word {src_b[1:0], ld, we, wx, ax, op_ula[3:0]}.
//              For the conditional jumps, ld comes from a flag: zero for
//              JIZ and JNZ, neg (acc < 0) for JNG. src_b picks ALU
//              operand B: 00 RAM data, 01 the sign-extended operand
//              (LDI, ADI), 10 the X register (TXA).
//              wx = 1 loads acc[7:0] into X (MVX); ax = 1 makes the RAM
//              address X + operand instead of the operand (LDR, STR).
//              Opcodes must match program/montador.py.
// ======================================================================== //
// Opcodes em grupos pelo digito hexadecimal de cima. Nos grupos 0, 1, 4 e 5,
// o digito de baixo e o codigo da operacao da ULA (op_ula); o grupo diz de
// onde vem o operando B.
//   0x0X  ULA, operando B = mem[operand]      0x3X  copia do acc para fora
//   0x1X  ULA, operando B = operand           0x4X  ULA, operando B = mem[X + operand]
//   0x2X  saltos                              0x5X  ULA, operando B = X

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
`define JNG                     8'h23
`define HLT                     8'h2F
// Copia do acc para a memoria ou para o X
`define SET                     8'h30
`define STR                     8'h31
`define MVX                     8'h32
// ULA com memoria indexada pelo X
`define LDR                     8'h44
// ULA com o X
`define TXA                     8'h54

module instr_dec(
    input   [7:0] opcode,
    input         zero,
    input         neg,
    output        we, ld, wx, ax,
    output  [1:0] src_b,
    output  [3:0] op_ula
);

    reg [9:0] data;      // {src_b[1:0], ld, we, wx, ax, op_ula[3:0]}

    always @(*) begin
        case (opcode)
        //                 src ld we wx ax op_ula
            `ADD:    data = 10'b00_0_0_0_0_0000;
            `SUB:    data = 10'b00_0_0_0_0_0001;
            `MUL:    data = 10'b00_0_0_0_0_0010;
            `DIV:    data = 10'b00_0_0_0_0_0011;
            `LOD:    data = 10'b00_0_0_0_0_0100;
            `NOP:    data = 10'b00_0_0_0_0_0101;
            `AND:    data = 10'b00_0_0_0_0_0110;
            `OR:     data = 10'b00_0_0_0_0_0111;
            `XOR:    data = 10'b00_0_0_0_0_1000;
            `NOT:    data = 10'b00_0_0_0_0_1001;
            `ADI:    data = 10'b01_0_0_0_0_0000;
            `LDI:    data = 10'b01_0_0_0_0_0100;
            `JMP:    data = 10'b00_1_0_0_0_0101;
            `JIZ:    data = {2'b00,  zero, 3'b000, 4'b0101}; 
            `JNZ:    data = {2'b00, ~zero, 3'b000, 4'b0101}; 
            `JNG:    data = {2'b00,  neg,  3'b000, 4'b0101};   // acc < 0
            `HLT:    data = 10'b00_1_0_0_0_0101;  
            `SET:    data = 10'b00_0_1_0_0_0101;  
            `STR:    data = 10'b00_0_1_0_1_0101;   
            `MVX:    data = 10'b00_0_0_1_0_0101;   
            `LDR:    data = 10'b00_0_0_0_1_0100;
            `TXA:    data = 10'b10_0_0_0_0_0100;
            default: data = 10'b00_0_0_0_0_0101;   
        endcase
    end

    assign src_b  = data[9:8];
    assign ld     = data[7];
    assign we     = data[6];
    assign wx     = data[5];
    assign ax     = data[4];
    assign op_ula = data[3:0];
endmodule
