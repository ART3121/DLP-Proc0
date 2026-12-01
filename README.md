# DLP-Proc0

Sistema com um processador de acumulador de 16 bits, escrito do zero em Verilog na disciplina de Dispositivos Lógicos Programáveis (DLP). O projeto é feito na AURORA e roda na placa **DE2-115**. O programa avança uma instrução a cada aperto de botão, e o valor do acumulador aparece em decimal nos displays de 7 segmentos.

## Hierarquia

O projeto separa o processador das memórias e da placa, em três níveis:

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

### Interface do processador

A arquitetura é Harvard: a memória de programa e a de dados são separadas, cada uma com seu barramento. Por isso o `proc_core` tem duas portas de memória, e busca a instrução e lê o operando no mesmo ciclo.

| Porta | Direção | Largura | Função |
|---|---|---|---|
| `clk`, `rst` | entrada | 1 | Clock e reset síncrono |
| `addr_rom` | saída | 4 | Endereço da instrução (o PC) |
| `data_rom` | entrada | 8 | Instrução lida da ROM |
| `addr_ram` | saída | 4 | Endereço do operando, campo `addr` da instrução |
| `we_ram` | saída | 1 | Escreve o `acc` em `RAM[addr_ram]` |
| `sram_out` | entrada | 16 | Operando lido da RAM |
| `acc_out` | saída | 16 | O acumulador, também o dado escrito na RAM |

As duas memórias precisam ter leitura assíncrona: a instrução e o operando têm que chegar no mesmo ciclo em que o endereço muda. Com memória de leitura síncrona, como a memória de bloco da FPGA, o processador precisaria de mais de um ciclo por instrução.

## Arquitetura do processador

Tem um único registrador visível, o acumulador (`acc`). Toda operação da ULA usa o `acc` como primeiro operando e uma posição da RAM como segundo, e o resultado volta para o `acc`. Cada instrução executa em um ciclo de clock.

Controle:

```
  PC --> ROM --+-- opcode [7:4] --> instr_dec --+--> ld     : PC carrega addr (salto)
               |                        ^       +--> we     : escreve o acc na RAM
               |                        |       +--> op_ula : operação da ULA
               |                       zero
               |                        |
               |            acc --> flags_acc
               |
               +-- addr [3:0] --> endereço da RAM e alvo do salto no PC
```

Dados:

```
  RAM[addr] --b--+
                 +--> ULA --> acumulador --+--> acc
        acc --a--+                         |
                                           +--> RAM[addr] (quando we = 1)
```

| Nível | Módulo | Arquivo | Função |
|---|---|---|---|
| Placa | `proc_DE2_115` | `rtl/proc_DE2_115.v` | Topo da placa: botões, displays e LEDs |
| Placa | `debounce` | `rtl/debounce.v` | Sincronizador e filtro do botão (2^20 ciclos a 50 MHz, cerca de 21 ms) |
| Placa | `display5` | `rtl/display5.v` | Mostra um número de 16 bits com sinal em 5 displays |
| Placa | `decimal16_dabble` | `rtl/decimal16_dabble.v` | Binário para BCD pelo algoritmo double dabble |
| Placa | `dig7` | `rtl/dig7.v` | Dígito BCD para 7 segmentos |
| Sistema | `sys_prot` | `rtl/sys_prot.v` | Protótipo do sistema: liga o processador à ROM e à RAM |
| Sistema | `rom` | `rtl/rom.v` | Memória de programa, 16 palavras de 8 bits, lida de `program/programa.txt`. Leitura assíncrona |
| Sistema | `ram` | `rtl/ram.v` | Memória de dados, 16 palavras de 16 bits, iniciada com `program/ram.txt`. Leitura assíncrona, escrita na borda do clock |
| Processador | `proc_core` | `rtl/proc_core.v` | O processador (CPU), sem memória: liga PC, decodificador, flags, ULA e acumulador |
| Processador | `pc_counter` | `rtl/pc_counter.v` | Contador de programa de 4 bits, com carga para salto |
| Processador | `instr_dec` | `rtl/instr_dec.v` | Decodificador: transforma o opcode de 4 bits em `op_ula`, `we` e `ld` |
| Processador | `flags_acc` | `rtl/flags_acc.v` | Flags sobre o `acc`: `zero`, `neg`, `par` e `div0`. Só o `zero` é usado hoje |
| Processador | `ula16s` | `rtl/ula16s.v` | ULA de 16 bits com sinal |
| Processador | `acumulador` | `rtl/acumulador.v` | Registrador de 16 bits com sinal e reset síncrono |

Todos os sinais do caminho de dados são declarados `signed`. Basta um barramento sem sinal numa expressão para a conta inteira virar sem sinal, por isso a regra é manter tudo com sinal.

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

Operações da ULA (`op_ula`):

| `op_ula` | Nome | Resultado |
|---|---|---|
| `000` | ADD | `acc + RAM[addr]` |
| `001` | SUB | `acc - RAM[addr]` |
| `010` | MUL | `acc * RAM[addr]` (16 bits menos significativos) |
| `011` | DIV | `acc / RAM[addr]` |
| `100` | LOAD | `RAM[addr]` |
| `101` | NOP | `acc` (não muda) |

## Conjunto de instruções

O montador (`program/montador.py`) reconhece estes mnemônicos. Os opcodes têm que bater com os `define` de `rtl/instr_dec.v`.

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

   O montador gera os 8 bits de cada instrução, comenta cada linha com o que ela faz e completa a ROM com NOP até 16 linhas. Não edite `programa.txt` à mão: edite o `.asm` e monte de novo. Se mudar um opcode no `instr_dec.v`, mude no montador e remonte o programa.

3. Coloque os dados iniciais em `program/ram.txt`, uma palavra de 16 bits em binário por linha.

Com `mem[0] = 3`, o exemplo acima carrega 3 e soma 3 a cada volta do laço: o `acc` passa por 3, 6, 9, 12 e assim por diante. O aperto em que executa o `JMP` não muda o `acc`.

O `program/t8_teste_JZN.asm` usa o `JNZ` para somar `mem[0] + (mem[0] - 1) + ... + 1` em `mem[2]`. Com `mem[0] = 5`, `mem[1] = 1` e `mem[2] = 0`, ele para no `HLT` da linha 8 com `acc = 15`.

## Na placa DE2-115

| Elemento | Uso |
|---|---|
| `KEY[0]` | Clock: cada aperto executa uma instrução |
| `KEY[1]` + `KEY[0]` | Reset: segure `KEY[1]` e aperte `KEY[0]`. Zera o `acc` e volta o PC para 0 |
| `HEX4` a `HEX0` | Valor do `acc` em decimal (módulo) |
| `LEDG[7]` | Sinal do `acc` (aceso = negativo) |
| `LEDG[0]` | Nível do botão `KEY[0]` já filtrado |
| `HEX7`, `HEX6` | PC em decimal (0 a 15) |
| `LEDR[7:0]` | Palavra da instrução atual (`LEDR[7:4]` é o opcode) |

O botão é o clock do processador. O `debounce` garante uma única borda de subida por aperto, mesmo com a trepidação do contato.

## Projeto na AURORA

O arquivo de projeto é `port_CycloneV_acc.spf`, com topo em `rtl/proc_DE2_115.v`. O `fpga.json` liga as portas do topo aos pinos da DE2-115. Abrindo a pasta na AURORA dá para fazer lint, síntese e simular na placa virtual. Todo arquivo novo em `rtl/` precisa ser adicionado ao projeto, senão a elaboração falha com `Unknown module type`.

As memórias são carregadas com `$readmemb` usando caminhos relativos (`program/programa.txt` e `program/ram.txt`), então a simulação precisa rodar a partir da raiz do repositório.

A pasta `.aurora8/` é gerada pela AURORA a cada compilação e está no `.gitignore`.

## Estrutura

```
rtl/        módulos Verilog
program/    montador, programas .asm e as imagens da ROM e da RAM
tb/         bancadas de teste
wave/       configurações de visualização de forma de onda
fpga.json   mapeamento de pinos da DE2-115
port_CycloneV_acc.spf   projeto da AURORA
```

Todo módulo em `rtl/` começa com um cabeçalho em inglês, numa caixa de 78 colunas:

```verilog
// ======================================================================== //
// Module Name: pc_counter
// Author:      Arthur Araújo Martins
// Date:        2026-11-09
//
// Description: 4-bit program counter. Increments on every clock or loads
//              target when load = 1 (jump). Synchronous reset.
// ======================================================================== //
```

`Date` é a data em que o arquivo foi criado. Os comentários dentro do código ficam em português.

## Estado atual

- O `flags_acc` também calcula `neg`, `par` e `div0`, mas nenhuma instrução usa esses flags ainda. O lint avisa que estão sem uso e a síntese os remove.
- A divisão por zero não é tratada pela ULA. O flag `div0` detecta o caso, mas não está ligado a nada.
- O programa não tem acesso a entrada e saída: nenhuma instrução lê os botões ou as chaves, nem escreve nos displays ou nos LEDs. Para o `sys_prot` virar um microcontrolador, o caminho mais simples é mapear entrada e saída em endereços da RAM, sem mudar o `proc_core`.
- As bancadas em `tb/` e o `proc_placa_tb.v` da raiz instanciam o módulo `proc_placa`, de uma versão anterior, e precisam ser adaptadas. Com a separação, dá para testar o `proc_core` sozinho, com o testbench fazendo o papel das memórias. O projeto não tem testbench configurado.
