// ======================================================================== //
// Module Name: display5
// Author:      Luciano Manhães de Andrade Filho
// Date:        2026-11-09
//
// Description: A 16-bit signed number on 5 seven-segment displays: the
//              mostra16 from lesson 8 turned into a reusable block. The
//              input is any bus (n) instead of the switches; the sign goes
//              out on 'neg', to be wired wherever needed.
// ======================================================================== //
module display5 (
    input  signed [15:0] n,
    output        [ 6:0] HEX0, HEX1, HEX2, HEX3, HEX4,
    output               neg
);
    assign neg = n[15];
    wire [15:0] m = neg ? -n : n;        // o modulo: -32768 vira 32768
    wire [3:0]  d0, d1, d2, d3, d4;

    decimal16_dabble u_dabble (.m(m), .d0(d0), .d1(d1), .d2(d2), .d3(d3), .d4(d4));

    dig7 u0 (.d(d0), .seg(HEX0));
    dig7 u1 (.d(d1), .seg(HEX1));
    dig7 u2 (.d(d2), .seg(HEX2));
    dig7 u3 (.d(d3), .seg(HEX3));
    dig7 u4 (.d(d4), .seg(HEX4));
endmodule
