// ======================================================================== //
// Module Name: op_b_sel
// Author:      Arthur Araújo Martins
// Date:        2026-12-02
//
// Description: ALU operand B selector. b_sel = 00: RAM data; 01: the
//              8-bit operand sign-extended to 32 bits (LDI, ADI); 10: the
//              X register zero-extended to 32 bits (TXA). 11 is not used
//              and also picks the RAM data. Combinational.
// ======================================================================== //
module op_b_sel(
    input       signed [31:0] ram,
    input              [ 7:0] operand,
    input              [ 7:0] X,
    input              [ 1:0] b_sel,
    output  reg signed [31:0] op_b
);

always@(*) begin
    case(b_sel)
        2'b00: op_b = ram;
        2'b01: op_b = {{24{operand[7]}},operand}; // Imm_extension
        2'b10: op_b = {24'b0,X};                // X unsigned
        default: op_b = ram;
    endcase
end
endmodule