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
    wire  [1:0] b_sel;        
    wire  [7:0] operand;
    wire        ax_agu;
    wire        wx_regX;
    assign opcode   = data_rom [15:8];
    assign operand = data_rom [7:0];
    

// Auxiliar Wires
    wire signed [31:0] rslt;
    wire signed [31:0] op_b;
    wire        [ 7:0] x_in;
    wire        [ 7:0] x_out;

    assign x_in = acc_out[7:0];
// Flags
    wire flag_zero, flag_neg, flag_par, flag_div0;

// Instances
    instr_dec u_dec(
        .opcode(opcode),
        .zero(flag_zero),
        .neg(flag_neg),
        .op_ula(opcode_alu),
        .ax(ax_agu),
        .wx(wx_regX),
        .we(we_ram),
        .ld(load_pc),
        .src_b(b_sel)
    );

    pc_counter PC (
        .clk(clk),
        .rst(rst),
        .addr(addr_rom),
        .target(operand),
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

    reg_X addr_reg(
        .clk(clk),
        .rst(rst),
        .wx(wx_regX),
        .x_in(x_in),
        .x_out(x_out)
    );

    agu u_agu0(
        .operand(operand),
        .x(x_out),
        .ax(ax_agu),
        .addr_ram(addr_ram)
    );

    op_b_sel mb_sel(
        .ram(sram_out),
        .operand(operand),
        .X(x_out),
        .b_sel(b_sel),
        .op_b(op_b)
    );

endmodule
