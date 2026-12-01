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
//              Instruction: 16 bits, opcode [15:8] | operand [7:0].
//              Data path: 32 bits. ALU operand B (op_b) is the RAM data,
//              or, when the decoder sets imm (LDI, ADI), the 8-bit
//              operand sign-extended to 32 bits.
// ======================================================================== //
module proc_core (
    input                     clk,
    input                     rst,
    output              [7:0] addr_rom,
    input              [15:0] data_rom,
    output              [7:0] addr_ram,
    output                    we_ram,
    input       signed [31:0] sram_out,
    output      signed [31:0] acc_out
);

//  Decoder Output
    wire  [7:0] opcode;
    wire        load_pc;
    wire  [3:0] opcode_alu;
    wire        imm;        
    wire  [7:0] operand;

    assign opcode   = data_rom [15:8];
    assign addr_ram = data_rom [7:0];
    assign operand  = addr_ram;

// Auxiliar Wires
    wire signed [31:0] rslt;
    wire signed [31:0] imm_ext;
    wire signed [31:0] op_b;

// ALU Operand B: RAM or sign-extended immediate

    assign imm_ext = {{24{operand[7]}}, operand};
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

    ula32s ula0 (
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
