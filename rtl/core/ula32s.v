// ======================================================================== //
// Module Name: ula32s
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 32-bit signed ALU. a = acc, b = op_b: RAM[addr] or the
//              sign-extended immediate, chosen in proc_core.
//              opcode: 0000 ADD, 0001 SUB, 0010 MUL, 0011 DIV,
//              0100 LOAD, 0101 NOP, 0110 AND, 0111 OR, 1000 XOR,
//              1001 NOT (bitwise NOT of a). Other codes behave as NOP.
// ======================================================================== //
module ula32s (
    input      signed [31:0] acc_out,
    input      signed [31:0] op_b,
    input             [ 3:0] opcode,
    output reg signed [31:0] r
);
    wire signed [31:0] a = acc_out;
    wire signed [31:0] b = op_b;

    always @(*) begin
        case (opcode)
            4'b0000:  r = a + b; // ADD
            4'b0001:  r = a - b; // SUB
            4'b0010:  r = a * b; // MUL
            4'b0011:  r = a / b; // DIV
            4'b0100:  r = b;     // LOAD
            4'b0101:  r = a;     // NOP
            4'b0110:  r = a & b; // AND   
            4'b0111:  r = a | b; // OR
            4'b1000:  r = a ^ b; // XOR 
            4'b1001:  r = ~a;    // NOT
            default:  r = a;
        endcase
    end

endmodule
