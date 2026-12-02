// ======================================================================== //
// Module Name: agu
// Author:      Arthur Araújo Martins
// Date:        2026-12-02
//
// Description: Address generation unit. The RAM address is the instruction
//              operand (direct, ax = 0) or x + operand (indexed, ax = 1:
//              LDR, STR). The 8-bit sum wraps around at 256, so an operand
//              in two's complement moves the address backwards
//              (x + 255 = x - 1). Combinational.
// ======================================================================== //
module agu(
    input  [7:0] operand,
    input  [7:0] x,
    input        ax,
    output [7:0] addr_ram
);

assign addr_ram = ax? x+operand: operand;

endmodule