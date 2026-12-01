// ======================================================================== //
// Module Name: debounce
// Author:      Luciano Manhães de Andrade
// Date:        2026-11-09
//
// Description: Debouncer for a DE2-115 KEY button (pressed = 0).
//              Output 'stb_clk' is the clean button level: 1 while
//              pressed. Its rising edge happens ONCE per press, so it can
//              clock a circuit that advances one step per press.
//              Two stages, both on the board's 50 MHz clock:
//                1. synchronizer: two flip-flops, since the button can
//                   change at any time
//                2. filter: only accepts the new level if it stays stable
//                   for 2^N cycles
//              With N = 20: 2^20 / 50 MHz = 21 ms. Button bounce lasts a
//              few ms.
// ======================================================================== //
module debounce #(parameter N = 20) (
    input      clk,          // CLOCK_50
    input      key_n,        // KEY, ativo em 0
    output reg stb_clk       // o nivel limpo: 1 enquanto o botao esta apertado
);

    // 1. sincronizador
    reg s0, s1;
    always @(posedge clk) begin
        s0 <= ~key_n;            // inverte: apertado passa a ser 1
        s1 <= s0;
    end

    // 2. filtro: conta enquanto a entrada for diferente do nivel aceito
    reg [N-1:0] cont;
    initial begin
        stb_clk = 1'b0;
        cont    = 0;
    end
    always @(posedge clk) begin
        if (s1 == stb_clk)
            cont <= 0;                   // nada mudou, ou foi so uma trepidacao
        else begin
            cont <= cont + 1'b1;
            if (&cont)                   // 2^N ciclos seguidos no nivel novo
                stb_clk <= s1;
        end
    end

endmodule
