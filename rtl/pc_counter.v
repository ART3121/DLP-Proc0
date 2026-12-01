// ======================================================================== //
// Module Name: pc_counter
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 4-bit program counter. Increments on every clock or loads
//              target when load = 1 (jump). Synchronous reset.
// ======================================================================== //
module pc_counter(
    input             clk, rst, load,
    input       [3:0] target,
    output  reg [3:0] addr
);

    always @(posedge clk) begin
        if (rst) addr <= 4'b0000;
        else if(load) addr <= target; // JUMP
        else          addr <= addr + 4'd0001; // Normal PC
    end
endmodule