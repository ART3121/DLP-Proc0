#!/usr/bin/env python3
"""Monta um programa .asm (ou .txt) no programa.txt que a ROM le com $readmemb.

Uma instrucao por linha: MNEMONICO [arg], com o arg em decimal.
Comentarios comecam com ';', '#' ou '//'. Linhas em branco sao ignoradas.

    LDI 3      ; acc = 3
    ADD 0      ; acc = acc + mem[0]
    ADI -1     ; acc = acc - 1
    JMP 1      ; volta para a linha 1

Cada instrucao vira uma palavra de 16 bits: opcode (8 bits) + operand (8 bits).
O opcode e decodificado em hardware por rtl/core/instr_dec.v, que gera
imm (operando B da ULA vem do operand), op_ula, we (escrita na RAM) e ld
(carga do PC).

    Opcode em hex, em grupos pelo digito de cima:
    0x0X ULA com memoria:  ADD 00  SUB 01  MLT 02  DIV 03  LOD 04  NOP 05
                           AND 06  OR 07   XOR 08  NOT 09
    0x1X ULA com imediato: ADI 10  LDI 14
    0x2X saltos:           JMP 20  JIZ 21  JNZ 22  HLT 2F
    0x3X memoria:          SET 30
    JIZ addr    = salta para addr se acc == 0
    JNZ addr    = salta para addr se acc != 0
    HLT         = salto para a propria linha (sem addr)
    NOP         sem addr (sai 00000000)
    NOT         sem addr: acc = ~acc
    LDI k       = acc = k        (imediato com sinal, -128 a 127)
    ADI k       = acc = acc + k  (imediato com sinal, -128 a 127)

O operand e um endereco de 0 a 255, ou, no LDI e no ADI, um imediato de -128
a 127 em complemento de dois (-1 sai 11111111). O hardware estende o sinal
para 32 bits.

A ROM tem 256 linhas: o que sobrar e preenchido com NOP.

Uso:
    python3 montador.py programa.asm              -> programa.txt na mesma pasta
    python3 montador.py soma.asm -o programa.txt
"""

import argparse
import re
import sys
from pathlib import Path

# Tem que bater com os define de rtl/core/instr_dec.v. Grupos pelo digito de
# cima: 0x0X ULA com memoria, 0x1X ULA com imediato, 0x2X saltos, 0x3X escrita
# na memoria. Nos grupos 0 e 1, o digito de baixo e a operacao da ULA.
OPCODES = {
    "ADD": 0x00,
    "SUB": 0x01,
    "MLT": 0x02,
    "DIV": 0x03,
    "LOD": 0x04,
    "NOP": 0x05,
    "AND": 0x06,
    "OR":  0x07,
    "XOR": 0x08,
    "NOT": 0x09,
    "ADI": 0x10,
    "LDI": 0x14,
    "JMP": 0x20,
    "JIZ": 0x21,
    "JNZ": 0x22,
    "HLT": 0x2F,
    "SET": 0x30,
}
SEM_ADDR = {"NOP", "HLT", "NOT"}   # nao recebem addr
IMEDIATO = {"LDI", "ADI"}      # o operand e um valor com sinal, nao um endereco
LINHAS_ROM = 256
ADDR_MAX = 255
IMM_MIN, IMM_MAX = -128, 127

DESCRICAO = {
    "ADD": "acc = acc + mem[{a}]",
    "SUB": "acc = acc - mem[{a}]",
    "MLT": "acc = acc * mem[{a}]",
    "DIV": "acc = acc / mem[{a}]",
    "LOD": "acc = mem[{a}]",
    "NOP": "nao faz nada",
    "AND": "acc = acc & mem[{a}]",
    "OR":  "acc = acc | mem[{a}]",
    "XOR": "acc = acc ^ mem[{a}]",
    "NOT": "acc = ~acc (inverte os bits)",
    "SET": "mem[{a}] = acc",
    "JMP": "pc = {a}",
    "JIZ": "pc = {a} se acc == 0",
    "JNZ": "pc = {a} se acc != 0",
    "HLT": "para (pc = {a})",
    "LDI": "acc = {a}",
    "ADI": "acc = acc + {a}",
}


class ErroMontagem(Exception):
    pass


def tira_comentario(linha):
    return re.split(r";|#|//", linha, maxsplit=1)[0].strip()


def monta(texto, nome="entrada"):
    """Devolve a lista de (palavra de 16 bits, texto da instrucao, descricao)."""
    saida = []
    erros = []
    for num, linha in enumerate(texto.splitlines(), start=1):
        codigo = tira_comentario(linha)
        if not codigo:
            continue
        partes = codigo.replace(",", " ").split()
        mnem = partes[0].upper()
        args = partes[1:]
        onde = f"{nome}:{num}: '{codigo}'"
        pc = len(saida)

        if mnem not in OPCODES:
            erros.append(f"{onde}: instrucao desconhecida '{partes[0]}'")
            continue

        if mnem in SEM_ADDR:
            if args:
                erros.append(f"{onde}: {mnem} nao recebe endereco")
                continue
            addr = pc if mnem == "HLT" else 0
        else:
            o_que = "imediato" if mnem in IMEDIATO else "endereco"
            if len(args) != 1:
                erros.append(f"{onde}: {mnem} precisa de exatamente um {o_que}")
                continue
            try:
                addr = int(args[0], 10)
            except ValueError:
                erros.append(f"{onde}: {o_que} '{args[0]}' nao e um numero decimal")
                continue
            if mnem in IMEDIATO:
                if not IMM_MIN <= addr <= IMM_MAX:
                    erros.append(f"{onde}: imediato {addr} fora de {IMM_MIN} a {IMM_MAX}")
                    continue
            elif not 0 <= addr <= ADDR_MAX:
                erros.append(f"{onde}: endereco {addr} fora de 0 a {ADDR_MAX}")
                continue

        if mnem == "HLT" and pc > ADDR_MAX:
            erros.append(f"{onde}: HLT na linha {pc}, a ROM so vai ate {ADDR_MAX}")
            continue

        # & 0xFF: complemento de dois em 8 bits (-1 vira 11111111); nao muda 0 a 255
        palavra = format(OPCODES[mnem], "08b") + format(addr & 0xFF, "08b")
        texto_instr = mnem if mnem in SEM_ADDR else f"{mnem} {addr}"
        descricao = DESCRICAO[mnem].format(a=addr)
        if mnem == "ADI" and addr < 0:
            descricao = f"acc = acc - {-addr}"
        saida.append((palavra, texto_instr, descricao))

    if len(saida) > LINHAS_ROM:
        erros.append(f"{nome}: {len(saida)} instrucoes, a ROM so tem {LINHAS_ROM} linhas")
    if erros:
        raise ErroMontagem("\n".join(erros))

    while len(saida) < LINHAS_ROM:
        saida.append((format(OPCODES["NOP"], "08b") + "00000000", "NOP", "(preenchimento)"))
    return saida


def formata(instrucoes, origem):
    linhas = [
        f"// Gerado por montador.py a partir de {origem}. Nao edite: edite o .asm.",
        "// Uma instrucao por linha, 16 bits: opcode (8 bits) | operand (8 bits, endereco ou imediato).",
        "//",
        "//opcode operand      linha  instrucao  o que faz",
    ]
    for pc, (palavra, instr, desc) in enumerate(instrucoes):
        linhas.append(f"{palavra}   // {pc:<5d} {instr:<10s} {desc}")
    return "\n".join(linhas) + "\n"


def main():
    p = argparse.ArgumentParser(description="Monta um .asm no programa.txt da ROM (16 bits por linha).")
    p.add_argument("entrada", type=Path, help="arquivo .asm ou .txt")
    p.add_argument("-o", "--saida", type=Path,
                   help="arquivo de saida (padrao: programa.txt na pasta da entrada)")
    a = p.parse_args()

    if a.entrada.suffix.lower() not in (".asm", ".txt"):
        print(f"aviso: {a.entrada} nao termina em .asm nem .txt; montando assim mesmo", file=sys.stderr)
    saida = a.saida or a.entrada.with_name("programa.txt")
    if saida.resolve() == a.entrada.resolve():
        sys.exit(f"erro: a saida {saida} e o proprio arquivo de entrada")

    try:
        texto = a.entrada.read_text(encoding="utf-8")
        instrucoes = monta(texto, a.entrada.name)
    except OSError as e:
        sys.exit(f"erro: {e}")
    except ErroMontagem as e:
        sys.exit(f"erro de montagem:\n{e}")

    saida.write_text(formata(instrucoes, a.entrada.name), encoding="utf-8")
    print(f"{a.entrada} -> {saida}")
    for pc, (palavra, instr, _) in enumerate(instrucoes):
        if instr != "NOP" or pc < len(instrucoes) and any(i[1] != "NOP" for i in instrucoes[pc:]):
            print(f"  {pc:3d}  {palavra[:8]}_{palavra[8:]}  {instr}")


if __name__ == "__main__":
    main()
