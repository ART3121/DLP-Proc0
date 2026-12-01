// ======================================================================== //
// Module Name: decimal16_dabble
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: Splits a number from 0 to 65535 into 5 decimal digits using
//              "double dabble": shifts one bit at a time to the left and,
//              before each shift, adds 3 to every digit that is 5 or more.
//              Uses only comparison and addition: 201 logic elements for
//              the whole circuit, versus 1135 with / and %.
//              The "for" is not a loop that runs over time: the
//              synthesizer unrolls it into 16 copies of the same piece of
//              circuit, one per bit.
// ======================================================================== //
module decimal16_dabble (
    input [15:0] m,
    output [3:0] d0, d1, d2, d3, d4
);

    reg [19:0] bcd;
    integer i;
    always @(*) begin
        bcd = 20'd0;
        for (i = 15; i >= 0; i = i - 1) begin
            if (bcd[3:0]   >= 5) bcd[3:0]   = bcd[3:0]   + 3;
            if (bcd[7:4]   >= 5) bcd[7:4]   = bcd[7:4]   + 3;
            if (bcd[11:8]  >= 5) bcd[11:8]  = bcd[11:8]  + 3;
            if (bcd[15:12] >= 5) bcd[15:12] = bcd[15:12] + 3;
            if (bcd[19:16] >= 5) bcd[19:16] = bcd[19:16] + 3;
            bcd = {bcd[18:0], m[i]};
        end
    end
    assign {d4, d3, d2, d1, d0} = bcd;
endmodule
