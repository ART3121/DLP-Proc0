# DLP-Proc0

Sistema com um processador de acumulador de 16 bits, escrito do zero em Verilog na disciplina de Dispositivos Lógicos Programáveis (DLP). O projeto é feito na AURORA e roda na placa **DE2-115**. O programa avança uma instrução a cada aperto de botão, e o valor do acumulador aparece em decimal nos displays de 7 segmentos.

As figuras deste README são prints do RTL viewer da AURORA (`aurora synth --open`) a partir do código atual. Ver [Esquemáticos](#esquemáticos) para gerar de novo.

## Hierarquia

O projeto separa o processador das memórias e da placa, em três níveis. Cada nível tem sua pasta em `rtl/`: `board/` para a placa, `sys/` para o sistema e `core/` para o processador.

```
proc_DE2_115            topo da placa: botões, displays e LEDs
 ├── debounce           filtro do botão que serve de clock
 ├── display5           acc em decimal nos displays
 │    ├── decimal16_dabble
 │    └── dig7 (x5)
 ├── dig7 (x2)          PC em decimal
 └── sys_prot  (sys)    protótipo do sistema: processador + memórias
      ├── proc_core (u_core)   o processador (CPU)
      │    ├── pc_counter  (PC)
      │    ├── instr_dec   (u_dec)
      │    ├── flags_acc   (u_flags)
      │    ├── ula16s      (ula0)
      │    └── acumulador  (acc_reg)
      ├── rom       (u_rom)    memória de programa
      └── ram       (u_ram)    memória de dados
```

- **`proc_core`** é o processador: busca, decodifica e executa. Não tem memória dentro.
- **`sys_prot`** é o sistema: liga o processador à ROM e à RAM. Ainda não é um microcontrolador, porque o programa não tem acesso a entrada e saída (ver [Estado atual](#estado-atual)).
- **`proc_DE2_115`** liga o sistema à placa. Os displays e os LEDs leem o `acc`, o PC e a instrução direto do hardware, como uma janela de depuração. O programa não controla o que aparece ali.

### Como ler os esquemáticos

| Elemento | Significado |
|---|---|
| Etiqueta preta com ponta | Porta do módulo: entradas à esquerda, saídas à direita |
| Caixa azul | Instância de submódulo: nome da instância em negrito, módulo em azul, pinos listados |
| Trapézio verde-azulado | Multiplexador, com as entradas `0` e `1` |
| Círculo | Operador: `-` é aritmética, `≥` é comparação |
| Triângulo com bolinha | Inversor (NOT) |
| Etiqueta marrom | Constante (`4'b1010` é 1010 em binário, 4 bits; `10'h0` são 10 bits em 0) |
| Barra vertical grossa | Junção ou separação de barramento, com os bits de cada fio (`7:4`, `3:0`) |
| Número sobre um traço no fio | Largura do barramento |
| Texto cinza sob o fio | Nome da rede |

## Placa: `proc_DE2_115`

![Esquemático RTL de proc_DE2_115](docs/rtl/proc_DE2_115.png)

Embaixo, à esquerda, o `KEY` é separado em dois bits. O `KEY[0]` entra no `debounce` (`circ_db`), cuja saída `stb_clk` é o clock do `sys` e também vai para `LEDG[0]`. O `KEY[1]` passa pelo inversor e vira o `rst`. O `acc_out` sobe para o `display5` (`u_display`), que acende `HEX0` a `HEX4`, e o `neg` dele vai para `LEDG[7]`; os bits 6:1 do `LEDG` recebem a constante `6'h0`. A instrução (`instr`) ocupa `LEDR[7:0]`, e `LEDR[17:8]` recebe `10'h0`. Embaixo, à direita, o PC é separado em dezena e unidade: os dois comparadores `≥` testam `pc >= 10`, a subtração faz `pc - 10`, e os dois multiplexadores escolhem os dígitos que vão para os `dig7` de `HEX6` e `HEX7`.

| Elemento | Uso |
|---|---|
| `KEY[0]` | Clock: cada aperto executa uma instrução |
| `KEY[1]` + `KEY[0]` | Reset: segure `KEY[1]` e aperte `KEY[0]`. Zera o `acc` e volta o PC para 0 |
| `HEX4` a `HEX0` | Valor do `acc` em decimal (módulo) |
| `LEDG[7]` | Sinal do `acc` (aceso = negativo) |
| `LEDG[0]` | Nível do botão `KEY[0]` já filtrado |
| `HEX7`, `HEX6` | PC em decimal (0 a 15) |
| `LEDR[7:0]` | Palavra da instrução atual (`LEDR[7:4]` é o opcode) |

O botão é o clock do processador. O `debounce` sincroniza o botão com os 50 MHz da placa e só aceita um nível novo depois de 2^20 ciclos parados (cerca de 21 ms), o que garante uma única borda de subida por aperto, mesmo com a trepidação do contato.

| Módulo | Arquivo | Função |
|---|---|---|
| `proc_DE2_115` | `rtl/board/proc_DE2_115.v` | Topo da placa: liga o `sys_prot` aos botões, displays e LEDs |
| `debounce` | `rtl/board/debounce.v` | Sincronizador e filtro do botão `KEY[0]` |
| `display5` | `rtl/board/display5.v` | Número de 16 bits com sinal em 5 displays |
| `decimal16_dabble` | `rtl/board/decimal16_dabble.v` | Binário para BCD pelo algoritmo double dabble |
| `dig7` | `rtl/board/dig7.v` | Dígito BCD para 7 segmentos |

## Sistema: `sys_prot`

![Esquemático RTL de sys_prot](docs/rtl/sys_prot.png)

O processador (`u_core`) fica à esquerda, a ROM (`u_rom`) em cima e a RAM (`u_ram`) embaixo. O `addr_rom` sai do processador, entra na ROM e também sai do sistema; a instrução volta pelo `data_rom` e sai em `instr`. O `addr_ram` e o `we_ram` vão para a RAM, e o `data_out` dela volta como `sram_out`. O `acc_out` é ao mesmo tempo a saída do sistema e o `data_in` da RAM: o único dado que o processador escreve na memória é o acumulador.

A arquitetura é Harvard: a memória de programa e a de dados são separadas, cada uma com seu barramento. Por isso o `proc_core` tem duas portas de memória, e busca a instrução e lê o operando no mesmo ciclo.

| Porta do `proc_core` | Direção | Largura | Função |
|---|---|---|---|
| `clk`, `rst` | entrada | 1 | Clock e reset síncrono |
| `addr_rom` | saída | 4 | Endereço da instrução (o PC) |
| `data_rom` | entrada | 8 | Instrução lida da ROM |
| `addr_ram` | saída | 4 | Endereço do operando, campo `addr` da instrução |
| `we_ram` | saída | 1 | Escreve o `acc` em `RAM[addr_ram]` |
| `sram_out` | entrada | 16 | Operando lido da RAM |
| `acc_out` | saída | 16 | O acumulador, também o dado escrito na RAM |

As duas memórias têm leitura assíncrona: a instrução e o operando chegam no mesmo ciclo em que o endereço muda. Com memória de leitura síncrona, como a memória de bloco da FPGA, o processador precisaria de mais de um ciclo por instrução.

O `sys_prot` está em `rtl/sys/sys_prot.v`, junto com as duas memórias:

| Memória | Arquivo | Tamanho | Conteúdo inicial |
|---|---|---|---|
| `rom` | `rtl/sys/rom.v` | 16 palavras de 8 bits | `program/programa.txt`, gerado pelo montador |
| `ram` | `rtl/sys/ram.v` | 16 palavras de 16 bits | `program/ram.txt`. Escrita na borda de subida do clock quando `we = 1` |

## Processador: `proc_core`

![Esquemático RTL de proc_core](docs/rtl/proc_core.png)

Tem um único registrador visível, o acumulador (`acc`). Toda operação da ULA usa o `acc` como primeiro operando e uma posição da RAM como segundo, e o resultado volta para o `acc`. Cada instrução executa em um ciclo de clock.

No esquemático, o `data_rom` (embaixo, à esquerda) é separado em dois campos. Os bits 7:4 são o opcode e vão para o decodificador `u_dec`. Os bits 3:0 são o endereço, que sai em `addr_ram` e também chega ao `target` do `PC`, para os saltos. O `u_dec` gera três sinais: `ld` (`load_pc`) para o `PC`, `we` para a saída `we_ram` e `op_ula` (`opcode_alu`) para a ULA e para o `u_flags`. A ULA (`ula0`) recebe `acc_out` e `sram_out`, e o resultado (`rslt`) entra no `acc_reg`, cuja saída volta para a ULA, para o `u_flags` e para a porta `acc_out`. Do `u_flags`, só o `zero` volta para o `u_dec` (`flag_zero`); as saídas `neg`, `par` e `div0` ficam soltas.

| Módulo | Arquivo | Função |
|---|---|---|
| `proc_core` | `rtl/core/proc_core.v` | O processador: liga os módulos abaixo |
| `pc_counter` | `rtl/core/pc_counter.v` | Contador de programa de 4 bits, com carga para salto |
| `instr_dec` | `rtl/core/instr_dec.v` | Decodificador: transforma o opcode de 4 bits em `op_ula`, `we` e `ld` |
| `flags_acc` | `rtl/core/flags_acc.v` | Flags sobre o `acc`: `zero`, `neg`, `par` e `div0`. Só o `zero` é usado |
| `ula16s` | `rtl/core/ula16s.v` | ULA de 16 bits com sinal |
| `acumulador` | `rtl/core/acumulador.v` | Registrador de 16 bits com sinal e reset síncrono |

Todos os sinais do caminho de dados são declarados `signed`. Basta um barramento sem sinal numa expressão para a conta inteira virar sem sinal, por isso a regra é manter tudo com sinal.

### Operações da ULA

A ULA calcula soma, subtração, multiplicação e divisão ao mesmo tempo, e um multiplexador escolhe um dos resultados conforme o `op_ula`.

| `op_ula` | Nome | Resultado |
|---|---|---|
| `000` | ADD | `acc + RAM[addr]` |
| `001` | SUB | `acc - RAM[addr]` |
| `010` | MUL | `acc * RAM[addr]` (16 bits menos significativos) |
| `011` | DIV | `acc / RAM[addr]` |
| `100` | LOAD | `RAM[addr]` |
| `101` | NOP | `acc` (não muda) |

## Formato da instrução

Cada instrução tem 8 bits: um opcode de 4 bits e um endereço de 4 bits.

```
  7  6  5  4    3  2  1  0
+------------+------------+
|   opcode   |    addr    |
+------------+------------+
```

| Campo | Bits | Significado |
|---|---|---|
| `opcode` | 7:4 | Qual instrução executar, decodificado pelo `instr_dec` |
| `addr` | 3:0 | Endereço da RAM, ou destino do salto |

O `instr_dec` transforma o opcode em uma palavra de controle de 5 bits, `{ld, we, op_ula}`:

| Sinal | Bits | Significado |
|---|---|---|
| `ld` | 4 | 1 carrega `addr` no PC (salto) |
| `we` | 3 | 1 escreve o `acc` em `RAM[addr]` |
| `op_ula` | 2:0 | Operação da ULA |

## Conjunto de instruções

O montador (`program/montador.py`) reconhece estes mnemônicos. Os opcodes têm que bater com os `define` de `rtl/core/instr_dec.v`.

| Instrução | Opcode | `{ld, we, op_ula}` | Efeito |
|---|---|---|---|
| `ADD a` | `0000` | `0 0 000` | `acc = acc + mem[a]` |
| `SUB a` | `0001` | `0 0 001` | `acc = acc - mem[a]` |
| `MLT a` | `0010` | `0 0 010` | `acc = acc * mem[a]` |
| `DIV a` | `0011` | `0 0 011` | `acc = acc / mem[a]` |
| `LOD a` | `0100` | `0 0 100` | `acc = mem[a]` |
| `NOP` | `0101` | `0 0 101` | não faz nada |
| `SET a` | `0110` | `0 1 101` | `mem[a] = acc` |
| `JMP a` | `0111` | `1 0 101` | `pc = a` |
| `JIZ a` | `1000` | `zero 0 101` | `pc = a` se `acc == 0` |
| `JNZ a` | `1001` | `~zero 0 101` | `pc = a` se `acc != 0` |
| `HLT` | `1010` | `1 0 101` | salta para a própria linha e fica parado |

Os opcodes `1011` a `1111` não são usados e o decodificador os trata como NOP. `SET`, os saltos e `HLT` usam a operação NOP da ULA para o acumulador não mudar.

## Saltos condicionais

`JIZ` e `JNZ` não fazem conta nem mexem no `acc`: só escolhem a próxima linha. O PC tem duas opções, `pc + 1` ou `addr`, e o sinal `ld` escolhe entre elas. Nas instruções comuns o `ld` é fixo em 0, no `JMP` e no `HLT` é fixo em 1, e nos saltos condicionais ele é o próprio flag `zero` do `flags_acc` (ou o inverso dele), que muda conforme o valor do `acc` naquele ciclo.

O teste olha o `acc` deixado pela instrução anterior. Para comparar dois valores, subtraia um do outro antes do salto: `x - y` dá zero exatamente quando `x == y`.

Qualquer programa pode ser escrito com um só dos dois, mais `JMP`. Ter os dois economiza esse `JMP`. Escolha pela situação em que o programa deve desviar:

- `JNZ`: repetir enquanto o `acc` não zerou. Fica no fim do laço e aponta para trás, como um `do while`.
- `JIZ`: desviar quando o `acc` zerou. Fica no começo do laço ou num `if`, e aponta para frente.

```asm
; do { acc--; } while (acc != 0);
LOD 0      ; 0: acc = mem[0]
SUB 1      ; 1: acc = acc - mem[1]
JNZ 1      ; 2: ainda não zerou? volta
HLT        ; 3

; while (acc != 0) { acc--; }
LOD 0      ; 0: acc = mem[0]
JIZ 4      ; 1: já começa em zero? pula o laço
SUB 1      ; 2: acc = acc - mem[1]
JNZ 2      ; 3: ainda não zerou? volta
HLT        ; 4
```

## Escrevendo um programa

1. Escreva o programa em assembly, um comando por linha, com endereços em decimal de 0 a 15. Comentários começam com `;`, `#` ou `//`.

   ```asm
   LOD 0      ; acc = mem[0]
   ADD 0      ; acc = acc + mem[0]
   JMP 1      ; volta para a linha 1
   ```

2. Monte:

   ```sh
   python3 program/montador.py program/soma.asm -o program/programa.txt
   ```

   O montador gera os 8 bits de cada instrução, comenta cada linha com o que ela faz e completa a ROM com NOP até 16 linhas. Não edite `programa.txt` à mão: edite o `.asm` e monte de novo. Se mudar um opcode no `rtl/core/instr_dec.v`, mude no montador e remonte o programa.

3. Coloque os dados iniciais em `program/ram.txt`, uma palavra de 16 bits em binário por linha.

Com `mem[0] = 3`, o exemplo acima carrega 3 e soma 3 a cada volta do laço: o `acc` passa por 3, 6, 9, 12 e assim por diante. O aperto em que executa o `JMP` não muda o `acc`.

O `program/t8_teste_JZN.asm` usa o `JNZ` para somar `mem[0] + (mem[0] - 1) + ... + 1` em `mem[2]`. Com `mem[0] = 5`, `mem[1] = 1` e `mem[2] = 0` (o `ram.txt` atual), ele para no `HLT` da linha 8 com `acc = 15`.

## Projeto na AURORA

O arquivo de projeto é `DLP-Proc0.spf`, com topo em `rtl/board/proc_DE2_115.v`. O `fpga.json` liga as portas do topo aos pinos da DE2-115. Todo arquivo novo em `rtl/` precisa ser adicionado ao projeto (`aurora add`), senão a elaboração falha com `Unknown module type`.

| Comando | O que faz |
|---|---|
| `aurora check` | Elabora o projeto com o Icarus e passa o lint do Verilator |
| `aurora synth` | Sintetiza com o Yosys e mostra as estatísticas |
| `aurora synth --open` | Abre o RTL viewer no navegador |

As memórias são carregadas com `$readmemb` usando caminhos relativos (`program/programa.txt` e `program/ram.txt`), então a simulação precisa rodar a partir da raiz do repositório.

A pasta `.aurora8/` é gerada pela AURORA a cada compilação e está no `.gitignore`.

### Esquemáticos

As figuras em `docs/rtl/` são prints do RTL viewer, com os painéis de hierarquia e de detalhes fechados. Depois de mudar o RTL, abra o viewer com `aurora synth --open`, entre em cada módulo (dois cliques na instância: `sys` e depois `u_core`), tire o print e salve por cima do arquivo de mesmo nome em `docs/rtl/`:

| Figura | Módulo no viewer |
|---|---|
| `docs/rtl/proc_DE2_115.png` | topo |
| `docs/rtl/sys_prot.png` | `sys` |
| `docs/rtl/proc_core.png` | `sys` > `u_core` |

## Estrutura

```
rtl/        módulos Verilog
  board/    topo da placa, debounce e displays (proc_DE2_115, debounce, display5, decimal16_dabble, dig7)
  sys/      sistema e memórias (sys_prot, rom, ram)
  core/     processador (proc_core, pc_counter, instr_dec, flags_acc, ula16s, acumulador)
program/    montador, programas .asm e as imagens da ROM e da RAM
docs/rtl/   esquemáticos RTL usados neste README
tb/         bancadas de teste
wave/       configurações de visualização de forma de onda
fpga.json   mapeamento de pinos da DE2-115
DLP-Proc0.spf   projeto da AURORA
```

## Estado atual

- O `flags_acc` também calcula `neg`, `par` e `div0`, mas nenhuma instrução usa esses flags. O lint avisa que os três estão sem uso no `proc_core`.
- A divisão por zero não é tratada pela ULA. O flag `div0` detecta o caso, mas não está ligado a nada.
- O `LEDR` tem 18 bits e a instrução tem 8. O lint avisa da diferença de largura em `rtl/board/proc_DE2_115.v`; os bits de cima ficam em 0.
- O programa não tem acesso a entrada e saída: nenhuma instrução lê os botões ou as chaves, nem escreve nos displays ou nos LEDs. Para o `sys_prot` virar um microcontrolador, o caminho mais simples é mapear entrada e saída em endereços da RAM, sem mudar o `proc_core`.
- As bancadas em `tb/` instanciam o módulo `proc_placa`, de uma versão anterior, e precisam ser adaptadas. Com a separação, dá para testar o `proc_core` sozinho, com o testbench fazendo o papel das memórias. O projeto não tem testbench configurado.
