// ======================================================================== //
// Module Name: sys_prot                                                    
// Author:      Arthur Araújo Martins                                       
// Date:        2026-11-11
//  
// Description: System prototype: connects the processor (proc_core) to the
//              ROM and the RAM. Same ports as the former proc_prot.
// ======================================================================== //
module sys_prot (
    input                    clk,
    input                    rst,
    output     signed [31:0] acc_out,
    output             [15:0] instr,
    output             [7:0] addr_rom
 );

// Auxiliar Wires
    wire signed [31:0] sram_out;
    wire        [15:0] data_rom;
    wire         [7:0] addr_ram;
    wire               we_ram;

// Instances
    proc_core u_core (
        .clk(clk),
        .rst(rst),
        .addr_rom(addr_rom),
        .data_rom(data_rom),
        .addr_ram(addr_ram),
        .we_ram(we_ram),
        .sram_out(sram_out),
        .acc_out(acc_out)
    );

    rom u_rom (
        .addr(addr_rom),
        .data(data_rom)
    );

    ram u_ram(
        .clk(clk),
        .we(we_ram),
        .addr(addr_ram),
        .data_in(acc_out),
        .data_out(sram_out)
    );

// Assign
    assign instr = data_rom;

endmodule
