// ======================================================================== //
// Module Name: acumulador
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 32-bit signed register that holds the accumulator (acc).
//              Synchronous reset.
// ======================================================================== //
module acumulador (
    input                    clk,
    input                    rst,
    input      signed [31:0] acc_in,
    output reg signed [31:0] acc_out
);

    always @(posedge clk) begin
        if (rst) acc_out <= 32'sd0;
        else     acc_out <= acc_in;
    end

endmodule
