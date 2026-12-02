// ======================================================================== //
// Module Name: reg_x
// Author:      Arthur Araújo Martins
// Date:        2026-12-02
//
// Description: Index register X (8 bits, the width of a RAM address) and
//              the RAM address generation. X loads x_in (acc[7:0]) when
//              wx = 1 (MVX). The RAM address is the instruction operand
//              (direct, ax = 0) or X + operand (indexed, ax = 1: LDR,
//              STR). The sum wraps around at 256, so an operand in two's
//              complement moves the address backwards (X + 255 = X - 1).
//              Synchronous reset.
// ======================================================================== //
module reg_X (
    input            clk,
    input            rst,
    input            wx,        // 1: X = x_in (MVX)
    input      [7:0] x_in,      // acc[7:0]
    output reg [7:0] x_out
);
    always @(posedge clk) begin
        if (rst)     x_out <= 8'd0;
        else if (wx) x_out <= x_in;
    end


endmodule
