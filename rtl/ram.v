// ======================================================================== //
// Module Name: ram
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: Data memory, 16 words of 16 bits, initialized from
//              program/ram.txt. Asynchronous read, write on the rising
//              clock edge when we = 1.
// ======================================================================== //
module ram (
    input          clk,we,
    input    [3:0] addr,
    input   [15:0] data_in,
    output  [15:0] data_out
);
    reg [15:0] mem [0:15];

    initial $readmemb("program/ram.txt",mem);
    always@(posedge clk) begin
        if(we) mem[addr] <= data_in;
    end
    assign data_out = mem[addr];  
    
endmodule
