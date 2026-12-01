module flags_acc (
    input signed [15:0] acc,
    input signed [15:0] sram_out,
    input        [ 2:0] op_ula,
    output              zero,
    output              neg,
    output              par,
    output              div0
);

    assign zero = (acc == 16'sd0);
    assign neg  = acc[15];
    assign par  = ~acc[0];
    assign div0 = (op_ula == 3'b011) && (sram_out == 16'sd0);

endmodule
