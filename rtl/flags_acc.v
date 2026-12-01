// ======================================================================== //
// Module Name: flags_acc
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: Combinational flags on the accumulator: zero (acc == 0),
//              neg (acc < 0), par (acc is even) and div0 (the current
//              instruction divides by zero). Only zero is used, by JIZ
//              and JNZ.
// ======================================================================== //
module flags_acc (
    input signed [15:0] acc,
    input signed [15:0] sram_out,
    input        [ 2:0] op_ula,
    output              zero,
    output              neg,
    output              par,
    output              div0
);

    assign zero = (acc == 16'sd0);
    assign neg  = acc[15];
    assign par  = ~acc[0];
    assign div0 = (op_ula == 3'b011) && (sram_out == 16'sd0);

endmodule
