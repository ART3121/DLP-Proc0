// flags_acc -- tres sinalizadores sobre o acumulador e a proxima instrucao.
//
//   zero : o acc vale 0
//   par  : o acc e par (bit 0 igual a 0)
//   div0 : a PROXIMA instrucao (op, b, ainda nas chaves) divide por zero;
//          se o programa executasse esse aperto, o resultado nao teria sentido
//
// Tudo combinacional: so le o que o proc_placa ja tem, nao muda o caminho de dados.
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
