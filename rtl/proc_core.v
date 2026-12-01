// ======================================================================== //
// Module Name: proc_core
// Author:      Arthur Araújo Martins
// Date:        2026-12-01
//
// Description: The processor (CPU): PC, decoder, flags, ALU and
//              accumulator. No memory inside: it talks to the ROM through
//              the *_rom ports and to the RAM through the *_ram ports; the
//              data written to the RAM is acc_out itself. Harvard
//              architecture: instruction and data in the same cycle, so
//              both memories need asynchronous read (single cycle).
// ======================================================================== //
module proc_core (
    input                     clk,
    input                     rst,
// ROM
    output              [3:0] addr_rom,
    input               [7:0] data_rom,
// RAM
    output              [3:0] addr_ram,
    output                    we_ram,
    input       signed [15:0] sram_out,
// Acumulador (tambem e o dado escrito na RAM)
    output      signed [15:0] acc_out
);

// Auxiliar Wires
    wire signed [15:0] rslt;

//  Instruction Splitter
    wire  [3:0] opcode      = data_rom [7:4];
    wire        load_pc;
    wire  [2:0] opcode_alu;

    assign addr_ram = data_rom [3:0];

// Flags
    wire flag_zero, flag_neg, flag_par, flag_div0;

// Instances
    instr_dec u_dec(
        .opcode(opcode),
        .zero(flag_zero),
        .op_ula(opcode_alu),
        .we(we_ram),
        .ld(load_pc)
    );

    pc_counter PC (
        .clk(clk),
        .rst(rst),
        .addr(addr_rom),
        .target(addr_ram),
        .load(load_pc)
    );

    ula16s ula0 (
        .acc_out(acc_out),
        .sram_out(sram_out),
        .op(opcode_alu),
        .r(rslt)
    );

    acumulador acc_reg (
        .clk(clk),
        .rst(rst),
        .acc_in(rslt),
        .acc_out(acc_out)
    );

    flags_acc u_flags(
        .acc(acc_out),
        .sram_out(sram_out),
        .op_ula(opcode_alu),
        .zero(flag_zero),
        .neg(flag_neg),
        .par(flag_par),
        .div0(flag_div0)
    );

endmodule
