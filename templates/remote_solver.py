#!/usr/bin/env python3
"""
Modele pour les epreuves "nc host port" (Programmation, Crypto, Pwn).

Usage :
    python3 remote_solver.py HOST PORT        # contre le serveur
    python3 remote_solver.py --local ./chall  # contre un binaire local
    python3 remote_solver.py HOST PORT DEBUG  # affiche tout le trafic

Remplis solve_one() : elle recoit l'enonce d'un tour et renvoie la reponse.
Le squelette gere la boucle (souvent des centaines de tours chronometres)
et s'arrete des qu'un flag apparait.
"""
import operator
import re
import sys

from pwn import context, log, process, remote

FLAG_RE = re.compile(rb"[A-Za-z0-9_]{2,12}\{[^}\n]{3,200}\}")  # SHLK{...}, HACKDAY{...}, RM{...}
PROMPT = b"> "  # ce que le serveur affiche avant d'attendre ta reponse


def solve_one(question: bytes) -> bytes:
    """Calcule la reponse a UN tour. A adapter a l'epreuve."""
    # Exemple : "Tour 7 : 12 * -30 ?" -> on cherche l'operation, pas tous les nombres
    m = re.search(rb"(-?\d+)\s*([-+*/%])\s*(-?\d+)", question)
    if not m:
        raise ValueError(f"operation introuvable dans {question[-200:]!r}")
    a, op, b = int(m[1]), m[2].decode(), int(m[3])
    res = {"+": operator.add, "-": operator.sub, "*": operator.mul,
           "/": operator.floordiv, "%": operator.mod}[op](a, b)
    return str(res).encode()


def connect():
    args = [a for a in sys.argv[1:] if a not in ("DEBUG",)]
    context.log_level = "debug" if "DEBUG" in sys.argv else "info"
    if args and args[0] == "--local":
        return process(args[1:])
    if len(args) < 2:
        sys.exit(__doc__)
    return remote(args[0], int(args[1]))


def main():
    io = connect()
    rounds = 0
    while True:
        try:
            data = io.recvuntil(PROMPT, timeout=10)
        except EOFError:
            data = io.recvall(timeout=2)
            break
        if m := FLAG_RE.search(data):
            log.success(f"FLAG : {m.group().decode()}")
            return
        if not data:  # delai depasse : le dernier message (souvent le flag) arrive sans PROMPT
            data = io.recvrepeat(1)
            break
        io.sendline(solve_one(data))
        rounds += 1
        if rounds % 100 == 0:
            log.info(f"{rounds} tours")
    if m := FLAG_RE.search(data):
        log.success(f"FLAG : {m.group().decode()}")
    else:
        log.warning(f"Fin sans flag apres {rounds} tours. Derniers octets :\n{data[-400:]!r}")


if __name__ == "__main__":
    main()
