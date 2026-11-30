# DLP-Proc0

Processador de acumulador de 16 bits escrito do zero em Verilog na disciplina de Dispositivos Lógicos Programáveis (DLP). O projeto é feito na AURORA e roda na placa **DE2-115**. O programa avança uma instrução a cada aperto de botão, e o valor do acumulador aparece em decimal nos displays de 7 segmentos.

## Arquitetura

Tem um único registrador visível, o acumulador (`acc`). Toda operação da ULA usa o `acc` como primeiro operando e uma posição da RAM como segundo, e o resultado volta para o `acc`. Cada instrução executa em um ciclo de clock.

```
            +-----------+   instr[8:0]
  PC  ----> |   ROM     |----------------+------------------+
 (4 bits)   |  16 x 9   |                |                  |
  ^         +-----------+         addr [3:0]          op [6:4], wr [7]
  |                                      |                  |
  |  jmp [8], alvo = addr                v                  v
  +---------------------------    +-----------+  b   +-----------+
                                  |   RAM     |----->|   ULA     |---> acc
                         acc ---->|  16 x 16  |      |  16 bits  |      |
                                  +-----------+  a   |  c/ sinal |      |
                                                ---->+-----------+      |
                                                |                       |
                                                +-----------------------+
```

| Módulo | Arquivo | Função |
|---|---|---|
| `proc_prot` | `rtl/proc_prot.v` | O processador: liga PC, ROM, RAM, ULA e acumulador |
| `pc_counter2` | `rtl/pc_counter2.v` | Contador de programa de 4 bits, com carga para salto |
| `rom` | `rtl/rom.v` | Memória de programa, 16 palavras de 9 bits, lida de `program/programa.txt` |
| `ram` | `rtl/ram.v` | Memória de dados, 16 palavras de 16 bits, iniciada com `program/ram.txt`. Leitura assíncrona, escrita na borda do clock |
| `ula16s` | `rtl/ula16s.v` | ULA de 16 bits com sinal |
| `acumulador` | `rtl/acumulador.v` | Registrador de 16 bits com sinal e reset síncrono |
| `proc_DE2_115` | `rtl/proc_DE2_115.v` | Topo da placa: botões, displays e LEDs |
| `debounce` | `rtl/debounce.v` | Sincronizador e filtro do botão (2^20 ciclos a 50 MHz, cerca de 21 ms) |
| `display5` | `rtl/display5.v` | Mostra um número de 16 bits com sinal em 5 displays |
| `decimal16_dabble` | `rtl/decimal16_dabble.v` | Binário para BCD pelo algoritmo double dabble |
| `dig7` | `rtl/dig7.v` | Dígito BCD para 7 segmentos |
| `flags_acc` | `rtl/flags_acc.v` | Flags `zero`, `par` e `div0` (ainda não ligado ao processador) |

Todos os sinais do caminho de dados são declarados `signed`. Basta um barramento sem sinal numa expressão para a conta inteira virar sem sinal, por isso a regra é manter tudo com sinal.

## Formato da instrução

Cada instrução tem 9 bits. Não há decodificador: os bits da palavra vão direto para os sinais de controle.

```
  8     7     6  5  4    3  2  1  0
+-----+-----+---------+------------+
| jmp | wr  |   op    |    addr    |
+-----+-----+---------+------------+
```

| Campo | Bits | Significado |
|---|---|---|
| `jmp` | 8 | 1 carrega `addr` no PC (salto) |
| `wr` | 7 | 1 escreve o `acc` em `RAM[addr]` |
| `op` | 6:4 | Operação da ULA |
| `addr` | 3:0 | Endereço da RAM, ou destino do salto |

Operações da ULA (`op`):

| `op` | Nome | Resultado |
|---|---|---|
| `000` | ADD | `acc + RAM[addr]` |
| `001` | SUB | `acc - RAM[addr]` |
| `010` | MUL | `acc * RAM[addr]` (16 bits menos significativos) |
| `011` | DIV | `acc / RAM[addr]` |
| `100` | LOAD | `RAM[addr]` |
| `101` | NOP | `acc` (não muda) |

## Conjunto de instruções

O montador (`program/montador.py`) reconhece estes mnemônicos:

| Instrução | Código | Efeito |
|---|---|---|
| `ADD a` | `00000 aaaa` | `acc = acc + mem[a]` |
| `SUB a` | `00001 aaaa` | `acc = acc - mem[a]` |
| `MLT a` | `00010 aaaa` | `acc = acc * mem[a]` |
| `DIV a` | `00011 aaaa` | `acc = acc / mem[a]` |
| `LOD a` | `00100 aaaa` | `acc = mem[a]` |
| `NOP` | `00101 0000` | não faz nada |
| `SET a` | `01101 aaaa` | `mem[a] = acc` |
| `JMP a` | `10101 aaaa` | `pc = a` |
| `HLT` | `10101 pppp` | salta para a própria linha e fica parado |

`SET`, `JMP` e `HLT` usam a operação NOP da ULA para o acumulador não mudar.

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

   O montador gera os 9 bits de cada instrução, comenta cada linha com o que ela faz e completa a ROM com NOP até 16 linhas. Não edite `programa.txt` à mão: edite o `.asm` e monte de novo.

3. Coloque os dados iniciais em `program/ram.txt`, uma palavra de 16 bits em binário por linha.

Com `mem[0] = 3`, o exemplo acima carrega 3 e soma 3 a cada volta do laço: o `acc` passa por 3, 6, 9, 12 e assim por diante. O aperto em que executa o `JMP` não muda o `acc`.

## Na placa DE2-115

| Elemento | Uso |
|---|---|
| `KEY[0]` | Clock: cada aperto executa uma instrução |
| `KEY[1]` + `KEY[0]` | Reset: segure `KEY[1]` e aperte `KEY[0]`. Zera o `acc` e volta o PC para 0 |
| `HEX4` a `HEX0` | Valor do `acc` em decimal (módulo) |
| `LEDG[7]` | Sinal do `acc` (aceso = negativo) |
| `LEDG[0]` | Nível do botão `KEY[0]` já filtrado |
| `HEX7`, `HEX6` | PC em decimal (0 a 15) |
| `LEDR` | Palavra da instrução atual |

O botão é o clock do processador. O `debounce` garante uma única borda de subida por aperto, mesmo com a trepidação do contato.

## Projeto na AURORA

O arquivo de projeto é `port_CycloneV_acc.spf`, com topo em `rtl/proc_DE2_115.v`. O `fpga.json` liga as portas do topo aos pinos da DE2-115. Abrindo a pasta na AURORA dá para fazer lint, síntese e simular na placa virtual.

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

## Estado atual

- `rtl/control_unit.v` é o começo de uma unidade de controle com opcode de 4 bits e instrução de parada. Ainda não compila (usa `opcode`, mas a porta se chama `op`, e o caso `4'b0101` aparece duas vezes) e não está ligado ao processador.
- Não existe salto condicional ainda. O `flags_acc` já calcula a flag `zero`, mas não está ligado.
- As bancadas em `tb/` e o `proc_placa_tb.v` da raiz instanciam o módulo `proc_placa`, de uma versão anterior, e precisam ser adaptadas para o `proc_DE2_115`.
- A divisão por zero não é tratada pela ULA.
