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
//              ALU operand B (op_b) is the RAM data, or, when the decoder
//              sets imm (LDI, ADI), the instruction's 4-bit field
//              sign-extended to 16 bits.
// ======================================================================== //
module proc_core (
    input                     clk,
    input                     rst,
    output              [3:0] addr_rom,
    input               [7:0] data_rom,
    output              [3:0] addr_ram,
    output                    we_ram,
    input       signed [15:0] sram_out,
    output      signed [15:0] acc_out
);

//  Decoder Output
    wire  [3:0] opcode;
    wire        load_pc;
    wire  [2:0] opcode_alu;
    wire        imm;        
    wire  [3:0] operand;

    assign opcode   = data_rom [7:4];
    assign addr_ram = data_rom [3:0];
    assign operand  = addr_ram;

// Auxiliar Wires
    wire signed [15:0] rslt;
    wire signed [15:0] imm_ext;
    wire signed [15:0] op_b;

// ALU Operand B: RAM or sign-extended immediate

    assign imm_ext = {{12{operand[3]}},operand};
    assign op_b    = imm ? imm_ext : sram_out;

// Flags
    wire flag_zero, flag_neg, flag_par, flag_div0;

// Instances
    instr_dec u_dec(
        .opcode(opcode),
        .zero(flag_zero),
        .op_ula(opcode_alu),
        .we(we_ram),
        .ld(load_pc),
        .imm(imm)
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
        .op_b(op_b),
        .opcode(opcode_alu),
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
        .op_b(op_b),
        .op_alu(opcode_alu),
        .zero(flag_zero),
        .neg(flag_neg),
        .par(flag_par),
        .div0(flag_div0)
    );

endmodule
