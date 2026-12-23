#!/usr/bin/env python3
"""
Retrouve un petit secret (code PIN, date, mot court) a partir de son hash.
Cas typique : une archive corrompue ou une base fuitee garde le SHA-256 du
contenu, et le contenu fait 4 a 6 caracteres.

Usage :
    python3 hash_bruteforce.py HASH                          # chiffres, 1 a 6 caracteres
    python3 hash_bruteforce.py HASH --charset abc123 --max 5
    python3 hash_bruteforce.py HASH --wordlist /usr/share/wordlists/rockyou.txt
    python3 hash_bruteforce.py HASH --format "SHLK{{{}}}"     # le secret est entoure d'un format

Le type de hash est devine d'apres sa longueur (md5, sha1, sha256, sha512).
Pour du plus gros (bcrypt, NTLM, millions de candidats), passe a hashcat.
"""
import argparse
import hashlib
import itertools
import string
import sys

ALGOS = {32: "md5", 40: "sha1", 64: "sha256", 128: "sha512"}


def main():
    ap = argparse.ArgumentParser(description="Brute force d'un hash court")
    ap.add_argument("hash")
    ap.add_argument("--algo", help="md5, sha1, sha256, sha512... (devine sinon)")
    ap.add_argument("--charset", default=string.digits)
    ap.add_argument("--min", type=int, default=1)
    ap.add_argument("--max", type=int, default=6)
    ap.add_argument("--wordlist")
    ap.add_argument("--format", default="{}", help="gabarit, ex: 'SHLK{{{}}}'")
    a = ap.parse_args()

    target = a.hash.strip().lower()
    algo = a.algo or ALGOS.get(len(target))
    if not algo:
        sys.exit(f"Longueur {len(target)} inconnue : precise --algo")
    # rockyou.txt n'est pas en UTF-8 : lu en latin-1, il faut le reencoder en latin-1 pour hacher les
    # octets d'origine. En UTF-8, tous les mots accentues donnaient un hash faux.
    enc = "latin-1" if a.wordlist else "utf-8"
    h = lambda s: hashlib.new(algo, s.encode(enc)).hexdigest()

    if a.wordlist:
        cands = (w.rstrip("\r\n") for w in open(a.wordlist, encoding="latin-1"))
    else:
        cands = ("".join(p) for n in range(a.min, a.max + 1)
                 for p in itertools.product(a.charset, repeat=n))

    for n, c in enumerate(cands, 1):
        s = a.format.format(c)
        if h(s) == target:
            print(f"[+] trouve apres {n} essais ({algo}) : {s}")
            return
    print(f"[-] rien trouve ({algo}). Elargis --charset / --max ou essaie une wordlist.")


if __name__ == "__main__":
    main()
