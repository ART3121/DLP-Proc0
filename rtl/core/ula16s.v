// ======================================================================== //
// Module Name: ula16s
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 16-bit signed ALU. a = acc, b = op_b: RAM[addr] or the
//              sign-extended immediate, chosen in proc_core.
//              opcode: 000 ADD, 001 SUB, 010 MUL, 011 DIV, 100 LOAD,
//              101 NOP.
// ======================================================================== //
module ula16s (
    input      signed [15:0] acc_out,
    input      signed [15:0] op_b,
    input             [ 2:0] opcode,
    output reg signed [15:0] r
);
    wire signed [15:0] a = acc_out;
    wire signed [15:0] b = op_b;

    always @(*) begin
        case (opcode)
            3'b000:  r = a + b; // ADD
            3'b001:  r = a - b; // SUB
            3'b010:  r = a * b; // MUL
            3'b011:  r = a / b; // DIV
            3'b100:  r = b;     // LOAD
            3'b101:  r = a;     // NOP
            default: r = a;
        endcase
    end

endmodule
