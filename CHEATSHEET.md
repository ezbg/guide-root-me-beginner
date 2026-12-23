# 🧾 Mémo : techniques vues en CTF récents

Un repère par catégorie : quel outil ouvrir et quel concept réviser quand une épreuve y ressemble. Les exemples viennent de writeups de CTF étudiants récents (Shutlock 2026, HackDay 2026, CyberNight), recensés sur [ctf.thaysan.com](https://ctf.thaysan.com/). Le lien 📖 renvoie à l'épreuve.

Ce mémo complète le `README.md` (liste complète des outils par catégorie) et les modèles de `templates/`. Les commandes précises sont déjà dans les raccourcis que crée `install_tools.ps1`.

---

## Réflexes de départ

- `file`, puis `strings -n 8` (et `strings -e l` pour l'UTF-16 Windows), puis `exiftool` : avant tout le reste.
- **Docker fourni avec l'épreuve** : monte-le en local et travaille dessus. Tu vois les logs et tu évites de te faire bannir du serveur. C'est le point de départ de la plupart des writeups web/crypto.
- **Lis le titre et la description deux fois.** Ils annoncent souvent la faille : un nonce réutilisé, un service account, un format de fichier précis.
- **Un hash dans l'énoncé ?** Cherche-le d'abord sur [hashes.com](https://hashes.com/en/decrypt/hash) ou un moteur de recherche avant de lancer un brute force.

## Web

- Regarde dans l'ordre : code source de la page, JavaScript inline, `robots.txt`, en-têtes de réponse. *Epoch Guardian* (HackDay 2026) cachait un morceau de flag dans chacun. 📖 [writeup](https://ctf.thaysan.com/ctf-and-writeups/2026-or-hackday-qualifications/web/epoch-guardian)
- **Champs cachés et chemins d'upload** côté client : ne jamais leur faire confiance. Un champ `hidden` modifiable ou un `../` non filtré ouvre souvent la voie (traversée de répertoire, désérialisation). 📖 [Cache-Cache](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/web/cache-cache)
- **Authentification mal configurée** : certificats client acceptés sans vérification, clé JWT qui traîne dans un fichier, CVE connue du framework. Fouille les infos exposées avant d'attaquer. 📖 [Liaisons dangereuses](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/web/liaisons-dangereuses)
- Outils du dossier Web du kit : Burp (proxy), `ffuf`/`gobuster`/`feroxbuster` (fuzzing avec SecLists), `nuclei` (CVE connues).

## Réseau

- Une capture `.pcap` : commence par *Statistiques → Conversations* dans Wireshark pour repérer le flux anormal, puis filtre dessus. 📖 [ShutCorp](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/forensic/shutcorp-1-3)
- **Flux brut vers un service** (port d'impression 9100, etc.) : récupère-le avec `nc`, puis découpe le document utile avec le modèle `carve_appended.py`. 📖 [Paper Trail](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/network/paper-trail)
- **VoIP / SIP** : `nmap -sU -sV` pour identifier le PBX, `sippts` pour énumérer les extensions, puis récupérer l'audio. 📖 [Call me maybe](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/network/call-me-maybe)
- **MQTT** : s'abonner au wildcard de topics révèle souvent des identifiants qui traînent. 📖 [Nobody like mosquitoes](https://ctf.thaysan.com/ctf-and-writeups/2026-or-hackday-qualifications/misc/nobody-like-mosquitoes)
- `tshark` fait tout ce que fait Wireshark, scriptable (extraction de champs, reconstruction de flux).

## Cryptanalyse

- **Services qui signent / chiffrent à la demande** : le défaut est presque toujours algorithmique (nonce réutilisé, paramètre sous contrôle). Lis la source, pose l'équation, résous avec Python. Le modèle `remote_solver.py` gère la boucle réseau. 📖 [EdDéjàVu](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/cryptographie/eddejavu)
- Bibliothèques utiles : `pwntools` (I/O réseau), `pycryptodome`, `sympy`/`gmpy2` (arithmétique), `ecdsa`, `z3-solver`.
- Classiques : [dCode](https://www.dcode.fr/) pour identifier un chiffre, `RsaCtfTool` pour une clé RSA faible, hashcat/John avec `rockyou.txt`.

## Forensic

- **Dump mémoire** (`.dmp`, `.lime`, `.raw`) : Volatility 3. `windows.info` pour le profil, `windows.pslist`/`psscan` pour les processus (psscan retrouve ceux cachés ou terminés), `windows.memmap --dump` pour extraire la mémoire d'un processus, puis `strings` + `grep` dessus. 📖 [RAMbo](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/story/rambo)
- **Ruches Windows** (SAM/SYSTEM) : `impacket-secretsdump -sam ... -system ... LOCAL` sort les hashes, à passer ensuite en recherche/cassage. 📖 [Ringbearer](https://ctf.thaysan.com/ctf-and-writeups/2026-or-hackday-qualifications/forensic/ringbearer)
- **Fichier corrompu mais intègre par endroits** : parfois le hash du contenu original est intact dans l'en-tête → brute force court avec `hash_bruteforce.py` plutôt que réparer. 📖 [Archives à couches multiples](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/systeme/archives-a-couches-multiples-1-3)

## Stéganographie

- **Polyglotte / données ajoutées** : un fichier qui est à la fois PDF et ZIP, ou une archive collée après la fin d'une image. Le modèle `carve_appended.py` montre où commence chaque morceau. 📖 [Polyglot](https://ctf.thaysan.com/ctf-and-writeups/2026-or-hackday-qualifications/steganographie/polyglot)
- Images : `zsteg` (PNG/BMP, LSB), Stegsolve / [AperiSolve](https://www.aperisolve.com/) (plans de bits), `steghide` (données protégées par mot de passe). Audio : Audacity en vue spectrogramme.

## Système / App Script

- **Conteneur ou pod compromis** : regarde les secrets auto-montés. Un token de service account Kubernetes dans `/var/run/secrets/...` permet d'interroger l'API du cluster. 📖 [Say My Name](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/systeme/say-my-name)
- Escalade Linux classique : `sudo -l`, binaires SUID (`find / -perm -4000`), [GTFOBins](https://gtfobins.org/), `linpeas` (dans PEASS-ng).

## Programmation

- **Service `nc host port` à des centaines de tours chronométrés** (calcul, émulateur de VM, oracle) : automatise avec `pwntools`. Le modèle `remote_solver.py` fait la boucle, détecte le flag et s'arrête. 📖 [RISCy Business](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/programmation/riscy-business)

## IA (catégorie récente)

- **Modèle fourni** (`.pkl`, `.pt`) : charge-le et sers-t'en comme prévu. Dans WSL ou une VM seulement : charger un `.pkl` peut exécuter du code. Un classifieur appliqué tuile par tuile sur une image peut décoder un message binaire. 📖 [Virtuose](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/ia/virtuose)
- **Chatbot / RAG** : les épreuves tournent autour de l'injection de prompt pour contourner une consigne. Teste des entrées qui redéfinissent le contexte. 📖 [L'IArchiviste](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/ia/liarchiviste)
- Outils déjà dans le kit (option `-AI`) : `torch`, `transformers`, plus `numpy`/`scikit-learn`/`pillow` installés par défaut.

---

> Ces techniques viennent de CTF pédagogiques. Le cadre reste le même que pour Root-Me : uniquement sur les cibles d'entraînement prévues à cet effet.
