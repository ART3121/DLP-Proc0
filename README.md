# DLP-Proc0

Sistema com um processador de acumulador de 32 bits e um registrador de índice de 8 bits para ponteiros, escrito do zero em Verilog na disciplina de Dispositivos Lógicos Programáveis (DLP). As instruções têm 16 bits, com opcode e operand de 8 bits cada. O projeto é feito na AURORA e roda na placa **DE2-115**. O programa avança uma instrução a cada aperto de botão, e o valor do acumulador aparece em decimal nos displays de 7 segmentos.

As figuras deste README são SVGs exportados do RTL viewer da AURORA (`aurora synth --open`), no tema escuro. Ver [Esquemáticos](#esquemáticos) para gerar de novo depois de mudar o RTL.

## Hierarquia

O projeto separa o processador das memórias e da placa, em três níveis. Cada nível tem sua pasta em `rtl/`: `board/` para a placa, `sys/` para o sistema e `core/` para o processador.

```
proc_DE2_115            topo da placa: botões, displays e LEDs
 ├── debounce           filtro do botão que serve de clock
 ├── display_acc32      acc em decimal nos displays
 │    └── dig7 (x6)
 ├── hex7 (x2)          PC em hexadecimal
 └── sys_prot  (sys)    protótipo do sistema: processador + memórias
      ├── proc_core (u_core)   o processador (CPU)
      │    ├── pc_counter  (PC)
      │    ├── instr_dec   (u_dec)
      │    ├── flags_acc   (u_flags)
      │    ├── ula32s      (ula0)
      │    ├── acumulador  (acc_reg)
      │    ├── reg_X       (addr_reg)
      │    ├── agu         (u_agu0)
      │    └── op_b_sel    (mb_sel)
      ├── rom       (u_rom)    memória de programa
      └── ram       (u_ram)    memória de dados
```

- **`proc_core`** é o processador: busca, decodifica e executa. Não tem memória dentro.
- **`sys_prot`** é o sistema: liga o processador à ROM e à RAM. Ainda não é um microcontrolador, porque o programa não tem acesso a entrada e saída (ver [Estado atual](#estado-atual)).
- **`proc_DE2_115`** liga o sistema à placa. Os displays e os LEDs leem o `acc`, o PC e a instrução direto do hardware, como uma janela de depuração. O programa não controla o que aparece ali.

### Como ler os esquemáticos

| Elemento | Significado |
|---|---|
| Etiqueta cinza com ponta | Porta do módulo: entradas à esquerda, saídas à direita |
| Caixa azul-escura com borda azul | Instância de submódulo: nome da instância em branco, módulo em azul, pinos listados. A seta no canto é o atalho do viewer para entrar no módulo |
| Triângulo azul com bolinha | Inversor (NOT) |
| Etiqueta bege | Constante (`2'b00` são 2 bits em 0; `5'h0` são 5 bits em 0) |
| Barra vertical grossa | Junção ou separação de barramento, com os bits de cada fio (`15:8`, `7:0`) |
| Fio grosso | Barramento de mais de um bit; o fio fino tem 1 bit |
| Número sobre um traço no fio | Largura do barramento |
| Ponto no fio | Derivação: a rede segue para mais de um lugar |
| Texto cinza junto ao fio | Nome da rede |

## Placa: `proc_DE2_115`

![Esquemático RTL de proc_DE2_115](docs/rtl/proc_DE2_115.svg)

Embaixo, à esquerda, o `KEY` é separado em dois bits. O `KEY[0]` entra no `debounce` (`circ_db`), cuja saída `stb_clk` é o clock do `sys` e também vai para `LEDG[0]`. O `KEY[1]` passa pelo inversor e vira o `rst`. O `acc_out` (32 bits) sobe para o `display_acc32` (`u_display`), que acende `HEX0` a `HEX5`. O `neg` dele vai para `LEDG[7]` e o `ovf` para `LEDG[6]`; os bits 5:1 do `LEDG` recebem a constante `5'h0`. A instrução (`instr`, 16 bits) ocupa `LEDR[15:0]`, e `LEDR[17:16]` recebe `2'b00`. Embaixo, à direita, o PC (8 bits) é separado em dois dígitos hexadecimais: os bits 7:4 vão para o `hex7` do `HEX7` e os bits 3:0 para o do `HEX6`.

| Elemento | Uso |
|---|---|
| `KEY[0]` | Clock: cada aperto executa uma instrução |
| `KEY[1]` + `KEY[0]` | Reset: segure `KEY[1]` e aperte `KEY[0]`. Zera o `acc` e o `X` e volta o PC para 0 |
| `HEX5` a `HEX0` | Valor do `acc` em decimal (módulo), 6 dígitos |
| `LEDG[7]` | Sinal do `acc` (aceso = negativo) |
| `LEDG[6]` | O `acc` não cabe em 6 dígitos (módulo acima de 999999): os displays mostram só os 6 dígitos de baixo |
| `LEDG[0]` | Nível do botão `KEY[0]` já filtrado |
| `HEX7`, `HEX6` | PC em hexadecimal (`00` a `FF`) |
| `LEDR[15:0]` | Palavra da instrução atual (`LEDR[15:8]` é o opcode) |

O botão é o clock do processador. O `debounce` sincroniza o botão com os 50 MHz da placa e só aceita um nível novo depois de 2^20 ciclos parados (cerca de 21 ms), o que garante uma única borda de subida por aperto, mesmo com a trepidação do contato.

| Módulo | Arquivo | Função |
|---|---|---|
| `proc_DE2_115` | `rtl/board/proc_DE2_115.v` | Topo da placa: liga o `sys_prot` aos botões, displays e LEDs |
| `debounce` | `rtl/board/debounce.v` | Sincronizador e filtro do botão `KEY[0]` |
| `display_acc32` | `rtl/board/display_acc32.v` | Número de 32 bits com sinal em 6 displays, pelo algoritmo double dabble |
| `hex7` | `rtl/board/hex7.v` | Dígito hexadecimal (0 a F) para 7 segmentos |
| `dig7` | `rtl/board/dig7.v` | Dígito BCD (0 a 9) para 7 segmentos |

## Sistema: `sys_prot`

![Esquemático RTL de sys_prot](docs/rtl/sys_prot.svg)

O processador (`u_core`) fica à esquerda, a ROM (`u_rom`) em cima e a RAM (`u_ram`) embaixo. O `addr_rom` sai do processador, entra na ROM e também sai do sistema; a instrução volta pelo `data_rom` e sai em `instr`. O `addr_ram` e o `we_ram` vão para a RAM, e o `data_out` dela volta como `sram_out`. O `acc_out` é ao mesmo tempo a saída do sistema e o `data_in` da RAM: o único dado que o processador escreve na memória é o acumulador.

A arquitetura é Harvard: a memória de programa e a de dados são separadas, cada uma com seu barramento. Por isso o `proc_core` tem duas portas de memória, e busca a instrução e lê o operando no mesmo ciclo.

| Porta do `proc_core` | Direção | Largura | Função |
|---|---|---|---|
| `clk`, `rst` | entrada | 1 | Clock e reset síncrono |
| `addr_rom` | saída | 8 | Endereço da instrução (o PC) |
| `data_rom` | entrada | 16 | Instrução lida da ROM |
| `addr_ram` | saída | 8 | Endereço do operando: o `operand` da instrução, ou `X + operand` no `LDR` e no `STR` |
| `we_ram` | saída | 1 | Escreve o `acc` em `RAM[addr_ram]` |
| `sram_out` | entrada | 32 | Operando lido da RAM |
| `acc_out` | saída | 32 | O acumulador, também o dado escrito na RAM |

As duas memórias têm leitura assíncrona: a instrução e o operando chegam no mesmo ciclo em que o endereço muda. Por isso o sintetizador as monta com flip-flops, e não com os blocos de memória da FPGA (M9K), que só leem de forma síncrona. Passar para M9K economizaria flip-flops, mas o processador precisaria de mais de um ciclo por instrução.

O `sys_prot` está em `rtl/sys/sys_prot.v`, junto com as duas memórias:

| Memória | Arquivo | Tamanho | Conteúdo inicial |
|---|---|---|---|
| `rom` | `rtl/sys/rom.v` | 256 palavras de 16 bits | `program/programa.txt`, gerado pelo montador |
| `ram` | `rtl/sys/ram.v` | 256 palavras de 32 bits | `program/ram.txt`. Escrita na borda de subida do clock quando `we = 1` |

## Processador: `proc_core`

![Esquemático RTL de proc_core](docs/rtl/proc_core.svg)

Tem dois registradores visíveis: o acumulador (`acc`), de 32 bits, e o `X`, de 8 bits, que guarda um endereço da RAM (ver [Ponteiros](#ponteiros-o-registrador-x)). Toda operação da ULA usa o `acc` como primeiro operando e o `op_b` como segundo, e o resultado volta para o `acc`. O `op_b` é uma posição da RAM, o valor escrito na própria instrução (imediato) ou o `X`. Cada instrução executa em um ciclo de clock.

O `data_rom` é separado em dois campos. Os bits 15:8 são o opcode e vão para o decodificador `u_dec`. Os bits 7:0 são o `operand` da instrução, que vai para três lugares: o `target` do `PC` (destino dos saltos), o `u_agu0` (endereço da RAM) e o `mb_sel` (imediato).

O `u_dec` gera a [palavra de controle](#palavra-de-controle): `ld` (`load_pc`) para o `PC`, `we` para a saída `we_ram`, `wx` para o `addr_reg`, `ax` para o `u_agu0`, `src_b` (`b_sel`) para o `mb_sel` e `op_ula` (`opcode_alu`, 4 bits) para a ULA e para o `u_flags`.

O `addr_reg` é o registrador X. A entrada `x_in` é o `acc_out[7:0]`, gravado na borda do clock só quando `wx = 1`, e a saída `x_out` vai para o `u_agu0` e para o `mb_sel`. O `u_agu0` gera o `addr_ram`: o `operand` cru quando `ax = 0`, ou `x_out + operand` quando `ax = 1`. O `mb_sel` gera o `op_b`: o `sram_out` (`b_sel = 00`), o `operand` estendido com sinal para 32 bits (`01`) ou o `x_out` completado com zeros (`10`).

A ULA (`ula0`) recebe `acc_out` e `op_b`, e o resultado (`rslt`) entra no `acc_reg`, cuja saída volta para a ULA, para o `u_flags`, para o `addr_reg` e para a porta `acc_out`. O `u_flags` também recebe o `op_b`, para o `div0` olhar o operando que a ULA realmente usa. Do `u_flags`, o `zero` e o `neg` voltam para o `u_dec` (`flag_zero` e `flag_neg`); as saídas `par` e `div0` ficam soltas.

| Módulo | Arquivo | Função |
|---|---|---|
| `proc_core` | `rtl/core/proc_core.v` | O processador: liga os módulos abaixo |
| `pc_counter` | `rtl/core/pc_counter.v` | Contador de programa de 8 bits, com carga para salto |
| `instr_dec` | `rtl/core/instr_dec.v` | Decodificador: transforma o opcode de 8 bits na palavra de controle `src_b`, `ld`, `we`, `wx`, `ax` e `op_ula` |
| `flags_acc` | `rtl/core/flags_acc.v` | Flags sobre o `acc`: `zero`, `neg`, `par` e `div0`. O `zero` e o `neg` são usados pelos saltos condicionais |
| `ula32s` | `rtl/core/ula32s.v` | ULA de 32 bits com sinal |
| `acumulador` | `rtl/core/acumulador.v` | Registrador de 32 bits com sinal e reset síncrono |
| `reg_X` | `rtl/core/reg_X.v` | Registrador X de 8 bits: grava o `x_in` quando `wx = 1`, com reset síncrono |
| `agu` | `rtl/core/agu.v` | Gera o endereço da RAM: o `operand` ou `X + operand`, conforme o `ax` |
| `op_b_sel` | `rtl/core/op_b_sel.v` | Escolhe o operando B da ULA: RAM, imediato ou X, conforme o `src_b` |

Todos os sinais do caminho de dados são declarados `signed`. Basta um barramento sem sinal numa expressão para a conta inteira virar sem sinal, por isso a regra é manter tudo com sinal. A exceção são os endereços (`operand` quando é endereço, `x_out`, `addr_ram`), que são sem sinal. O `X` entra no `op_b` já completado com zeros até 32 bits, então chega à ULA como um valor de 0 a 255.

### Operações da ULA

A ULA calcula todas as operações ao mesmo tempo, e um multiplexador escolhe um dos resultados conforme o `op_ula`. Ela não sabe de onde vem o `b`: quem escolhe entre RAM, imediato e `X` é o `op_b_sel`.

| `op_ula` | Nome | Resultado |
|---|---|---|
| `0000` | ADD | `acc + b` |
| `0001` | SUB | `acc - b` |
| `0010` | MUL | `acc * b` (32 bits menos significativos) |
| `0011` | DIV | `acc / b` |
| `0100` | LOAD | `b` |
| `0101` | NOP | `acc` (não muda) |
| `0110` | AND | `acc & b` |
| `0111` | OR | `acc \| b` |
| `1000` | XOR | `acc ^ b` |
| `1001` | NOT | `~acc` (inverte os bits do acumulador; não usa o `b`) |

Os códigos `1010` a `1111` estão livres e a ULA os trata como NOP.

## Formato da instrução

Cada instrução tem 16 bits: um `opcode` de 8 bits e um `operand` de 8 bits.

```
 15                 8   7                  0
+--------------------+--------------------+
|       opcode       |      operand       |
+--------------------+--------------------+
```

| Campo | Bits | Significado |
|---|---|---|
| `opcode` | 15:8 | Qual instrução executar, decodificado pelo `instr_dec` |
| `operand` | 7:0 | Endereço da RAM (0 a 255), deslocamento somado ao `X` (`LDR`, `STR`), destino do salto (0 a 255) ou imediato (-128 a 127), conforme a instrução |

O `operand` sai sempre para o PC, para o `agu` e para o `op_b_sel`. Quem decide qual desses usos vale é o decodificador.

### Palavra de controle

O `instr_dec` transforma o opcode em uma palavra de controle de 10 bits, `{src_b, ld, we, wx, ax, op_ula}`. Essa palavra é interna: a instrução continua com 16 bits.

| Sinal | Bits | Significado |
|---|---|---|
| `src_b` | 9:8 | Operando B da ULA: `00` RAM, `01` `operand` estendido para 32 bits (imediato), `10` `X`. O `11` não é usado e também escolhe a RAM |
| `ld` | 7 | 1 carrega o `operand` no PC (salto) |
| `we` | 6 | 1 escreve o `acc` em `RAM[addr_ram]` |
| `wx` | 5 | 1 grava `acc[7:0]` no `X` |
| `ax` | 4 | Endereço da RAM: 0 usa o `operand` cru, 1 usa `X + operand` |
| `op_ula` | 3:0 | Operação da ULA |

`ld`, `we` e `wx` autorizam uma gravação (no PC, na RAM ou no `X`), então só têm efeito na borda de subida do clock. `src_b` e `ax` são seletores de multiplexador e valem durante o ciclo inteiro.

## Conjunto de instruções

Os opcodes são organizados em grupos pelo dígito hexadecimal de cima. Nos grupos da ULA (0, 1, 4 e 5), o dígito de baixo é o próprio código da operação (`op_ula`) e o grupo diz de onde vem o operando B. Por isso `LOD` (`0x04`), `LDI` (`0x14`), `LDR` (`0x44`) e `TXA` (`0x54`) só diferem no grupo, e `ADI` (`0x10`) e `ADD` (`0x00`) também.

| Grupo | Faixa | Tipo |
|---|---|---|
| 0 | `0x00` a `0x0F` | ULA com o operando B lido da memória, em `mem[operand]` |
| 1 | `0x10` a `0x1F` | ULA com o operando B imediato |
| 2 | `0x20` a `0x2F` | Saltos |
| 3 | `0x30` a `0x3F` | Cópia do `acc` para a memória ou para o `X` |
| 4 | `0x40` a `0x4F` | ULA com o operando B lido da memória, em `mem[X + operand]` |
| 5 | `0x50` a `0x5F` | ULA com o operando B igual ao `X` |

O montador (`program/montador.py`) reconhece todos estes mnemônicos. Os opcodes têm que bater com os `define` de `rtl/core/instr_dec.v`.

| Instrução | Opcode | `{src_b, ld, we, wx, ax, op_ula}` | Efeito |
|---|---|---|---|
| `ADD a` | `0x00` | `00 0 0 0 0 0000` | `acc = acc + mem[a]` |
| `SUB a` | `0x01` | `00 0 0 0 0 0001` | `acc = acc - mem[a]` |
| `MLT a` | `0x02` | `00 0 0 0 0 0010` | `acc = acc * mem[a]` |
| `DIV a` | `0x03` | `00 0 0 0 0 0011` | `acc = acc / mem[a]` |
| `LOD a` | `0x04` | `00 0 0 0 0 0100` | `acc = mem[a]` |
| `NOP` | `0x05` | `00 0 0 0 0 0101` | não faz nada |
| `AND a` | `0x06` | `00 0 0 0 0 0110` | `acc = acc & mem[a]` |
| `OR a` | `0x07` | `00 0 0 0 0 0111` | `acc = acc \| mem[a]` |
| `XOR a` | `0x08` | `00 0 0 0 0 1000` | `acc = acc ^ mem[a]` |
| `NOT` | `0x09` | `00 0 0 0 0 1001` | `acc = ~acc` |
| `ADI k` | `0x10` | `01 0 0 0 0 0000` | `acc = acc + k` |
| `LDI k` | `0x14` | `01 0 0 0 0 0100` | `acc = k` |
| `JMP a` | `0x20` | `00 1 0 0 0 0101` | `pc = a` |
| `JIZ a` | `0x21` | `00 zero 0 0 0 0101` | `pc = a` se `acc == 0` |
| `JNZ a` | `0x22` | `00 ~zero 0 0 0 0101` | `pc = a` se `acc != 0` |
| `JNG a` | `0x23` | `00 neg 0 0 0 0101` | `pc = a` se `acc < 0` |
| `HLT` | `0x2F` | `00 1 0 0 0 0101` | salta para a própria linha e fica parado |
| `SET a` | `0x30` | `00 0 1 0 0 0101` | `mem[a] = acc` |
| `STR k` | `0x31` | `00 0 1 0 1 0101` | `mem[X + k] = acc` |
| `MVX` | `0x32` | `00 0 0 1 0 0101` | `X = acc[7:0]` |
| `LDR k` | `0x44` | `00 0 0 0 1 0100` | `acc = mem[X + k]` |
| `TXA` | `0x54` | `10 0 0 0 0 0100` | `acc = X` |

Os opcodes não listados não são usados, e o decodificador os trata como NOP. Os saltos, `HLT`, `SET`, `STR` e `MVX` usam a operação NOP da ULA para o acumulador não mudar; nelas o operando B não é usado, e o `src_b` fica em `00`.

## Imediatos

`LDI` e `ADI` usam o `operand` da instrução como o próprio valor, e não como endereço. A operação da ULA é a mesma da versão com memória; muda só a origem do operando B.

| Instrução | Efeito | O `operand` é |
|---|---|---|
| `LOD 5` | `acc = mem[5]` | um endereço |
| `LDI 5` | `acc = 5` | o valor |

O imediato tem sinal, de -128 a 127, em complemento de dois. O `op_b_sel` o estende para 32 bits repetindo o bit 7 (`{{24{k[7]}}, k}`), então `ADI -1` decrementa o `acc`, e não existe instrução de subtração com imediato. O montador recusa valores fora desse intervalo e codifica os negativos em 8 bits (`-1` sai `11111111`).

Com os imediatos, o programa cria as próprias constantes e inicializa as próprias variáveis, e o `ram.txt` fica só com as entradas. Esta soma `n + (n-1) + ... + 1` precisa só de `mem[0] = n`:

```asm
LDI 0      ; 0: acc = 0
SET 2      ; 1: soma = 0
LOD 2      ; 2: laço: acc = soma
ADD 0      ; 3: acc = soma + n
SET 2      ; 4: soma = acc
LOD 0      ; 5: acc = n
ADI -1     ; 6: acc = n - 1
SET 0      ; 7: n = acc
JNZ 2      ; 8: n != 0? volta para o laço
LOD 2      ; 9: acc = soma
HLT        ; 10
```

Com `mem[0] = 5`, ele para no `HLT` da linha 10 com `acc = 15`, qualquer que seja o valor inicial de `mem[2]`.

Para constantes fora de -128 a 127, guarde o valor na RAM pelo `ram.txt` e use as instruções com endereço, ou monte o valor com várias instruções (por exemplo, `LDI 100`, `SET 1`, `MLT 1` dá 10000).

## Saltos condicionais

`JIZ`, `JNZ` e `JNG` não fazem conta nem mexem no `acc`: só escolhem a próxima linha. O PC tem duas opções, `pc + 1` ou o `operand`, e o sinal `ld` escolhe entre elas. Nas instruções comuns o `ld` é fixo em 0, no `JMP` e no `HLT` é fixo em 1, e nos saltos condicionais ele é um flag do `flags_acc`, que muda conforme o valor do `acc` naquele ciclo: o `zero` no `JIZ`, o inverso dele no `JNZ` e o `neg` (bit 31 do `acc`) no `JNG`.

O teste olha o `acc` deixado pela instrução anterior. Para comparar dois valores, subtraia um do outro antes do salto: `x - y` dá zero exatamente quando `x == y` (`JIZ`, `JNZ`) e é negativo exatamente quando `x < y` (`JNG`). Trocando a ordem da subtração, o `JNG` cobre as quatro comparações de ordem:

| Pergunta | Conta antes do salto | Desvia quando |
|---|---|---|
| `x < y` | `LOD x`, `SUB y` | o `JNG` salta |
| `x >= y` | `LOD x`, `SUB y` | o `JNG` não salta |
| `x > y` | `LOD y`, `SUB x` | o `JNG` salta |
| `x <= y` | `LOD y`, `SUB x` | o `JNG` não salta |

A subtração pode dar a volta em 32 bits quando `x` e `y` são grandes e de sinais opostos (por exemplo, `2000000000 - (-2000000000)`), e aí o sinal sai errado. Não há flag de overflow para corrigir isso; com valores menores que 2³⁰ em módulo, a comparação é sempre correta.

Entre `JIZ` e `JNZ`, qualquer programa pode ser escrito com um só dos dois, mais `JMP`. Ter os dois economiza esse `JMP`. Escolha pela situação em que o programa deve desviar:

- `JNZ`: repetir enquanto o `acc` não zerou. Fica no fim do laço e aponta para trás, como um `do while`.
- `JIZ`: desviar quando o `acc` zerou. Fica no começo do laço ou num `if`, e aponta para frente.

```asm
; do { acc--; } while (acc != 0);
LOD 0      ; 0: acc = mem[0]
ADI -1     ; 1: acc = acc - 1
JNZ 1      ; 2: ainda não zerou? volta
HLT        ; 3

; while (acc != 0) { acc--; }
LOD 0      ; 0: acc = mem[0]
JIZ 4      ; 1: já começa em zero? pula o laço
ADI -1     ; 2: acc = acc - 1
JNZ 2      ; 3: ainda não zerou? volta
HLT        ; 4
```

O `JNG` responde perguntas de ordem. Este programa deixa no `acc` o maior entre `mem[0]` e `mem[1]`:

```asm
LOD 0      ; 0: acc = a
SUB 1      ; 1: acc = a - b
JNG 5      ; 2: a < b? então b é o maior
LOD 0      ; 3: acc = a
JMP 6      ; 4
LOD 1      ; 5: acc = b
HLT        ; 6: acc = o maior
```

Num laço, o `JNG` também serve para testar um limite que o contador pode pular: em vez de "chegou em 15?" (`ADI -15`, `JNZ`), a pergunta vira "ainda é menor que 15?" (`ADI -15`, `JNG`), que termina mesmo quando o contador anda de 2 em 2.

## Ponteiros: o registrador X

Nas instruções do grupo 0 e no `SET`, o endereço da RAM é fixo no `operand`, então um laço acessa sempre a mesma posição. O `X` é um registrador de 8 bits, do tamanho de um endereço, que guarda um endereço calculado durante a execução. O `LDR` e o `STR` acessam a RAM em `X + k`, e assim a mesma instrução lê ou escreve uma posição diferente a cada volta de um laço. É o que permite percorrer vetores e tabelas.

| Instrução | Efeito | No hardware |
|---|---|---|
| `MVX` | `X = acc[7:0]` | `wx = 1`: o `X` grava o `x_in` na borda do clock. A ULA fica em NOP |
| `TXA` | `acc = X` | `src_b = 10`: o `X` entra no `op_b`, e a ULA faz LOAD |
| `LDR k` | `acc = mem[X + k]` | `ax = 1`: o `agu` manda `X + k` para a RAM, e a ULA faz LOAD |
| `STR k` | `mem[X + k] = acc` | `ax = 1` e `we = 1`: a RAM grava o `acc` em `X + k` na borda do clock |

O `LDR` tem a mesma palavra de controle do `LOD`, e o `STR` a mesma do `SET`; só o `ax` muda. O `agu` calcula `X + operand` em todo ciclo, e o `ax` só escolhe se a soma ou o `operand` cru vira o endereço.

O `X` guarda valores de 0 a 255, e isso tem consequências na hora de programar:

- O `MVX` fica só com os 8 bits de baixo do `acc`. Valores fora de 0 a 255 dão a volta sem aviso: 256 vira 0, 300 vira 44 e -1 vira 255.
- O `TXA` completa o `X` com zeros, então devolve sempre um valor de 0 a 255. Um `MVX` seguido de `TXA` só devolve o mesmo número se ele estiver entre 0 e 255.
- A soma `X + k` também dá a volta em 256, e por isso o `k` pode ser negativo: `LDR -1` lê `mem[X - 1]`. Em 8 bits, `k = -1` e `k = 255` são o mesmo deslocamento.
- Num laço que decrementa o `X`, depois do 0 vem o 255. Teste o fim do laço por igualdade (`JIZ`/`JNZ` sobre uma diferença), não por sinal.

Esta soma percorre `mem[10]` a `mem[14]` com o `X`:

```asm
LDI 10     ; 0: acc = 10
MVX        ; 1: X = 10, aponta para o primeiro elemento
LDI 0      ; 2
SET 1      ; 3: soma = 0
LDR 0      ; 4: laço: acc = mem[X]
ADD 1      ; 5: acc = mem[X] + soma
SET 1      ; 6: soma = acc
TXA        ; 7: acc = X
ADI 1      ; 8: acc = X + 1
MVX        ; 9: X = X + 1 (o acc continua X + 1)
ADI -15    ; 10: acc = X - 15, zera quando X chega a 15
JNZ 4      ; 11: ainda não? volta
LOD 1      ; 12: acc = soma
HLT        ; 13
```

Com `mem[10]` a `mem[14]` valendo 1, 2, 3, 4 e 5, ele para no `HLT` da linha 13 com `acc = 15` e `X = 15`.

## Escrevendo um programa

1. Escreva o programa em assembly, um comando por linha, com endereços em decimal de 0 a 255, imediatos (`LDI`, `ADI`) de -128 a 127 e deslocamentos do `LDR` e do `STR` de -128 a 255. Comentários começam com `;`, `#` ou `//`.

   ```asm
   LOD 0      ; acc = mem[0]
   ADD 0      ; acc = acc + mem[0]
   JMP 1      ; volta para a linha 1
   ```

2. Monte:

   ```sh
   python3 program/montador.py program/soma.asm -o program/programa.txt
   ```

   O montador gera os 16 bits de cada instrução, comenta cada linha com o que ela faz e completa a ROM com NOP até 256 linhas. Não edite `programa.txt` à mão: edite o `.asm` e monte de novo. Se mudar um opcode no `rtl/core/instr_dec.v`, mude no montador e remonte o programa.

3. Coloque os dados iniciais em `program/ram.txt`, 256 linhas com uma palavra de 32 bits em binário cada. Constantes de -128 a 127 e valores iniciais de variáveis não precisam ir para lá: o programa cria esses valores com `LDI` e `SET` (ver [Imediatos](#imediatos)).

Com `mem[0] = 3`, o exemplo acima carrega 3 e soma 3 a cada volta do laço: o `acc` passa por 3, 6, 9, 12 e assim por diante. O aperto em que executa o `JMP` não muda o `acc`.

O `program/t8_teste_JZN.asm` não depende da RAM: ele cria `a = 5` e `b = 4` com `LDI` e `SET`, soma `b` em `a` enquanto decrementa `b` até zero, e para no `HLT` da linha 14 com `acc = 15`.

## Projeto na AURORA

O arquivo de projeto é `DLP-Proc0.spf`, com topo em `rtl/board/proc_DE2_115.v`. O `fpga.json` liga as portas do topo aos pinos da DE2-115. Todo arquivo novo em `rtl/` precisa ser adicionado ao projeto (`aurora add`), senão a elaboração falha com `Unknown module type`. Para renomear ou mover um arquivo, use `aurora move`, que atualiza o projeto junto.

| Comando | O que faz |
|---|---|
| `aurora check` | Elabora o projeto com o Icarus e passa o lint do Verilator |
| `aurora synth` | Sintetiza com o Yosys e mostra as estatísticas |
| `aurora synth --open` | Abre o RTL viewer no navegador |

As memórias são carregadas com `$readmemb` usando caminhos relativos (`program/programa.txt` e `program/ram.txt`), então a simulação precisa rodar a partir da raiz do repositório.

A pasta `.aurora8/` é gerada pela AURORA a cada compilação e está no `.gitignore`.

### Esquemáticos

As figuras em `docs/rtl/` são SVGs gerados pelo botão **Exportar SVG** do RTL viewer (o ícone de download no canto superior direito), no tema escuro. O arquivo exportado traz o módulo inteiro, sem os painéis e sem depender do zoom, com os nomes das redes e as larguras dos barramentos que estiverem ligados na barra (o padrão é tudo ligado). Depois de mudar o RTL, abra o viewer com `aurora synth --open`, entre em cada módulo (pelo painel de hierarquia, ou com dois cliques na instância: `sys` e depois `u_core`), exporte e salve por cima do arquivo de mesmo nome em `docs/rtl/`:

| Figura | Módulo no viewer |
|---|---|
| `docs/rtl/proc_DE2_115.svg` | topo |
| `docs/rtl/sys_prot.svg` | `sys` |
| `docs/rtl/proc_core.svg` | `sys` > `u_core` |


## Estrutura

```
rtl/        módulos Verilog
  board/    topo da placa, debounce e displays (proc_DE2_115, debounce, display_acc32, hex7, dig7)
  sys/      sistema e memórias (sys_prot, rom, ram)
  core/     processador (proc_core, pc_counter, instr_dec, flags_acc, ula32s, acumulador, reg_X, agu, op_b_sel)
program/    montador, programas .asm e as imagens da ROM e da RAM
docs/rtl/   esquemáticos RTL usados neste README
tb/         bancadas de teste
wave/       configurações de visualização de forma de onda
fpga.json   mapeamento de pinos da DE2-115
DLP-Proc0.spf   projeto da AURORA
```

## Estado atual

- O `flags_acc` também calcula `par` e `div0`, mas nenhuma instrução usa esses flags. O lint avisa que os dois estão sem uso no `proc_core`.
- A divisão por zero não é tratada pela ULA. O flag `div0` detecta o caso, mas não está ligado a nada.
- O programa não tem acesso a entrada e saída: nenhuma instrução lê os botões ou as chaves, nem escreve nos displays ou nos LEDs. Para o `sys_prot` virar um microcontrolador, o caminho mais simples é mapear entrada e saída em endereços da RAM, sem mudar o `proc_core`.
- Mudar o `X` custa três instruções (`TXA`, `ADI k`, `MVX`) e passa pelo `acc`, que termina com o novo valor do `X`.
- O `display5.v` e o `decimal16_dabble.v`, da versão de 16 bits, não são mais usados, mas continuam no projeto. Por isso o `aurora check` mostra o `display5` como um segundo topo.
- As bancadas em `tb/` instanciam o módulo `proc_placa`, de uma versão anterior, e precisam ser adaptadas. Com a separação, dá para testar o `proc_core` sozinho, com o testbench fazendo o papel das memórias. O projeto não tem testbench configurado.
