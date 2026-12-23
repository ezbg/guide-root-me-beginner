# 🏁 Guide débutant : marquer un maximum de points

Tu n'as jamais fait de CTF et tu veux bien figurer à un concours. Ce guide te prend par la main, de la préparation jusqu'au dernier quart d'heure de l'épreuve. Tout se fait sans IA (interdite pendant les concours) : tu t'appuies sur le kit installé par `install_tools.ps1`, le [`CHEATSHEET.md`](./CHEATSHEET.md) et les modèles de [`templates/`](./templates).

> **La vérité d'abord.** Aucun guide ne garantit de gagner : ça dépend du niveau des autres équipes. Mais dans un CTF étudiant, la plupart des points se jouent sur les épreuves faciles et moyennes, et beaucoup d'équipes en laissent traîner par manque de méthode. Un débutant organisé qui ramasse **tout** le facile finit souvent très haut. C'est ça, l'objectif de ce guide.

---

## 0. Comment on gagne un CTF (à lire en premier)

Un CTF, ce ne sont pas des notes, ce sont des **points**. Chaque épreuve résolue donne un flag (une chaîne du type `SHLK{...}`, `HACKDAY{...}`, `RM{...}`) à coller dans la plateforme. Trois principes :

1. **Les points faciles valent autant que ton temps le permet.** Une épreuve facile rapporte peu mais se résout en 5 minutes. Une épreuve dure rapporte beaucoup mais peut te bouffer 2 heures sans rien donner. En débutant, tu fais **toutes les faciles d'abord**.
2. **Tu ne dois pas tout résoudre.** Personne ne finit un CTF à 100 %. Résoudre la moitié des épreuves proprement bat largement s'acharner sur deux épreuves dures.
3. **La régularité bat le talent.** Avoir une routine (même check-list à chaque épreuve) te fait trouver des flags que des gens plus forts ratent parce qu'ils ont zappé une étape bête.

---

## 1. Avant le concours (la semaine d'avant)

Le jour J, tu ne dois rien installer ni rien découvrir. Prépare :

- [ ] **Lance `install_tools.ps1`** et vérifie que Kali (WSL) s'ouvre et que `rockyou.txt` est là (`ls /usr/share/wordlists`).
- [ ] **Entraîne-toi sur 2 ou 3 épreuves de chaque catégorie** sur [Root-Me](https://www.root-me.org/) ou en relisant un writeup de [ctf.thaysan.com](https://ctf.thaysan.com/). Le but n'est pas de tout savoir, c'est que les outils ne te soient pas étrangers sous stress.
- [ ] **Manipule les 3 templates une fois chacun** pour savoir où coller ton code. Si tu les découvres pendant l'épreuve, tu perds.
- [ ] **Repère ta catégorie forte.** Pour un débutant, c'est presque toujours **Stéganographie / fichiers** et **Web facile** : visuel, rapide, peu de prérequis. Tu commenceras par là.
- [ ] **Vérifie que tout marche hors-ligne** : rockyou, SecLists, CyberChef en version locale, les outils Kali. Un concours peut couper Internet.

---

## 2. Les 15 premières minutes du concours

Ne te jette pas sur la première épreuve. Fais ça, dans l'ordre :

1. **Lis le règlement et le format du flag.** Retiens-le : tu sauras reconnaître un flag quand tu le croiseras au milieu de données.
2. **Ouvre TOUTES les épreuves une par une** et note sur une feuille / un fichier : nom, catégorie, points, et une étiquette `FACILE / MOYEN / DUR` à l'instinct (peu de points = souvent facile).
3. **Classe-les** : tu attaques les FACILE d'abord, dans ta catégorie forte.
4. **Si vous êtes en équipe**, répartissez par catégorie et mettez les flags trouvés dans un fichier commun au fur et à mesure.

---

## 3. L'arbre de décision : « qu'est-ce qu'on m'a donné ? »

À chaque nouvelle épreuve, regarde ce que tu as en main et saute à la bonne section.

| Tu as... | Va voir |
|---|---|
| Un **fichier** (image, audio, archive, binaire, PDF) | §4 Fichiers / Stégano / Forensic |
| Une **URL / un site** | §5 Web |
| Un **`nc host port`** ou un service à interroger | §6 Service réseau / Prog |
| Un **hash** ou un fichier de mots de passe | §7 Hash |
| Un **texte chiffré / encodé** | §8 Crypto et encodage |
| Une **capture `.pcap`** | §9 Réseau |
| Juste un **nom, un pseudo, une photo** | §10 OSINT |

---

## 4. Fichiers, stégano, forensic (commence ici)

C'est la catégorie la plus rentable pour un débutant. **Même check-list à chaque fichier**, dans l'ordre, sans sauter d'étape (lance-la depuis Kali, dans le dossier du fichier) :

1. `file monfichier` : c'est quoi **vraiment** ? L'extension ment souvent.
2. `exiftool monfichier` : un flag ou un indice dans les métadonnées ? (très fréquent sur les images)
3. `strings -n 8 monfichier | less` : du texte lisible ? Cherche le format du flag avec `/` dans `less`. Ajoute `strings -e l` pour le texte Windows (UTF-16).
4. `binwalk monfichier` : des fichiers cachés dedans ? Si oui : `binwalk -e monfichier`.
5. `python3 templates/carve_appended.py monfichier` : des données **collées après la fin** du fichier, ou un polyglotte (PDF qui est aussi un ZIP). Classique et souvent raté.
6. Selon le type :
   - **Image PNG/BMP** : `zsteg monfichier.png`, et visuellement [AperiSolve](https://www.aperisolve.com/) ou Stegsolve (plans de bits).
   - **Image JPG / audio protégés** : `steghide extract -sf monfichier` (il demandera un mot de passe ; essaie vide, puis des mots de l'énoncé).
   - **Audio** : ouvre dans Audacity, passe en vue **spectrogramme**, un message peut y être dessiné.
   - **Archive protégée par mot de passe** : `fcrackzip -u -D -p /usr/share/wordlists/rockyou.txt fichier.zip` (ZIP) ou `pdfcrack -f fichier.pdf -w /usr/share/wordlists/rockyou.txt` (PDF).
   - **Dump mémoire** (`.dmp`, `.lime`, `.raw`) : voir le mémo, section Forensic (Volatility).

Si après ces étapes tu n'as rien, note l'épreuve « à revoir » et passe à la suivante. Ne t'acharne pas.

---

## 5. Web facile

La plupart des épreuves web « faciles » se résolvent sans rien casser, juste en **regardant au bon endroit**. Dans l'ordre :

1. **Code source de la page** (`Ctrl+U`) et **JavaScript** : des commentaires, une variable, un bout de flag y traînent souvent.
2. **`robots.txt`** (`http://site/robots.txt`) : il pointe parfois vers des pages ou fichiers « cachés ».
3. **Les en-têtes de réponse** : dans l'onglet Réseau (F12), ou dans Kali `curl -I http://site`. Un flag peut être dans un en-tête.
4. **Les cookies** : regarde-les (F12 → Application), parfois un rôle `user` à passer en `admin`, ou une valeur encodée en base64.
5. **Les champs cachés d'un formulaire** (`<input type="hidden">`) : ne leur fais jamais confiance, modifie-les avec Burp.
6. **Fichiers et dossiers cachés** : `ffuf -u http://site/FUZZ -w /usr/share/seclists/Discovery/Web-Content/common.txt -mc 200,301,403`.

Au-delà (injection SQL, inclusion de fichiers, etc.), tu passes en MOYEN : regarde le mémo et [PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings), mais garde ça pour quand tu as fini le facile.

---

## 6. Service réseau / programmation (`nc host port`)

Tu te connectes avec `nc host port` et le serveur te pose des questions, souvent **des centaines à la suite, chronométrées**. Impossible à la main : il faut un script.

1. Connecte-toi d'abord à la main (`nc host port`) pour **voir le format** : qu'est-ce qu'il demande, qu'est-ce qu'il affiche avant d'attendre ta réponse ?
2. Ouvre `templates/remote_solver.py`, copie-le dans le dossier de l'épreuve.
3. Adapte **deux choses** : la fonction `solve_one()` (comment calculer la réponse à partir de la question) et la variable `PROMPT` (ce que le serveur affiche avant d'attendre). Le reste (boucle, détection du flag) est déjà fait.
4. Lance : `python3 remote_solver.py host port`. Ajoute `DEBUG` à la fin pour voir tout le trafic si ça coince.

Le même squelette sert pour les oracles crypto (§8).

---

## 7. Hash et mots de passe

Tu as une chaîne qui ressemble à `5f4dcc3b5aa765d61d8327deb882cf99` :

1. **Identifie-la** : `nth -t 5f4dcc...` (name-that-hash) te dit le type probable.
2. **Cherche-la en ligne d'abord** : [hashes.com](https://hashes.com/en/decrypt/hash) a déjà cassé des millions de hashes. Gratuit, instantané. Fais toujours ça avant de lancer un calcul.
3. **Si rien**, casse-le avec rockyou :
   - `john --wordlist=/usr/share/wordlists/rockyou.txt hash.txt` (John devine le type tout seul)
   - ou `hashcat -m <type> hash.txt /usr/share/wordlists/rockyou.txt` (le mémo donne les codes `-m` courants).

---

## 8. Crypto et encodage

**D'abord distinguer encodage et chiffrement.** Un encodage (base64, hexadécimal, ROT13) se décode sans clé : c'est le cas le plus fréquent en facile.

1. Reconnais à l'œil : que des lettres/chiffres et parfois `=` à la fin → base64 ; que `0-9 a-f` → hexadécimal ; texte décalé → César/ROT.
2. Passe la chaîne dans **CyberChef** (icône "Magic" pour qu'il devine) ou [dCode](https://www.dcode.fr/) pour les chiffres classiques.
3. **Vrai chiffrement** (RSA, AES, XOR...) : tu passes en MOYEN/DUR.
   - RSA avec des clés faibles : `RsaCtfTool`.
   - Un service qui chiffre/signe à la demande : la faille est algorithmique (clé ou aléa réutilisé), lis la source, et automatise l'échange avec `templates/remote_solver.py`.

---

## 9. Capture réseau (`.pcap`)

1. Ouvre dans **Wireshark**.
2. **Statistiques → Conversations → onglet TCP** : repère le flux anormal (beaucoup de données, un port inhabituel).
3. Double-clic dessus → **Follow TCP Stream** pour lire l'échange en clair (identifiants, fichiers, flag).
4. Protocoles non chiffrés (HTTP, FTP, Telnet, DNS) : les données y sont lisibles directement. `File → Export Objects → HTTP` récupère les fichiers transférés.
5. En ligne de commande : `tshark` fait pareil et se script.

---

## 10. OSINT (nom, pseudo, photo)

1. Le **nom du fichier et ses métadonnées** (`exiftool`) donnent souvent GPS, date, appareil.
2. Un **pseudo** : cherche-le tel quel sur les moteurs et réseaux. Les gens réutilisent le même partout.
3. Une **photo** : recherche d'image inversée (Google Images, Yandex), et cherche les détails en arrière-plan (panneaux, enseignes, plaques).

Tout ça sans outil offensif, juste de la recherche méthodique.

---

## 11. Quand lâcher une épreuve

Le piège numéro un du débutant : s'acharner. Règle simple :

- **Minuteur de 20 à 30 minutes par épreuve.** Au bout, si tu n'as pas de piste concrète, tu notes où tu en es et tu **passes à la suivante**. Tu reviendras avec un œil neuf.
- Tu es bloqué = relis **l'énoncé et le titre**. Ils contiennent presque toujours l'indice (un mot, une référence, un format de fichier).
- Garde une liste des épreuves « presque » pour y revenir en fin de concours.

---

## 12. Erreurs classiques à ne pas faire

- Oublier de regarder le **format du flag** et passer à côté en le lisant dans des `strings`.
- Travailler sur le **fichier original** et le casser : fais toujours une copie dans `Workspace`.
- Lancer un **brute force** avant d'avoir cherché le hash en ligne.
- Tout faire sous **Windows** : les outils offensifs vivent dans Kali (WSL), pas dans PowerShell.
- **S'acharner** sur une épreuve dure pendant que trois faciles attendent.
- Ne pas **soumettre** un flag trouvé tout de suite (on oublie, on perd des points).

---

## 13. Ton parcours d'entraînement recommandé

Dans l'ordre, sur Root-Me, pour monter en puissance avant le concours :

1. **Bases Linux** (dans Kali) : `ls`, `cd`, `cat`, `grep`, `find`, droits. C'est ce qui bloque le plus de débutants.
2. **Stéganographie** et **Web Client** : rapides, visuels, bonne mise en confiance.
3. **Programmation** (Python) : te sert partout ensuite.
4. **Réseau**, puis **Web Serveur**.
5. **Cryptanalyse** et **App Script**.
6. **Forensic**, puis le reste quand tu es à l'aise.

Le `README.md` détaille les outils et concepts de chaque catégorie. Ce guide-ci, c'est la **méthode** ; le mémo, c'est l'**anti-sèche** ; les templates, c'est le **code prêt**. Les trois ensemble, bien connus à l'avance, c'est ce qui fait marquer des points le jour J.

Bonne chance. 🚩
