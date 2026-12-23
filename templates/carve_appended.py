#!/usr/bin/env python3
"""
Trouve les donnees cachees APRES la fin logique d'un fichier, et les fichiers
colles a l'interieur (polyglottes PDF+ZIP, PNG+ZIP, JPG+RAR...).

Usage : python3 carve_appended.py fichier [dossier_sortie]

Complement de binwalk/foremost : on voit exactement OU commence chaque morceau
et ce qui reste apres le marqueur de fin (IEND, FFD9, %%EOF, fin de ZIP).
"""
import os
import struct
import sys

MAX_FILES = 40
SIGS = {
    b"\x89PNG\r\n\x1a\n": "png",
    b"\xff\xd8\xff": "jpg",
    b"GIF8": "gif",
    b"%PDF-": "pdf",
    b"PK\x03\x04": "zip",
    b"Rar!\x1a\x07": "rar",
    b"7z\xbc\xaf\x27\x1c": "7z",
    b"\x1f\x8b\x08": "gz",
    b"BZh": "bz2",
    b"\x7fELF": "elf",
    b"MZ": "exe",
    b"RIFF": "riff",
    b"OggS": "ogg",
    b"ID3": "mp3",
    b"%!PS": "ps",
}


def gif_end(data: bytes) -> int | None:
    """Suit les blocs du GIF jusqu'au marqueur de fin 0x3B."""
    try:
        i = 13 + (3 << ((data[10] & 7) + 1) if data[10] & 0x80 else 0)
        while data[i] != 0x3B:
            if data[i] == 0x2C:  # image
                i += 10 + (3 << ((data[i + 9] & 7) + 1) if data[i + 9] & 0x80 else 0) + 1
            elif data[i] == 0x21:  # extension
                i += 2
            else:
                return None
            while data[i]:  # sous-blocs
                i += data[i] + 1
            i += 1
        return i + 1
    except IndexError:
        return None


def logical_end(data: bytes, kind: str) -> int | None:
    """Offset juste apres la fin 'officielle' du premier fichier."""
    if kind == "png":
        i = 8  # on suit les blocs : "IEND" peut aussi apparaitre par hasard dans les donnees
        while i + 12 <= len(data):
            size = struct.unpack(">I", data[i:i + 4])[0]
            if data[i + 4:i + 8] == b"IEND":
                return i + 12
            i += 12 + size
        return None
    if kind == "jpg":
        # on saute les segments jusqu'a l'image : la miniature EXIF a son propre marqueur de fin FFD9
        i = 2
        while i + 4 <= len(data) and data[i] == 0xFF and data[i + 1] != 0xDA:
            i += 2 + struct.unpack(">H", data[i + 2:i + 4])[0]
        i = data.find(b"\xff\xd9", i)
        return i + 2 if i != -1 else None
    if kind == "gif":
        return gif_end(data)
    if kind in ("pdf", "ps"):
        i = data.rfind(b"%%EOF")
        return i + 5 if i != -1 else None
    if kind == "zip":
        i = data.rfind(b"PK\x05\x06")
        if i == -1 or i + 22 > len(data):
            return None
        comment_len = struct.unpack("<H", data[i + 20:i + 22])[0]
        return i + 22 + comment_len
    return None


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    path = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.basename(path) + "_carved"
    data = open(path, "rb").read()
    os.makedirs(out, exist_ok=True)

    first = next((k for s, k in SIGS.items() if data.startswith(s)), None)
    print(f"[i] {path} : {len(data)} octets, type detecte : {first or 'inconnu'}")

    if first:
        end = logical_end(data, first)
        if end is not None:
            tail = data[end:].lstrip(b"\r\n\x00 ")
            if tail:
                p = os.path.join(out, "apres_la_fin.bin")
                open(p, "wb").write(data[end:])
                print(f"[!] {len(data) - end} octets APRES la fin logique (offset {end:#x}) -> {p}")
                print(f"    debut : {tail[:60]!r}")
            else:
                print("[ok] rien apres la fin logique")

    found = []
    for sig, kind in SIGS.items():
        start = 1
        while (i := data.find(sig, start)) != -1:
            if not (kind in ("exe", "bz2") and i > 0):  # trop de faux positifs pour 'MZ' et 'BZh'
                found.append((i, kind))
            start = i + 1
    if len(found) > MAX_FILES:  # chaque morceau va jusqu'a la fin du fichier : le disque se remplirait vite
        print(f"[!] {len(found)} signatures, seules les {MAX_FILES} premieres sont extraites")
    for n, (off, kind) in enumerate(sorted(found)[:MAX_FILES]):
        p = os.path.join(out, f"{n:02d}_{off:#x}.{kind}")
        open(p, "wb").write(data[off:])
        print(f"[+] signature {kind} a l'offset {off:#x} -> {p}")
    if not found:
        print("[ok] aucune autre signature dans le fichier")
    print("\nPiste suivante : file, unzip -l, 7z l, binwalk -e, ou ouvre les .bin dans HxD.")


if __name__ == "__main__":
    main()
