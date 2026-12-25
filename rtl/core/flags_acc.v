// ======================================================================== //
// Module Name: flags_acc
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: Combinational flags on the 32-bit accumulator: zero
//              (acc == 0), neg (acc < 0), par (acc is even) and div0
//              (the current instruction divides by zero). zero is used by
//              JIZ and JNZ, neg by JNG.
// ======================================================================== //
module flags_acc (
    input signed [31:0] acc,
    input signed [31:0] op_b,
    input        [ 3:0] op_alu,
    output              zero,
    output              neg,
    output              par,
    output              div0
);

    assign zero = (acc == 32'sd0);
    assign neg  = acc[31];
    assign par  = ~acc[0];
    assign div0 = (op_alu == 4'b0011) && (op_b == 32'sd0);

endmodule
