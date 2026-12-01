// ======================================================================== //
// Module Name: display_acc32
// Author:      Arthur Araújo Martins
// Date:        2026-12-01
//
// Description: A 32-bit signed number in decimal on 6 seven-segment
//              displays (HEX5 = most significant digit). The magnitude is
//              split into 10 decimal digits by double dabble, as in
//              decimal16_dabble; only the 6 lowest are shown. neg = 1 for
//              a negative number; ovf = 1 when the magnitude needs more
//              than 6 digits (above 999999), and the displays then show
//              only its 6 lowest digits.
// ======================================================================== //
module display_acc32 (
    input  signed [31:0] n,
    output        [ 6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
    output               neg,
    output               ovf
);

    assign neg = n[31];
    wire [31:0] m = neg ? -n : n;          // o modulo: -2^31 vira 2^31

// double dabble: desloca um bit por vez e, antes, soma 3 em todo digito >= 5
    reg [39:0] bcd;
    integer i, d;
    always @(*) begin
        bcd = 40'd0;
        for (i = 31; i >= 0; i = i - 1) begin
            for (d = 0; d < 10; d = d + 1)
                if (bcd[4*d +: 4] >= 4'd5)
                    bcd[4*d +: 4] = bcd[4*d +: 4] + 4'd3;
            bcd = {bcd[38:0], m[i]};
        end
    end

    assign ovf = |bcd[39:24];

    dig7 u0 (.d(bcd[ 3: 0]), .seg(HEX0));
    dig7 u1 (.d(bcd[ 7: 4]), .seg(HEX1));
    dig7 u2 (.d(bcd[11: 8]), .seg(HEX2));
    dig7 u3 (.d(bcd[15:12]), .seg(HEX3));
    dig7 u4 (.d(bcd[19:16]), .seg(HEX4));
    dig7 u5 (.d(bcd[23:20]), .seg(HEX5));

endmodule
