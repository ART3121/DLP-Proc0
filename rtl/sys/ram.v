// ======================================================================== //
// Module Name: ram
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: Data memory, 256 words of 32 bits, initialized from
//              program/ram.txt. Asynchronous read, write on the rising
//              clock edge when we = 1.
// ======================================================================== //
module ram (
    input          clk,we,
    input    [7:0] addr,
    input   [31:0] data_in,
    output  [31:0] data_out
);
    reg [31:0] mem [0:255];

    initial $readmemb("program/ram.txt",mem);
    always@(posedge clk) begin
        if(we) mem[addr] <= data_in;
    end
    assign data_out = mem[addr];  
    
endmodule
