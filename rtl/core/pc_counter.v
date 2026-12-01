// ======================================================================== //
// Module Name: pc_counter
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 8-bit program counter. Increments on every clock or loads
//              target when load = 1 (jump). Synchronous reset.
// ======================================================================== //
module pc_counter(
    input             clk, rst, load,
    input       [7:0] target,
    output  reg [7:0] addr
);

    always @(posedge clk) begin
        if (rst) addr <= 8'd0;
        else if(load) addr <= target; // JUMP
        else          addr <= addr + 8'd1; // Normal PC
    end
endmodule