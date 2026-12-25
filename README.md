<div align="center">
  <picture><source media="(max-width: 600px)" srcset="assets/readme/banner-mobile.svg"><img src="assets/readme/banner.svg" alt="Guide Root-Me: Débuter en CTF sous Windows : méthode, outils et installation" width="100%"></picture>
</div>

<br>

<p align="center">
  <picture><img src="assets/readme/step-1.svg" alt="1. Télécharge, Code, puis Download ZIP" width="260"></picture>
  <picture><img src="assets/readme/step-2.svg" alt="2. Lance le script, Dans PowerShell" width="260"></picture>
  <picture><img src="assets/readme/step-3.svg" alt="3. Ouvre Workspace, Tout est rangé dedans" width="260"></picture>
</p>

<p align="center">
  <picture><img src="assets/readme/preview.svg" alt="Aperçu animé: Guide Root-Me" width="440"></picture>
</p>

## Par où commencer

| Fichier | Pour quoi faire |
| --- | --- |
| [**Guide débutant**](GUIDE-DEBUTANT.md) | La méthode pas à pas, à lire en premier |
| [**Mémo**](CHEATSHEET.md) | Les commandes à garder sous la main pendant une épreuve |
| [**Modèles**](templates/README.md) | Des scripts Python prêts à adapter |
| **Cette page** | Installer les outils et choisir le bon par catégorie |

## Installation

1. Télécharge le dépôt avec **Code > Download ZIP** et décompresse le.
2. Ouvre PowerShell dans le dossier et lance :

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\install_tools.ps1
```

3. Si le script demande de redémarrer, redémarre le PC puis relance le.

## Bon à savoir

- **Le script se relance sans risque** : il ne refait que ce qui manque.
- **Range tes fichiers dans `Workspace`.** Le dossier `Categories` est effacé et reconstruit à chaque lancement.
- Le journal est dans `%USERPROFILE%\RootMe-Tools\install.log`.
- Attaque seulement des machines prévues pour ça, comme celles de [Root-Me](https://www.root-me.org/).

<details>
<summary><b>Options, dossiers et détails de l’installation</b></summary>
<br>

1. Télécharge le dépôt (bouton **Code**, puis **Download ZIP**) et décompresse le. `install_tools.ps1` seul suffit pour les outils, mais le guide, le mémo et les modèles de `templates/` ne seront alors pas copiés dans `Workspace`.
2. Ouvre PowerShell dans le dossier du fichier et lance :
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass -Force
   .\install_tools.ps1
   ```
   (un clic droit puis "Exécuter avec PowerShell" fonctionne aussi, le script se relance tout seul en administrateur.)
3. Si le script demande de redémarrer (installation de WSL), redémarre le PC puis relance le script.

**Options lourdes ou spécialisées** (désactivées par défaut, plus besoin de modifier le fichier) :

```powershell
.\install_tools.ps1 -Sage       # SageMath dans Kali (~2 Go, crypto avancée)
.\install_tools.ps1 -AI         # PyTorch CPU + Transformers (~1,5 Go, challenges IA)
.\install_tools.ps1 -Hardware   # Arduino IDE (ESP32, Arduino, I2C)
.\install_tools.ps1 -All        # les trois
```

Les options sont conservées quand le script se relance en administrateur. Un journal complet est écrit dans `%USERPROFILE%\RootMe-Tools\install.log`, pratique pour comprendre un échec.

**Le script est rejouable à volonté** : il détecte ce qui est déjà installé et ne refait que ce qui manque. Un téléchargement ou une extraction coupés en route sont refaits au passage suivant.

> ⚠️ Le dossier `Categories` est **effacé et reconstruit à chaque lancement** : il ne contient que des raccourcis. Range tes fichiers dans `Workspace`, jamais dedans.

**Vérification des téléchargements :** tout passe en HTTPS. Pour les versions publiées sur GitHub (Ghidra, Cutter, GDRE Tools, dnSpyEx, CyberChef, Autopsy), le script compare le SHA-256 du fichier avec celui que GitHub annonce, et le signale quand il n'y en a pas. Rien n'est publié pour Stegsolve ni pour les archives de dépôts (PayloadsAllTheThings, BeEF...) : elles ne sont pas vérifiées.

> 📄 Vois aussi [`CHEATSHEET.md`](./CHEATSHEET.md) : un mémo par catégorie bâti sur des writeups de CTF étudiants récents (Shutlock 2026, HackDay 2026), et le dossier [`templates/`](./templates) avec trois scripts prêts à adapter (service `nc` chronométré, carving de fichiers collés, brute force d'un hash court). Ils sont copiés dans `RootMe-Tools\Workspace\templates` à l'installation.

**Ce qu'il met en place :**
*   Programmes Windows via `winget` : Git, Python 3, Java, VS Code, 7-Zip, Audacity, ExifTool, Wireshark, Nmap, Burp Suite CE, x64dbg, VirtualBox.
*   HxD n'est pas installé automatiquement (le serveur de téléchargement est instable) : le script crée un fichier `.txt` avec le lien dans les dossiers Stéganographie et Forensic, et le raccourci apparaît dès que tu l'as installé à la main puis relancé le script.
*   Téléchargements GitHub : Ghidra, Cutter, GDRE Tools (jeux Godot), dnSpyEx (.NET et Unity), Autopsy, Stegsolve, CyberChef (version hors ligne), PayloadsAllTheThings, RsaCtfTool, PEASS-ng, Volatility 3, BeEF.
*   Kali Linux sous WSL 2 avec tous les outils Linux (steghide, binwalk, gobuster, feroxbuster, ffuf, nuclei, nikto, whatweb, john, hashcat, name-that-hash, hashid, gdb avec pwndbg, radare2, ropper, sqlmap, sleuthkit, impacket, Metasploit, wordlists dont `rockyou.txt`, SecLists, pwntools...).
*   Outils vus dans les CTF récents, ajoutés aux dossiers correspondants : `sippts` (VoIP/SIP), `mosquitto-clients` (MQTT), `fcrackzip` et `pdfcrack` (archives protégées), `impacket-secretsdump` (ruches Windows).
*   Bibliothèques Python : requests, pwntools, beautifulsoup4, scapy, sqlmap, pycryptodome, sympy, pillow.
*   Un dossier `RootMe-Tools\Categories` avec un sous-dossier par catégorie et des raccourcis prêts à l'emploi, plus un dossier `Workspace` où déposer les fichiers des épreuves.

> ⚠️ **Smart App Control** (Windows 11) bloque les installeurs non signés comme ExifTool ou x64dbg, et il n'existe aucune exclusion possible. Le script te prévient s'il est actif. Pour continuer, désactive-le dans Sécurité Windows (Contrôle des applications et du navigateur, paramètres de Smart App Control), relance le script, puis réactive-le si ta version de Windows le permet.

> ⚠️ Le dossier `Tools` est exclu de Windows Defender, car des outils comme PEASS-ng ou BeEF sont détectés comme malveillants. Le dossier `Workspace` n'est volontairement **pas** exclu : n'ouvre jamais un fichier d'épreuve douteux directement sur ta machine si tu n'es pas sûr de toi, utilise plutôt WSL ou une VM. Pour retirer l'exclusion : `Remove-MpPreference -ExclusionPath "$env:USERPROFILE\RootMe-Tools\Tools"` dans un PowerShell administrateur.

</details>

## Outils par catégorie

De la plus accessible à la plus avancée. Clique pour ouvrir.

<details>
<summary><b>Le prérequis absolu pour Windows</b></summary>
<br>

La majorité des outils de hacking sont pensés pour Linux. Sous Windows, tu as besoin de l'un de ces environnements :
*   **[WSL 2 (Windows Subsystem for Linux)](https://learn.microsoft.com/fr-fr/windows/wsl/install)** avec Kali Linux ou Ubuntu. *Recommandé : léger, s'intègre bien à Windows. C'est ce que configure le script.*
*   *Ou* **une machine virtuelle** via [VirtualBox](https://www.virtualbox.org/) avec l'ISO de [Kali Linux](https://www.kali.org/get-kali/#kali-virtual-machines).

</details>

<details>
<summary><b>Ordre conseillé pour débuter</b></summary>
<br>

1. **Bases de Linux** dans WSL (`ls`, `cd`, `cat`, `grep`, `find`, droits des fichiers). C'est ce qui bloque le plus de débutants.
2. **Stéganographie** et **Web Client** : rapides, très visuels, bonne mise en confiance.
3. **Programmation** : Python te servira dans presque toutes les catégories suivantes.
4. **Réseau**, puis **Web Serveur**.
5. **Cryptanalyse** et **App Script**.
6. **Forensic**, puis **Cracking**, **App Système** et **Réaliste** quand tu es à l'aise avec l'assembleur et la mémoire.

</details>

<details>
<summary><b>1. Stéganographie (24 épreuves) · accessible</b></summary>
<br>

*Trouver des données cachées. L'art de la dissimulation, idéal pour se familiariser avec la fouille de fichiers.*

*   **Outils :**
    *   **[ExifTool](https://exiftool.org/) :** première étape obligatoire. Lit les métadonnées (texte caché) d'une image ou d'un fichier.
    *   **[HxD](https://mh-nexus.de/en/hxd/) :** éditeur hexadécimal pour vérifier les magic bytes et repérer des données ajoutées en fin de fichier.
    *   **[Stegsolve](http://www.caesum.com/handbook/Stegsolve.jar) :** outil visuel Java pour observer les différents plans de couleurs (bit de poids faible).
    *   **[Steghide](https://steghide.sourceforge.net/) :** extrait des données cachées *protégées par un mot de passe* dans des JPEG ou de l'audio.
    *   **[Zsteg](https://github.com/zed-0xff/zsteg) :** extrait automatiquement les données LSB des fichiers PNG/BMP.
    *   **[Audacity](https://www.audacityteam.org/) :** pour l'audio, passe en vue spectrogramme pour révéler une image ou du texte caché dans les fréquences.
*   **Concepts à maîtriser :** métadonnées (EXIF), LSB (Least Significant Bit), analyse de spectre audio, magic bytes (en-têtes de fichiers).

</details>

<details>
<summary><b>2. Web Client (42 épreuves) · accessible à intermédiaire</b></summary>
<br>

*Attaquer l'utilisateur via son navigateur. Très visuel et très demandé en Bug Bounty.*

*   **Outils :**
    *   **Console de développement (F12) :** l'outil principal. Inspecteur d'éléments pour modifier le HTML, console JS, onglet Network.
    *   **[BeEF](https://beefproject.com/) :** framework d'exploitation de navigateurs, pour tester les XSS.
    *   **[Webhook.site](https://webhook.site/) :** te donne une URL qui affiche les requêtes reçues, pour récupérer un cookie ou confirmer une XSS aveugle (Blind XSS). XSS Hunter, souvent cité, est annoncé comme abandonné depuis février 2023.
*   **Concepts à maîtriser :** failles XSS (Reflected, Stored, DOM), CSRF (Cross-Site Request Forgery), contournement des CSP (Content Security Policy), requêtes CORS.

</details>

<details>
<summary><b>3. Programmation (29 épreuves) · intermédiaire</b></summary>
<br>

*Indispensable pour automatiser les tâches répétitives des autres épreuves.*

*   **Outils / langages :**
    *   **[Python 3](https://www.python.org/downloads/) :** le langage roi du hacking.
    *   **[VS Code](https://code.visualstudio.com/) :** éditeur pour écrire tes scripts.
    *   **Bibliothèques Python :** `requests` (web), `pwntools` / `socket` (réseau), `BeautifulSoup` (parsing HTML), `pycryptodome` (crypto).
    *   **[CyberChef](https://gchq.github.io/CyberChef/) :** pour tester rapidement une chaîne de conversions avant de la coder.
*   **Concepts à maîtriser :** manipulation de chaînes (Base64, hexadécimal), boucles rapides, lecture de flux réseau (sockets), limites de temps des épreuves (le script doit répondre vite).

</details>

<details>
<summary><b>4. Réseau (35 épreuves) · intermédiaire</b></summary>
<br>

*Comprendre comment les machines discutent entre elles et intercepter leurs communications.*

*   **Outils :**
    *   **[Wireshark](https://www.wireshark.org/) :** analyseur visuel de captures de paquets `.pcap`.
    *   **[Nmap](https://nmap.org/) :** scanner de ports pour découvrir les services actifs.
    *   **Netcat (`nc`) :** le couteau suisse TCP/UDP (indispensable pour les reverse shells).
    *   **Scapy (Python) :** bibliothèque pour forger des paquets réseau personnalisés de A à Z.
*   **Concepts à maîtriser :** modèle OSI, poignée de main TCP (handshake), requêtes ARP/DNS, protocoles non chiffrés (Telnet, FTP, HTTP).

</details>

<details>
<summary><b>5. Web Serveur (97 épreuves) · intermédiaire à avancé</b></summary>
<br>

*Le cœur du métier. Comprendre comment attaquer l'infrastructure back-end et les bases de données.*

*   **Outils :**
    *   **[Burp Suite Community](https://portswigger.net/burp/communitydownload) :** le proxy indispensable pour intercepter, stopper et modifier les requêtes HTTP.
    *   **[Gobuster](https://github.com/OJ/gobuster) / [ffuf](https://github.com/ffuf/ffuf) :** découvrent les fichiers et dossiers cachés d'un serveur (fuzzing). Wordlists dans [SecLists](https://github.com/danielmiessler/SecLists).
    *   **[SQLmap](https://sqlmap.org/) :** exploitation automatisée des failles SQL (à utiliser une fois la faille comprise).
*   **Concepts à maîtriser :** injection SQL (SQLi), LFI/RFI (inclusion de fichiers locaux/distants), SSRF, injection de commandes, upload de fichiers malveillants.
*   **Ressource vitale :** [PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings) (la bible des payloads).

</details>

<details>
<summary><b>6. Cryptanalyse (75 épreuves) · intermédiaire à avancé</b></summary>
<br>

*Casser des algorithmes de chiffrement et retrouver des mots de passe.*

*   **Outils :**
    *   **[dCode.fr](https://www.dcode.fr/) :** en ligne, pour identifier et résoudre les chiffres historiques (César, Vigenère) et mathématiques.
    *   **[CyberChef](https://gchq.github.io/CyberChef/) :** le couteau suisse pour enchaîner les conversions (Base64, Hex, XOR...).
    *   **[RsaCtfTool](https://github.com/RsaCtfTool/RsaCtfTool) :** script Python pour attaquer des clés RSA mal générées ou faibles.
    *   **[Hashcat](https://hashcat.net/hashcat/) / [John the Ripper](https://www.openwall.com/john/) :** craquent des condensats (hashes) avec la célèbre wordlist `rockyou.txt` (dans `/usr/share/wordlists/` sous Kali).
    *   **[SageMath](https://www.sagemath.org/) :** pour les épreuves RSA et courbes elliptiques avancées (installation optionnelle, lourde).
*   **Concepts à maîtriser :** chiffrement asymétrique (RSA), symétrique (AES ECB vs CBC), opérations XOR, fonctions de hachage (MD5, SHA).

</details>

<details>
<summary><b>7. App Script (33 épreuves) · intermédiaire à avancé</b></summary>
<br>

*L'art de l'escalade de privilèges (PrivEsc) via des erreurs de configuration système.*

*   **Outils :**
    *   **Terminal Linux (Bash) :** maîtrise `find`, `grep`, `sudo -l`, `cat /etc/passwd`.
    *   **[PEASS-ng (LinPEAS / WinPEAS)](https://github.com/peass-ng/PEASS-ng) :** scripts automatisés qui listent les failles de configuration d'une machine.
*   **Concepts à maîtriser :** droits SUID/SGID, variables d'environnement, tâches planifiées (cron), PATH hijacking.
*   **Ressource vitale :** [GTFOBins](https://gtfobins.org/) (pour exploiter des binaires système mal configurés).

</details>

<details>
<summary><b>8. Forensic (48 épreuves) · avancé</b></summary>
<br>

*Investigation numérique : analyser des traces mémoire, des disques durs ou des fichiers corrompus.*

*   **Outils :**
    *   **`strings` (commande Linux) :** la base absolue. Extrait tout le texte lisible d'un fichier binaire.
    *   **[HxD](https://mh-nexus.de/en/hxd/) :** pour inspecter et réparer des en-têtes de fichiers corrompus.
    *   **[Binwalk](https://github.com/ReFirmLabs/binwalk) / Foremost :** extraient des fichiers (archives, images, firmware) cachés à l'intérieur d'autres fichiers.
    *   **[Autopsy](https://www.autopsy.com/download/) :** interface graphique pour l'analyse forensique de systèmes de fichiers (disques durs).
    *   **[Volatility 3](https://github.com/volatilityfoundation/volatility3) :** framework pour analyser les dumps de mémoire vive (RAM) et retrouver processus, mots de passe ou malwares.
*   **Concepts à maîtriser :** architecture des systèmes de fichiers, gestion de la mémoire vive (RAM), récupération de données supprimées, analyse de malwares.

</details>

<details>
<summary><b>9. Cracking (70 épreuves) · avancé à extrême</b></summary>
<br>

*Comprendre les langages compilés et faire de la rétro-ingénierie (reverse engineering).*

*   **Outils :**
    *   **`strace` / `ltrace` :** sous Linux, observent les appels système et les fonctions appelées par un programme en temps réel.
    *   **[Ghidra](https://github.com/NationalSecurityAgency/ghidra) :** décompilateur de la NSA (transforme l'assembleur en pseudo-code C lisible).
    *   **[Cutter](https://cutter.re/) / [Radare2](https://rada.re/) :** alternatives gratuites et open source à IDA. Cutter est une interface graphique basée sur Rizin (un fork de Radare2), Radare2 s'utilise en ligne de commande.
    *   **[x64dbg](https://x64dbg.com/) :** débogueur Windows de référence.
    *   **[IDA Free](https://hex-rays.com/ida-free/) :** standard de l'industrie pour le désassemblage interactif (compte Hex-Rays gratuit requis).
*   **Concepts à maîtriser :** langage assembleur (x86/x64), registres CPU, sauts conditionnels (JMP, JE, JNE), patching de binaires.

</details>

<details>
<summary><b>10. App Système (93 épreuves) · extrême</b></summary>
<br>

*Trouver et exploiter des failles de programmation (souvent C/C++) directement dans la mémoire de l'ordinateur.*

*   **Outils :**
    *   **[GDB](https://www.gnu.org/software/gdb/) avec [pwndbg](https://github.com/pwndbg/pwndbg) :** le débogueur Linux. pwndbg (ou [GEF](https://github.com/hugsy/gef)) est obligatoire pour avoir une vue claire de la mémoire et des registres. Le script installe pwndbg.
    *   **[Pwntools](https://github.com/Gallopsled/pwntools) (Python) :** indispensable pour crafter le payload avec précision et interagir avec le binaire. À utiliser dans WSL plutôt que sous Windows.
*   **Concepts à maîtriser :** buffer overflow (BoF), ROP (Return Oriented Programming), format string, contournement des protections mémoire (ASLR, NX bit, canary).

</details>

<details>
<summary><b>Bonus : IA (catégorie récente des CTF français) · intermédiaire à avancé</b></summary>
<br>

*Apparue dans Shutlock 2026 et d'autres CTF étudiants : on attaque un modèle ou un service d'IA, pas une catégorie Root-Me mais de plus en plus fréquente.*

*   **Outils / bibliothèques :** `torch`, `transformers` (option `-AI` du script), plus `numpy`, `scikit-learn` et `pillow` installés par défaut.
*   **Concepts à maîtriser :**
    *   **Modèle fourni** (`.pkl`, `.pt`) : le charger et s'en servir comme prévu. Un classifieur appliqué tuile par tuile sur une image peut décoder un message binaire caché. ⚠️ Un `.pkl` ou un `.pt` peut exécuter du code dès son chargement : ouvre le dans WSL ou une VM, jamais directement sous Windows, et avec `torch.load(..., weights_only=True)` quand c'est possible.
    *   **Injection de prompt** : contourner la consigne d'un chatbot ou d'un système RAG avec une entrée qui redéfinit son contexte.
*   **Writeups :** [Virtuose](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/ia/virtuose), [L'IArchiviste](https://ctf.thaysan.com/ctf-and-writeups/2026-or-shutlock/ia/liarchiviste).

</details>

<details>
<summary><b>11. Réaliste (62 épreuves) · extrême</b></summary>
<br>

*Le boss final. Tu es confronté à des architectures complètes et des scénarios réels.*

*   **Outils :**
    *   Ici, c'est l'examen final : tu combines tout ton arsenal précédent.
    *   **[Metasploit](https://www.metasploit.com/) :** utile pour exploiter rapidement des failles très connues.
    *   **[Searchsploit](https://www.exploit-db.com/searchsploit) :** cherche des exploits publics hors ligne en ligne de commande.
*   **Concepts à maîtriser (méthodologie complète) :**
    1. Reconnaissance et énumération.
    2. Accès initial (foothold, souvent via le Web).
    3. Élévation de privilèges (PrivEsc, App Script).
    4. Découverte du réseau interne (pivoting).

</details>

<details>
<summary><b>Ressources pour aller plus loin</b></summary>
<br>

*   **[awesome-ctf](https://github.com/apsdehal/awesome-ctf) :** liste de référence par catégorie, avec outils, writeups et plateformes d'entraînement.
*   **[ctf-katana](https://github.com/JohnHammond/ctf-katana) :** aide-mémoire de commandes par catégorie, pratique pendant une épreuve.
*   **[ctf.thaysan.com](https://ctf.thaysan.com/) :** writeups de CTF étudiants français récents (CyberNight, Shutlock, HackDay), classés par année et catégorie. La source du [`CHEATSHEET.md`](./CHEATSHEET.md).
*   **[zardus/ctf-tools](https://github.com/zardus/ctf-tools) :** installeur d'outils pour Linux (à utiliser dans WSL ou une VM, pas sous Windows directement). Assez ancien, certains outils peuvent échouer.

Vérifie toujours la date des derniers commits d'un dépôt avant de t'y fier.

</details>

---

<div align="center">
  <sub>Un bug ou une idée ? <a href="https://github.com/ezbg/guide-root-me-beginner/issues">Ouvre une issue</a>.</sub>
</div>
