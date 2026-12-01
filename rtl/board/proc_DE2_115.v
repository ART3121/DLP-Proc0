// ======================================================================== //
// Module Name: proc_DE2_115
// Author:      Arthur Araújo Martins
// Date:        2026-11-11
//
// Description: DE2-115 board top level. KEY[0] is the clock (debounced)
//              and KEY[1] the reset. Shows the 32-bit acc in decimal on
//              HEX5..HEX0 (6 digits), its sign on LEDG[7] and on LEDG[6]
//              that it does not fit in 6 digits; the PC in hexadecimal
//              on HEX7/HEX6 (00 to FF) and the 16-bit instruction on
//              LEDR[15:0].
// ======================================================================== //
module proc_DE2_115 #(parameter N = 20) (
    input         CLOCK_50,
    input  [ 1:0] KEY,
    output [ 6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, HEX6, HEX7,
    output [17:0] LEDR,
    output [ 7:0] LEDG
);

// Wires
    wire [7:0] pc;
    wire stb_clk;
    wire signed [31:0] acc_out;
    wire neg, ovf;
    wire [15:0] instr;

// Assings
    assign LEDG = {neg, ovf, 5'b0, stb_clk};
    assign LEDR = {2'b0, instr};

// Instances
    debounce #(.N(N)) circ_db (
        .clk(CLOCK_50), 
        .key_n(KEY[0]), 
        .stb_clk(stb_clk));

    sys_prot sys (
        .clk(stb_clk), 
        .rst(~KEY[1]), 
        .acc_out(acc_out),
        .instr(instr) ,
        .addr_rom(pc)
    );

    display_acc32 u_display (
        .n(acc_out),
        .HEX0(HEX0),
        .HEX1(HEX1),
        .HEX2(HEX2),
        .HEX3(HEX3),
        .HEX4(HEX4),
        .HEX5(HEX5),
        .neg(neg),
        .ovf(ovf)
    );

// PC Display: 8 bits em hexadecimal, 00 a FF
    hex7 d7 (.d(pc[7:4]), .seg(HEX7));
    hex7 d6 (.d(pc[3:0]), .seg(HEX6));

endmodule
