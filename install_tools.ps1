# ==========================================================
#  Root-Me tools: install (skips what is already installed)
#  + one folder per category with subfolders & shortcuts
#
#  Run from a PowerShell window:
#    Set-ExecutionPolicy -Scope Process Bypass -Force
#    .\install_tools.ps1
#
#  You can run it as many times as you want: everything that is
#  already installed is detected and skipped.
#
#  Optional heavy/specialized extras (no need to edit the file):
#    .\install_tools.ps1 -Sage        # SageMath in Kali (~2 GB, advanced crypto)
#    .\install_tools.ps1 -AI          # PyTorch CPU + Transformers (~1.5 GB)
#    .\install_tools.ps1 -Hardware    # Arduino IDE (ESP32 / Arduino / I2C)
#    .\install_tools.ps1 -All         # all three
#  A full log is written to %USERPROFILE%\RootMe-Tools\install.log
# ==========================================================
[CmdletBinding()]
param(
    [switch]$Sage,
    [switch]$AI,
    [switch]$Hardware,
    [switch]$All
)

# Options (the switches above; you can still force them to $true here)
$InstallSage     = $Sage.IsPresent -or $All.IsPresent       # SageMath in Kali (~2 GB, advanced crypto)
$InstallAI       = $AI.IsPresent -or $All.IsPresent         # PyTorch CPU + Transformers (~1.5 GB, AI/Vision challenges)
$InstallHardware = $Hardware.IsPresent -or $All.IsPresent   # Arduino IDE (ESP32 / Arduino / I2C challenges)

# Repair a broken PATH (system folders missing) for this session
foreach ($p in "$env:windir", "$env:windir\System32", "$env:windir\System32\Wbem", "$env:windir\System32\WindowsPowerShell\v1.0") {
    if (($env:Path -split ";") -notcontains $p) { $env:Path = "$env:Path;$p" }
}

# Relaunch as administrator if needed (WSL / VirtualBox / MSI installs)
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    # Forward the switches to the elevated instance, otherwise -Sage/-AI/... would be lost
    $fwd = ($PSBoundParameters.Keys | Where-Object { $PSBoundParameters[$_] -is [switch] -and $PSBoundParameters[$_].IsPresent } | ForEach-Object { "-$_" }) -join ' '
    Start-Process "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe" -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`" $fwd"
    exit
}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = "SilentlyContinue"   # the progress bar makes downloads much slower
    $Dossier = "$env:USERPROFILE\RootMe-Tools"
    $Tools   = "$Dossier\Tools"           # downloaded tools go here
    $Work    = "$Dossier\Workspace"        # drop challenge files here
    $Racine  = "$Dossier\Categories"       # category folders with shortcuts
    New-Item -ItemType Directory -Force -Path $Dossier, $Tools, $Work | Out-Null
    # Modeles de scripts (remote_solver, carve_appended, hash_bruteforce), livres avec le depot
    $tplSrc = Join-Path $PSScriptRoot 'templates'
    if (Test-Path $tplSrc) {
        # File by file: copying the folder over an existing one nested it (templates\templates) on the second run.
        # A template already there is kept, you may have edited it.
        $tplDst = Join-Path $Work 'templates'
        New-Item -ItemType Directory -Force -Path $tplDst | Out-Null
        foreach ($f in (Get-ChildItem $tplSrc -File)) {
            if (-not (Test-Path (Join-Path $tplDst $f.Name))) { Copy-Item $f.FullName $tplDst -ErrorAction SilentlyContinue }
        }
    }
    # Guide debutant + memo + README, copies dans Workspace pour lecture hors-ligne
    foreach ($md in 'GUIDE-DEBUTANT.md', 'CHEATSHEET.md', 'README.md') {
        $src = Join-Path $PSScriptRoot $md
        if (Test-Path $src) { Copy-Item $src (Join-Path $Work $md) -Force -ErrorAction SilentlyContinue }
    }
    try { Start-Transcript -Path "$Dossier\install.log" -Append | Out-Null } catch {}
    # Categories only holds shortcuts/links/.txt notes, never your tools or challenge files,
    # so it is safe to wipe and rebuild it fresh every run - this is what prevents old
    # shortcuts (from a previous version of this script) from piling up next to new ones.
    if (Test-Path $Racine) { Remove-Item $Racine -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Force -Path $Racine | Out-Null
    Set-Location $Dossier

    # Only the Tools folder is excluded (PEASS, BeEF... are flagged as malware by Defender).
    # Workspace is NOT excluded: challenge files stay scanned.
    Write-Host "[configuration] Adding Windows Defender exclusion for the Tools folder..." -ForegroundColor Cyan
    Add-MpPreference -ExclusionPath $Tools -ErrorAction SilentlyContinue

    # Smart App Control (SAC) blocks unsigned installers (ExifTool, x64dbg, Cutter...).
    # It has no exclusion list, only On / Evaluation / Off, so the script only warns.
    # 0 = off, 1 = on (blocks), 2 = evaluation (does not block)
    $sacOn = $false
    $sacWasOn = $false
    try {
        $sac = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -ErrorAction Stop).VerifiedAndReputablePolicyState
        if ($sac -eq 1) { $sacOn = $true }
    } catch {}
    if ($sacOn) {
        Write-Host "[warning] Smart App Control is ON: unsigned installers will be blocked." -ForegroundColor Yellow
        Write-Host "          There is no exclusion for it. To let the script finish, open Windows Security," -ForegroundColor Yellow
        Write-Host "          App and browser control, Smart App Control settings, choose Off, then run the script again." -ForegroundColor Yellow
        Write-Host "          You can turn it back on afterwards on an up to date Windows 11." -ForegroundColor Yellow
        $sacWasOn = $true
        Start-Process "windowsdefender://appbrowser" -ErrorAction SilentlyContinue
        Read-Host "Turn Smart App Control Off in the window that just opened, then press Enter here to continue (Enter alone continues with it on)"
        try {
            $sac = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -ErrorAction Stop).VerifiedAndReputablePolicyState
            $sacOn = ($sac -eq 1)
        } catch {}
        if (-not $sacOn) { Write-Host "[ok] Smart App Control is no longer blocking." -ForegroundColor Green }
    }

    $wslExe = "$env:windir\System32\wsl.exe"
    $psExe  = "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
    $ok = @(); $deja = @(); $echec = @()
    $startMenus = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs")
    $racinesExe = @("$env:LOCALAPPDATA\Microsoft\WinGet\Links", "$env:ProgramFiles", "${env:ProgramFiles(x86)}", "$env:LOCALAPPDATA\Microsoft\WinGet\Packages", "$env:LOCALAPPDATA\Programs", $Dossier)

    # ---------- Helpers ----------
    # True only if the download really finished: an error page or a file cut halfway used to count as a success
    function Get-File($url, $out) {
        Remove-Item $out -Force -ErrorAction SilentlyContinue
        try {
            Invoke-WebRequest $url -OutFile $out -UseBasicParsing -ErrorAction Stop
            if ((Test-Path $out) -and ((Get-Item $out).Length -gt 1000)) { return $true }
        } catch {}
        Remove-Item $out -Force -ErrorAction SilentlyContinue
        curl.exe -fL --retry 3 --ssl-no-revoke -sS -o $out $url 2>$null
        if ($LASTEXITCODE -eq 0 -and (Test-Path $out) -and ((Get-Item $out).Length -gt 1000)) { return $true }
        Remove-Item $out -Force -ErrorAction SilentlyContinue
        return $false
    }
    # Compares a release file with the SHA-256 published by the GitHub API (missing on old releases: nothing to compare)
    function Test-Digest($file, $asset) {
        if ("$($asset.digest)" -notlike "sha256:*") {
            Write-Host "            no SHA-256 published for $($asset.name), not verified" -ForegroundColor DarkGray
            return $true
        }
        if ((Get-FileHash $file -Algorithm SHA256).Hash -eq $asset.digest.Substring(7)) { return $true }
        Write-Host "            WRONG SHA-256 for $($asset.name): file deleted" -ForegroundColor Red
        Remove-Item $file -Force -ErrorAction SilentlyContinue
        return $false
    }
    # Unzips next to the final folder, then renames: a run stopped halfway never leaves a folder that looks installed
    function Expand-Zip($zip, $dest, [switch]$SkipTopFolder) {
        $tmp = "$Tools\_tmp"
        try {
            if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction Stop }
            $null = Expand-Archive $zip -DestinationPath $tmp -Force -ErrorAction Stop     # it can emit objects, which would make the result always true
            $from = $tmp
            if ($SkipTopFolder) { $from = (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName }
            if (Test-Path $dest) { Remove-Item $dest -Recurse -Force -ErrorAction Stop }
            Move-Item $from $dest -ErrorAction Stop
            return $true
        } catch {
            Write-Host "            $($_.Exception.Message)" -ForegroundColor Red
            return $false
        } finally {
            Remove-Item $tmp, $zip -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    function Get-Json($url) {
        try { return Invoke-RestMethod $url -UseBasicParsing -ErrorAction Stop } catch {}
        try { return (((curl.exe -sSL --ssl-no-revoke $url 2>$null) -join "`n") | ConvertFrom-Json) } catch { return $null }
    }
    # Name of the installed WSL distro (Kali preferred), or $null
    function Get-Distro {
        $l = & $wslExe -l -q 2>$null
        $names = @($l | ForEach-Object { ($_ -replace "`0", "").Trim() } | Where-Object { $_ -match '^[A-Za-z0-9._-]+$' -and $_ -notlike "docker-desktop*" })
        $k = $names | Where-Object { $_ -like "kali*" } | Select-Object -First 1
        if ($k) { return $k }
        return ($names | Select-Object -First 1)
    }
    # Kali already installed but WSL not usable yet (reboot pending): "wsl -l" returns nothing in that case
    function Test-KaliPackage {
        $reg = Get-ChildItem "HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss" -ErrorAction SilentlyContinue |
            ForEach-Object { (Get-ItemProperty $_.PSPath).DistributionName } | Where-Object { $_ -like "kali*" }
        if ($reg) { return $true }
        if (Get-AppxPackage -Name "*Kali*" -ErrorAction SilentlyContinue) { return $true }
        return $false
    }
    # Full path of a REAL python.exe, or $null.
    # "python" alone is often the Microsoft Store stub (prints "Python est introuvable"),
    # so we try the "py" launcher first and check that the interpreter really runs.
    function Find-Python {
        $cands = @()
        if (Get-Command py -ErrorAction SilentlyContinue) {
            $r = & py -3 -c "import sys;print(sys.executable)" 2>$null
            if ($LASTEXITCODE -eq 0 -and $r) { $cands += ($r | Select-Object -First 1).Trim() }
        }
        $cands += @(Get-ChildItem "$env:LOCALAPPDATA\Programs\Python", "$env:ProgramFiles\Python*" -Filter python.exe -Recurse -Depth 1 -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        $g = Get-Command python -ErrorAction SilentlyContinue
        if ($g -and $g.Source -notlike "*\WindowsApps\*") { $cands += $g.Source }
        foreach ($c in $cands) {
            if ($c -and (Test-Path $c)) {
                & $c -c "import sys" 2>$null
                if ($LASTEXITCODE -eq 0) { return $c }
            }
        }
        return $null
    }
    # Is a program with this display name registered in Windows (Apps and features)?
    function Test-Uninstall($motif) {
        foreach ($k in "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*") {
            $f = Get-ItemProperty $k -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like $motif } | Select-Object -First 1
            if ($f) { return $true }
        }
        return $false
    }
    # Full path of $Marker in $Dir or up to 3 folder levels below it, else $null
    function Find-Marker($Dir, $Marker) {
        if (-not (Test-Path $Dir)) { return $null }
        $level = @($Dir)
        for ($i = 0; $i -lt 4; $i++) {
            foreach ($d in $level) {
                $c = Join-Path $d $Marker
                if (Test-Path $c) { return $c }
            }
            $level = @($level | ForEach-Object { Get-ChildItem $_ -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName } })
            if (-not $level) { break }
        }
        return $null
    }
    # Is a Start Menu shortcut matching this pattern present?
    function Test-StartMenu($motif) {
        foreach ($m in $startMenus) {
            $f = Get-ChildItem $m -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -like $motif } | Select-Object -First 1
            if ($f) { return $true }
        }
        return $false
    }
    # Download the first release asset of a GitHub repo that matches a pattern, unzip it into $Dest.
    # Skipped if $Marker (a file name) already exists somewhere under $Dest.
    function Install-GitHubZip($Nom, $Repo, $Pattern, $Dest, $Marker) {
        $found = Find-Marker $Dest $Marker
        if ($found) {
            Write-Host "[already installed] $Nom ($found)" -ForegroundColor Yellow; $script:deja += $Nom; return
        }
        Write-Host "[installing] $Nom (GitHub)... ($Marker not found under $Dest)" -ForegroundColor Cyan
        $rel = Get-Json "https://api.github.com/repos/$Repo/releases/latest"
        $asset = $rel.assets | Where-Object { $_.name -like $Pattern } | Select-Object -First 1
        $zip = "$Tools\$Nom.zip"
        if ($asset -and (Get-File $asset.browser_download_url $zip) -and (Test-Digest $zip $asset) -and
            (Expand-Zip $zip $Dest) -and (Find-Marker $Dest $Marker)) { $script:ok += $Nom }
        else { $script:echec += $Nom }
    }

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget not found. Install 'App Installer' from the Microsoft Store."
    }

    # ---------- 1. winget programs ----------
    # Ids = several ids are tried in order until one works (winget ids sometimes change)
    $apps = @(
        @{ Nom = "Git";           Ids = @("Git.Git");                          Cmd = "git" },
        @{ Nom = "Python 3";      Ids = @("Python.Python.3.12");               Cmd = "py" },
        @{ Nom = "Java";          Ids = @("Microsoft.OpenJDK.21");             Cmd = "java" },
        @{ Nom = "VS Code";       Ids = @("Microsoft.VisualStudioCode");       Cmd = "code" },
        @{ Nom = "7-Zip";         Ids = @("7zip.7zip");                        Cmd = "" },
        @{ Nom = "Audacity";      Ids = @("Audacity.Audacity");                Cmd = "" },
        @{ Nom = "ExifTool";      Ids = @("OliverBetz.ExifTool");              Cmd = "exiftool" },
        @{ Nom = "Wireshark";     Ids = @("WiresharkFoundation.Wireshark");    Cmd = "" },
        @{ Nom = "Nmap";          Ids = @("Insecure.Nmap");                    Cmd = "nmap" },
        @{ Nom = "Burp Suite CE"; Ids = @("PortSwigger.BurpSuite.Community");  Cmd = "" },
        @{ Nom = "x64dbg";        Ids = @("x64dbg.x64dbg");                    Cmd = "" },
        @{ Nom = "VirtualBox";    Ids = @("Oracle.VirtualBox");                Cmd = "" }
    )
    if ($InstallHardware) {
        $apps += @{ Nom = "Arduino IDE"; Ids = @("ArduinoSA.IDE.stable"); Cmd = "" }
    }
    foreach ($a in $apps) {
        $present = $false
        if ($a.Cmd -and (Get-Command $a.Cmd -ErrorAction SilentlyContinue)) { $present = $true }
        # Ghidra needs Java 21: an old Java (8, 17...) is not enough
        if ($a.Nom -eq "Java" -and $present) {
            $v = "$(& java -version 2>&1 | Select-Object -First 1)"
            if ($v -notmatch '"(\d+)' -or [int]$Matches[1] -lt 21) { $present = $false }
        }
        if (-not $present) {
            foreach ($id in $a.Ids) {
                winget list --id $id --exact --accept-source-agreements *> $null
                if ($LASTEXITCODE -eq 0) { $present = $true; break }
            }
        }
        if ($present) { Write-Host "[already installed] $($a.Nom)" -ForegroundColor Yellow; $deja += $a.Nom; continue }
        Write-Host "[installing] $($a.Nom)..." -ForegroundColor Cyan
        $done = $false
        foreach ($id in $a.Ids) {
            winget install --id $id --exact --source winget --silent --accept-package-agreements --accept-source-agreements
            if ($LASTEXITCODE -eq 0) { $done = $true; break }
        }
        if ($done) { $ok += $a.Nom } else { $echec += $a.Nom }
    }

    # ---------- 2. WSL 2: Kali + Linux tools ----------
    wsl --set-default-version 2 2>$null | Out-Null
    $distro = Get-Distro
    if ($distro -like "kali*") {
        Write-Host "[already installed] Kali ($distro)" -ForegroundColor Yellow; $deja += "Kali"
    } elseif (Test-KaliPackage) {
        Write-Host "[already installed] Kali (WSL not usable yet: restart the PC, then run this script again for the Linux tools)" -ForegroundColor Yellow
        $deja += "Kali"; $echec += "Kali Linux tools skipped (restart the PC first)"
    } else {
        Write-Host "[installing] Kali (WSL)..." -ForegroundColor Cyan
        wsl --install -d kali-linux --no-launch
        $distro = Get-Distro
        if ($distro -like "kali*") { $ok += "Kali" } else { $echec += "Kali (restart the PC, then run this script again)" }
    }
    if ($distro -like "kali*") {
        Write-Host "[installing] Linux tools in Kali (only what is missing, can take a while)..." -ForegroundColor Cyan
        $sh = "$Tools\setup_kali.sh"
        $sageExtra = if ($InstallSage) { " sagemath" } else { "" }
        $kaliSh = @'
#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
FAIL=0
PKGS="git curl wget file xxd unzip python3-pip python3-venv build-essential ruby-dev steghide binwalk foremost libimage-exiftool-perl pngcheck poppler-utils sqlite3 upx-ucl gobuster feroxbuster ffuf nuclei nikto whatweb john hashcat name-that-hash hashid gdb ltrace strace ropper netcat-traditional exploitdb metasploit-framework sqlmap radare2 sleuthkit impacket-scripts python3-pwntools python3-scapy wordlists seclists jadx apktool aapt tshark sippts mosquitto-clients pdfcrack fcrackzip ffmpeg can-utils php-cli binutils-avr__SAGE__"

# apt: install only the packages that are missing, one by one so a single failure does not block the rest
MISSING=""
for p in $PKGS; do dpkg -s "$p" >/dev/null 2>&1 || MISSING="$MISSING $p"; done
if [ -n "$MISSING" ]; then
  dpkg --configure -a   # finishes an install that was interrupted
  apt-get update -y
  for p in $MISSING; do
    apt-get install -y "$p" || { echo "[failed] $p"; FAIL=1; }
  done
else
  echo "[already installed] all apt packages"
fi

# zsteg (Ruby gem)
if command -v zsteg >/dev/null 2>&1; then echo "[already installed] zsteg"; else gem install zsteg || { echo "[failed] zsteg"; FAIL=1; }; fi

# rockyou.txt (shipped compressed in the wordlists package)
if [ -f /usr/share/wordlists/rockyou.txt.gz ] && [ ! -f /usr/share/wordlists/rockyou.txt ]; then
  gunzip -c /usr/share/wordlists/rockyou.txt.gz > /usr/share/wordlists/rockyou.tmp && mv /usr/share/wordlists/rockyou.tmp /usr/share/wordlists/rockyou.txt
fi

# pwndbg (GDB plugin), loaded for every user through /etc/gdb/gdbinit
if [ ! -f /opt/pwndbg/gdbinit.py ]; then
  rm -rf /opt/pwndbg
  if git clone --depth 1 https://github.com/pwndbg/pwndbg /opt/pwndbg; then
    # removed on failure: otherwise the next run would find gdbinit.py and never retry
    (cd /opt/pwndbg && ./setup.sh) || { echo "[failed] pwndbg setup"; rm -rf /opt/pwndbg; FAIL=1; }
  else
    echo "[failed] pwndbg clone"; FAIL=1
  fi
else
  echo "[already installed] pwndbg"
fi
if [ -f /opt/pwndbg/gdbinit.py ] && ! grep -q "/opt/pwndbg/gdbinit.py" /etc/gdb/gdbinit 2>/dev/null; then
  mkdir -p /etc/gdb
  echo "source /opt/pwndbg/gdbinit.py" >> /etc/gdb/gdbinit
fi

exit $FAIL
'@
        $kaliSh = $kaliSh.Replace("__SAGE__", $sageExtra)
        [IO.File]::WriteAllText($sh, ($kaliSh -replace "`r`n", "`n"))
        $shWsl = "/mnt/" + $sh.Substring(0,1).ToLower() + $sh.Substring(2).Replace("\", "/")
        & $wslExe -d $distro -u root -- bash $shWsl
        if ($LASTEXITCODE -eq 0) { $ok += "Kali Linux tools" } else { $echec += "Kali Linux tools (some packages failed, run the script again)" }
    }

    # ---------- 3. Python libraries (Windows) ----------
    $env:Path = $env:Path + ";" + [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
    # Real Python (works with "py" even if "python" is only the Microsoft Store stub)
    $pyExe = Find-Python
    if ($pyExe) { Write-Host "[python] Using $pyExe" -ForegroundColor Cyan }
    if ($pyExe) {
        & $pyExe -m pip install --upgrade pip --disable-pip-version-check --quiet --no-warn-script-location 2>$null
        & $pyExe -m pip cache purge --disable-pip-version-check *> $null     # fixes the "Cache entry deserialization failed" warnings
        # Make the Scripts folders of this Python visible, so tools like "pwn" can be detected
        foreach ($d in (& $pyExe -c "import sysconfig,site,os;print(sysconfig.get_path('scripts'));print(os.path.join(site.getuserbase(),'Scripts'))" 2>$null)) {
            if ($d -and (Test-Path $d) -and (($env:Path -split ";") -notcontains $d)) { $env:Path = "$env:Path;$d" }
        }
        $installed = (& $pyExe -m pip list --format=freeze 2>$null) -replace "==.*", ""
        $pipPkgs = @(
            "requests","pwntools","beautifulsoup4","scapy","sqlmap",
            "pycryptodome","sympy","gmpy2","z3-solver",
            "pillow","numpy","scikit-learn","ecdsa","python-evtx","pyserial","plotly","bleak"
        )
        foreach ($p in $pipPkgs) {
            $already = $installed -contains $p
            # pwntools may be installed elsewhere (another Python): the "pwn" command or "import pwn" is enough
            if ($p -eq "pwntools" -and -not $already) {
                if (Get-Command pwn -ErrorAction SilentlyContinue) { $already = $true }
                else { & $pyExe -c "import pwn" *> $null; if ($LASTEXITCODE -eq 0) { $already = $true } }
            }
            if ($already) { Write-Host "[already installed] pip $p" -ForegroundColor Yellow; $deja += "pip $p" }
            else {
                Write-Host "[pip] $p..." -ForegroundColor Cyan
                & $pyExe -m pip install --disable-pip-version-check --no-warn-script-location $p
                if ($LASTEXITCODE -eq 0) { $ok += "pip $p" }
                elseif ($p -eq "pwntools") { $echec += "pip pwntools (its unicorn dependency cannot be built on this Python version: use pwntools in Kali, it is installed there)" }
                else { $echec += "pip $p" }
            }
        }
        if ($InstallAI) {
            foreach ($p in "torch","transformers") {
                if ($installed -contains $p) {
                    Write-Host "[already installed] pip $p" -ForegroundColor Yellow; $deja += "pip $p"
                } else {
                    Write-Host "[pip AI] $p..." -ForegroundColor Cyan
                    if ($p -eq "torch") {
                        & $pyExe -m pip install --disable-pip-version-check --no-warn-script-location --extra-index-url https://download.pytorch.org/whl/cpu torch
                    } else {
                        & $pyExe -m pip install --disable-pip-version-check --no-warn-script-location $p
                    }
                    if ($LASTEXITCODE -eq 0) { $ok += "pip $p" } else { $echec += "pip $p" }
                }
            }
        }
    } else { $echec += "pip (python not found, restart then run again)" }

    # ---------- 4. GitHub repos (zip, no git needed) ----------
    $repos = @{
        "PayloadsAllTheThings" = "swisskyrepo/PayloadsAllTheThings"
        "RsaCtfTool"           = "RsaCtfTool/RsaCtfTool"
        "PEASS-ng"             = "peass-ng/PEASS-ng"
        "volatility3"          = "volatilityfoundation/volatility3"
        "BeEF"                 = "beefproject/beef"
    }
    foreach ($r in $repos.GetEnumerator()) {
        if (Test-Path "$Tools\$($r.Key)") {
            Write-Host "[already installed] $($r.Key)" -ForegroundColor Yellow; $deja += $r.Key; continue
        }
        Write-Host "[downloading] $($r.Key)..." -ForegroundColor Cyan
        $zip = "$Tools\$($r.Key).zip"
        if ((Get-File "https://github.com/$($r.Value)/archive/HEAD.zip" $zip) -and
            (Expand-Zip $zip "$Tools\$($r.Key)" -SkipTopFolder)) { $ok += $r.Key }
        else { $echec += $r.Key }
    }

    # ---------- 5. Stegsolve ----------
    if (Test-Path "$Tools\stegsolve.jar") {
        Write-Host "[already installed] Stegsolve" -ForegroundColor Yellow; $deja += "Stegsolve"
    } else {
        Write-Host "[downloading] Stegsolve..." -ForegroundColor Cyan
        # HTTPS only: the author's site publishes no hash, and a .jar fetched over plain HTTP can be replaced on the way
        $got = (Get-File "https://github.com/eugenekolo/sec-tools/raw/master/stego/stegsolve/stegsolve/stegsolve.jar" "$Tools\stegsolve.jar") -or `
               (Get-File "https://www.caesum.com/handbook/Stegsolve.jar" "$Tools\stegsolve.jar")
        if ($got) { $ok += "Stegsolve" } else { $echec += "Stegsolve" }
    }

    # ---------- 5b. CyberChef (offline copy, one HTML file, opens in the browser) ----------
    Install-GitHubZip "CyberChef" "gchq/CyberChef" "CyberChef_*.zip" "$Tools\CyberChef" "CyberChef_*.html"

    # ---------- 6. Ghidra, Cutter, GDRE Tools, dnSpyEx, Autopsy (GitHub releases) ----------
    Install-GitHubZip "Ghidra" "NationalSecurityAgency/ghidra" "*.zip" "$Tools\Ghidra" "ghidraRun.bat"
    Install-GitHubZip "Cutter" "rizinorg/cutter" "*Windows*x86_64*.zip" "$Tools\Cutter" "cutter.exe"
    Install-GitHubZip "GDRE Tools" "GDRETools/gdsdecomp" "*windows*.zip" "$Tools\GDRE_Tools" "gdre_tools.exe"
    Install-GitHubZip "dnSpyEx" "dnSpyEx/dnSpy" "*win64*.zip" "$Tools\dnSpyEx" "dnSpy.exe"

    $autopsyWhere = $null
    if (Test-Uninstall "Autopsy*") { $autopsyWhere = "Windows installed apps list" }
    elseif (Test-StartMenu "Autopsy*") { $autopsyWhere = "Start Menu" }
    else {
        foreach ($pf in $env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs") {
            $d = Get-ChildItem $pf -Directory -Filter "Autopsy*" -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($d) { $autopsyWhere = $d.FullName; break }
        }
    }
    if ($autopsyWhere) {
        Write-Host "[already installed] Autopsy ($autopsyWhere)" -ForegroundColor Yellow; $deja += "Autopsy"
    } else {
        Write-Host "[installing] Autopsy (GitHub)... (not found in installed apps, Start Menu or Program Files)" -ForegroundColor Cyan
        $good = $false
        $rel = Get-Json "https://api.github.com/repos/sleuthkit/autopsy/releases/latest"
        $asset = $rel.assets | Where-Object { $_.name -like "*.msi" } | Select-Object -First 1
        if ($asset -and (Get-File $asset.browser_download_url "$Tools\autopsy.msi") -and (Test-Digest "$Tools\autopsy.msi" $asset)) {
            $msi = Start-Process msiexec.exe -ArgumentList "/i `"$Tools\autopsy.msi`" /qn" -Wait -PassThru
            Remove-Item "$Tools\autopsy.msi" -Force -ErrorAction SilentlyContinue
            $good = $msi.ExitCode -in 0, 3010, 1641     # 3010 / 1641 = installed, restart needed
            if (-not $good) { Write-Host "            msiexec returned $($msi.ExitCode)" -ForegroundColor Red }
        }
        if ($good) { $ok += "Autopsy" } else { $echec += "Autopsy" }
    }

    # ==========================================================
    #  7. Category folders + shortcuts
    # ==========================================================
    Write-Host ""
    Write-Host "[shortcuts] Building category folders..." -ForegroundColor Cyan

    $sep = " " + [char]0x00A6 + " "     # looks like a pipe (a real | is not allowed in file names)

    # Helper used by the ExifTool shortcut: city found online from the GPS coordinates (always rewritten)
    Set-Content -Path "$Tools\exifgeo.ps1" -Encoding UTF8 -Value @'
# Prints the city found online (OpenStreetMap Nominatim) from the GPS coordinates of each file.
# The coordinates are sent to nominatim.openstreetmap.org (needs internet).
param([Parameter(ValueFromRemainingArguments = $true)] $Files)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
foreach ($f in $Files) {
    if (("$f" -like "-*") -or -not (Test-Path "$f" -PathType Leaf)) { continue }
    $gps = @(& exiftool.exe -n -s3 -GPSLatitude -GPSLongitude "$f" 2>$null)
    if ($gps.Count -lt 2) { continue }
    $lat = ("$($gps[0])").Trim(); $lon = ("$($gps[1])").Trim()
    try {
        $u = "https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=10&accept-language=fr&lat=$lat&lon=$lon"
        $resp = Invoke-WebRequest $u -Headers @{ "User-Agent" = "RootMe-Tools/1.0" } -UseBasicParsing -TimeoutSec 15
        $r = [Text.Encoding]::UTF8.GetString($resp.RawContentStream.ToArray()) | ConvertFrom-Json
        $a = $r.address
        $ville = @($a.city, $a.town, $a.village, $a.municipality, $a.county) | Where-Object { $_ } | Select-Object -First 1
        Write-Host ""
        Write-Host "Online city (OpenStreetMap) for $f : $ville" -ForegroundColor Green
        Write-Host "  $($r.display_name)"
    } catch {
        Write-Host "Online lookup failed: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}
'@

    # Decode a raw hex frame dump (Ethernet/IP/TCP/UDP...) pasted interactively, using Scapy.
    # Used by the "Scapy - Decode Hex Frame" shortcut below.
    $hexframePy = @'
#!/usr/bin/env python3
"""Paste a raw hex frame dump (the kind of "00 05 73 a0 ..." block Root-Me gives you for
network challenges), then press Enter on an empty line (or Ctrl+D) to decode it.
Shows every layer Scapy recognizes (Ethernet, IP/IPv6, TCP/UDP...) and, if there is a
payload, prints it as text too (useful for HTTP/FTP/Telnet-style challenges)."""
import sys
from scapy.all import Ether

print("Paste the hex bytes below (spaces/newlines are both fine).")
print("Press Enter on an empty line, or Ctrl+D, when you are done:\n")
lines = []
for line in sys.stdin:
    line = line.strip()
    if not line:
        break
    lines.append(line)

hexstr = "".join(lines).replace(" ", "")
try:
    data = bytes.fromhex(hexstr)
except ValueError as e:
    print(f"Could not parse that as hex: {e}")
    sys.exit(1)

pkt = Ether(data)
print("\n========== Decoded layers ==========")
pkt.show()

if pkt.haslayer("Raw"):
    print("========== Payload as text ==========")
    print(pkt["Raw"].load.decode(errors="replace"))
'@
    [IO.File]::WriteAllText("$Tools\hexframe.py", ($hexframePy -replace "`r`n", "`n"))

    # All-in-one, step-by-step APK/XAPK recon: unzips xapk if needed, dumps the manifest,
    # decompiles with jadx, and tells you exactly where everything landed and what to do next.
    $androidReconSh = @'
#!/bin/bash
# Guided, in-order recon of an .apk or .xapk file. Accepts an optional filename argument ($1).
set -uo pipefail
echo "=================================================================="
echo " Android recon - guided, step by step"
echo "=================================================================="
echo
if [ -n "${1:-}" ] && [ -f "$1" ]; then
    INPUT="$1"
    echo "Target APK/XAPK: $INPUT"
else
    echo "Files currently in this folder:"
    ls -1 -- *.apk *.xapk 2>/dev/null
    echo
    read -rp "Type the .apk or .xapk file name to analyze: " INPUT
    if [ ! -f "$INPUT" ]; then
        echo "File not found: $INPUT (it must be in this Workspace folder, drop it there first)"
        exit 1
    fi
fi

ORIGINAL_DIR="$(pwd)"
BASENAME="$(basename "$INPUT")"
NAME="${BASENAME%.*}"
APK="$INPUT"

WORKDIR="$HOME/.rootme-android-work/$NAME"
rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"
cp "$INPUT" "$WORKDIR/"
cd "$WORKDIR" || exit 1
INPUT="$BASENAME"
APK="$INPUT"

if [[ "$INPUT" == *.xapk ]]; then
    echo
    echo "---------------------------------------------------------------"
    echo "STEP 0: .xapk detected -> unzipping it (it's just a zip of apks)"
    echo "---------------------------------------------------------------"
    EXTRACT_DIR="${NAME}_extracted"
    mkdir -p "$EXTRACT_DIR"
    unzip -o -q "$INPUT" -d "$EXTRACT_DIR"
    echo "Extracted into: $EXTRACT_DIR"
    echo "Contents:"
    ls -1 "$EXTRACT_DIR"
    APK=$(find "$EXTRACT_DIR" -iname "base.apk" -o -iname "*.apk" ! -iname "config.*" | head -n 1)
    if [ -z "$APK" ]; then APK=$(find "$EXTRACT_DIR" -iname "*.apk" | head -n 1); fi
    echo
    echo ">>> Using this file as the main APK for the rest: $APK"
    echo "    (the other config.*.apk files are just language/CPU splits, usually no code of interest)"
fi

APK="$(realpath "$APK")"

echo
echo "---------------------------------------------------------------"
echo "STEP 1: aapt - manifest summary (permissions, exported components)"
echo "---------------------------------------------------------------"
aapt dump badging "$APK" > "${NAME}_aapt.txt" 2>&1
echo "Saved to: ${NAME}_aapt.txt"
echo
echo "Permissions requested:"
grep -i "uses-permission" "${NAME}_aapt.txt" | sed 's/^/  /'
echo
echo "Exported components (the first thing to check for an easy attack surface):"
grep -i "exported" "${NAME}_aapt.txt" | sed 's/^/  /'
if ! grep -qi "exported" "${NAME}_aapt.txt"; then
    echo "  (aapt didn't print any directly here - open ${NAME}_aapt.txt and check the full"
    echo "   AndroidManifest.xml from apktool in step 3 if you need the exported= flags precisely)"
fi

echo
echo "---------------------------------------------------------------"
echo "STEP 2: jadx - decompiling to readable Java (this is the main step)"
echo "---------------------------------------------------------------"
rm -rf "${NAME}_jadx"
jadx -d "${NAME}_jadx" "$APK" > "${NAME}_jadx.log" 2>&1
if [ -d "${NAME}_jadx/sources" ]; then
    echo "Decompiled Java code is in: ${NAME}_jadx/sources/"
    echo "Open that folder in VS Code to read it, or search it directly, e.g.:"
    echo "  grep -ri 'password\|secret\|api_key\|token' -r ${NAME}_jadx/sources/"
else
    echo "jadx did not produce sources (see ${NAME}_jadx.log) - this is normal for heavily"
    echo "obfuscated or packed apps. Move on to apktool (step 3) for the smali instead."
fi

echo
echo "---------------------------------------------------------------"
echo "STEP 3: apktool - smali + raw resources (fallback, or to patch and rebuild)"
echo "---------------------------------------------------------------"
echo "(on the very first run, apktool downloads an Android framework file from the internet"
echo " the first time it needs it - this can take a minute with no output, that's normal)"
apktool d -f -o "${NAME}_apktool" "$APK" > "${NAME}_apktool.log" 2>&1
if [ -d "${NAME}_apktool" ]; then
    echo "Unpacked into: ${NAME}_apktool/"
    echo "  ${NAME}_apktool/AndroidManifest.xml   -> full manifest, readable"
    echo "  ${NAME}_apktool/smali*/                -> bytecode, use only if jadx's Java was unreadable"
    echo "  ${NAME}_apktool/res/                    -> app resources (strings, layouts...)"
    echo "To repack after editing: apktool b ${NAME}_apktool -o patched.apk"
else
    echo "apktool failed (see ${NAME}_apktool.log)"
fi

RESULT_DIR="${ORIGINAL_DIR}/${NAME}_results"
rm -rf "$RESULT_DIR"
mkdir -p "$RESULT_DIR"
cp -r "$WORKDIR"/* "$RESULT_DIR/" 2>/dev/null
rm -f "$RESULT_DIR/$BASENAME"
cd "$ORIGINAL_DIR" || exit 1
rm -rf "$WORKDIR"

echo
echo "=================================================================="
echo " DONE. Everything was copied into: ${NAME}_results/"
echo " Suggested order to actually look at things:"
echo "   1. ${NAME}_results/${NAME}_aapt.txt                    - permissions & exported components"
echo "   2. ${NAME}_results/${NAME}_jadx/sources/                - read the real code here first"
echo "   3. ${NAME}_results/${NAME}_apktool/AndroidManifest.xml  - only if you need manifest details aapt missed"
echo "   4. ${NAME}_results/${NAME}_apktool/smali*/               - only if jadx's Java was broken/unreadable"
echo "=================================================================="
'@
    [IO.File]::WriteAllText("$Tools\android_recon.sh", ($androidReconSh -replace "`r`n", "`n"))

    # Ultra-simple, beginner-first auto-triage & 1-click launcher
    $autoReconSh = @'
#!/bin/bash
set -u

RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

PS_EXE="/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"
EXPLORER_EXE="/mnt/c/Windows/explorer.exe"
CLIP_EXE="/mnt/c/Windows/System32/clip.exe"

find_win_exe() {
    for p in "$@"; do
        if [ -f "$p" ]; then
            echo "$p"
            return 0
        fi
    done
    return 1
}

ps_run() {
    local script="$1"
    local enc
    enc=$(printf '%s' "$script" | iconv -f UTF-8 -t UTF-16LE | base64 -w 0)
    "$PS_EXE" -NoProfile -NonInteractive -EncodedCommand "$enc"
}

win_start() {
    local target="$1"
    local esc="${target//\'/\'\'}"
    ps_run "Start-Process -FilePath '$esc'"
}

select_in_explorer() {
    local target="$1"
    local win_path esc
    win_path=$(wslpath -aw "$target")
    esc="${win_path//\'/\'\'}"
    ps_run "Start-Process -FilePath 'explorer.exe' -ArgumentList '/select,\"$esc\"'" >/dev/null 2>&1 || true
}

open_folder_explorer() {
    local target="$1"
    local win_path
    win_path=$(wslpath -aw "$target")
    "$EXPLORER_EXE" "$win_path" >/dev/null 2>&1 &
}

open_cat_folder() {
    local pattern="$1"
    local target win_target
    target=$(find ../Categories -maxdepth 2 -type d -path "../Categories/$pattern" 2>/dev/null | head -n 1)
    if [ -n "$target" ]; then
        win_target=$(wslpath -aw "$target")
        "$EXPLORER_EXE" "$win_target" >/dev/null 2>&1 &
        printf "  %bDossier ouvert :%b %s\n" "$GREEN" "$NC" "$win_target"
    fi
}

launch_win_app() {
    local app_exe="$1"
    local target_file="$2"
    local extra_arg="${3:-}"
    if [ -n "$app_exe" ] && [ -f "$app_exe" ]; then
        local win_exe win_file exe_esc file_esc arg_str
        win_exe=$(wslpath -aw "$app_exe")
        win_file=$(wslpath -aw "$target_file")
        exe_esc="${win_exe//\'/\'\'}"
        file_esc="${win_file//\'/\'\'}"
        if [ -n "$extra_arg" ]; then
            arg_str="$extra_arg \"$file_esc\""
        else
            arg_str="\"$file_esc\""
        fi
        if ps_run "Start-Process -FilePath '$exe_esc' -ArgumentList '$arg_str'"; then
            printf "  %bOuvert dans %s :%b %s\n" "$GREEN" "$(basename "$app_exe")" "$NC" "$target_file"
            return 0
        fi
    fi
    printf "  %bLogiciel introuvable automatiquement - ouvre-le depuis le dossier Categories.%b\n" "$YELLOW" "$NC"
    return 1
}

launch_vscode() {
    local target="$1"
    if command -v code >/dev/null 2>&1; then
        code "$target" >/dev/null 2>&1 &
        printf "  %bOuvert dans VS Code :%b %s\n" "$GREEN" "$NC" "$target"
        return 0
    fi
    local win_code=""
    win_code=$(find_win_exe "/mnt/c/Program Files/Microsoft VS Code/Code.exe" /mnt/c/Users/*/AppData/Local/Programs/"Microsoft VS Code"/Code.exe || true)
    if [ -n "$win_code" ]; then
        launch_win_app "$win_code" "$target"
    else
        open_folder_explorer "$target"
    fi
}

launch_ghidra() {
    local ghidra_bin
    ghidra_bin=$(find ../Tools/Ghidra -name 'ghidraRun.bat' 2>/dev/null | head -n 1)
    if [ -z "$ghidra_bin" ]; then
        printf "  %bGhidra introuvable - ouvre-le depuis le dossier Categories.%b\n" "$YELLOW" "$NC"
        return 1
    fi
    local g_win d_win g_esc d_esc ps_cmd
    g_win=$(wslpath -aw "$ghidra_bin")
    d_win=$(wslpath -aw "$(dirname "$ghidra_bin")")
    g_esc="${g_win//\'/\'\'}"
    d_esc="${d_win//\'/\'\'}"
    ps_cmd='$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User"); '
    ps_cmd+='$j = Get-ChildItem "C:\Program Files\Microsoft\jdk*","C:\Program Files\Eclipse Adoptium\*","C:\Program Files\Java\*" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName; '
    ps_cmd+='if ($j) { $env:JAVA_HOME = $j; $env:Path = "$j\bin;" + $env:Path }; '
    ps_cmd+="Start-Process -FilePath '$g_esc' -WorkingDirectory '$d_esc'"
    if ps_run "$ps_cmd"; then
        printf "  %bGhidra lance%b (patiente 5-10 sec). Importe : %s\n" "$GREEN" "$NC" "$INPUT"
    else
        printf "  %bImpossible de lancer Ghidra automatiquement - lance-le depuis le dossier ouvert.%b\n" "$YELLOW" "$NC"
    fi
}

launch_cyberchef() {
    local cc_html
    cc_html=$(find ../Tools/CyberChef -name 'CyberChef_*.html' 2>/dev/null | head -n 1)
    if [ -n "$cc_html" ]; then
        win_start "$(wslpath -aw "$cc_html")" && printf "  %bCyberChef ouvert dans le navigateur.%b\n" "$GREEN" "$NC"
    else
        win_start "https://gchq.github.io/CyberChef/" && printf "  %bCyberChef (en ligne) ouvert dans le navigateur.%b\n" "$GREEN" "$NC"
    fi
}

show_details() {
    echo
    echo -e "${CYAN}--- DETAILS TECHNIQUES : $INPUT ---${NC}"
    echo -e "${BOLD}Format exact :${NC} $FTYPE"
    echo
    echo -e "${BOLD}ExifTool :${NC}"
    exiftool "$INPUT" 2>/dev/null | grep -vE "^(ExifTool Version|File Permissions|Directory|File Modification|File Access|File Inode)" | head -n 20
    echo
    if [ "$FSIZE" -le 20971520 ]; then
        echo -e "${BOLD}Binwalk :${NC}"
        timeout 8s binwalk "$INPUT" 2>/dev/null | head -n 20 || true
        echo
    fi
    if [[ "$CAT" == "PCAP" || "$CAT" == "BLUETOOTH" ]]; then
        echo -e "${BOLD}Protocoles reseau (tshark) :${NC}"
        tshark -r "$INPUT" -q -z io,phs 2>/dev/null | head -n 25 || true
    elif [[ "$CAT" == "ELF" ]]; then
        echo -e "${BOLD}Protections ELF (checksec) :${NC}"
        pwn checksec --file="$INPUT" 2>&1 || true
    fi
    echo
    open_cat_folder "$CAT_FOLDER"
}

while true; do
    echo -e "${CYAN}==================================================================${NC}"
    echo -e "${BOLD}  AUTO-RECON - Choisis un fichier, je t'ouvre le bon outil${NC}"
    echo -e "${CYAN}==================================================================${NC}"
    echo

    mapfile -t FILES < <(find . -maxdepth 3 -type f ! -name ".*" | sed 's|^\./||' | sort)

    if [ ${#FILES[@]} -eq 0 ]; then
        echo -e "${YELLOW}Aucun fichier dans Workspace. Glisse ton fichier de challenge dedans d'abord.${NC}"
    else
        for i in "${!FILES[@]}"; do
            printf "  ${CYAN}[%d]${NC} %s\n" "$((i+1))" "${FILES[$i]}"
        done
    fi
    echo
    read -e -rp "Numero ou nom du fichier (Tab = auto-completer, 'q' = terminal) : " CHOICE || break
    CHOICE="${CHOICE%\"}"
    CHOICE="${CHOICE#\"}"
    CHOICE="${CHOICE%\'}"
    CHOICE="${CHOICE#\'}"

    if [[ -z "$CHOICE" ]]; then
        continue
    fi
    if [[ "$CHOICE" == "q" || "$CHOICE" == "Q" ]]; then
        break
    fi

    if [[ "$CHOICE" =~ ^[0-9]+$ ]] && [ "$CHOICE" -ge 1 ] && [ "$CHOICE" -le "${#FILES[@]}" ]; then
        INPUT="${FILES[$((10#$CHOICE-1))]}"
    elif [ -f "$CHOICE" ]; then
        INPUT="$CHOICE"
    else
        echo -e "${RED}Fichier introuvable : $CHOICE${NC}"
        echo
        continue
    fi

    FSIZE=$(stat -c%s "$INPUT" 2>/dev/null || echo 0)
    FSIZE_KB=$((FSIZE / 1024))
    FSIZE_MB=$((FSIZE / 1048576))
    if [ "$FSIZE_MB" -gt 0 ]; then
        SIZE_LABEL="${FSIZE_MB} Mo"
    else
        SIZE_LABEL="${FSIZE_KB} Ko"
    fi
    BASE_NAME="$(basename "${INPUT%.*}")"

    # --- Silent fast detection ---
    FTYPE=$(file -b "$INPUT")
    FTYPE_LOW=$(echo "$FTYPE" | tr '[:upper:]' '[:lower:]')
    EXT_LOW=$(echo "${INPUT##*.}" | tr '[:upper:]' '[:lower:]')

    CAT="UNKNOWN"
    TYPE_FR="Fichier inconnu / brut"
    ACTION_DESC="Chercher des fichiers caches (binwalk) + ouvrir le dossier Forensic"
    GUIDE_TIP="Verifie le debut du fichier dans HxD si rien ne sort."
    CAT_FOLDER="08-Forensic*/1-Files-and-Carving"

    if [[ "$EXT_LOW" == "apk" || "$EXT_LOW" == "xapk" || "$FTYPE_LOW" == *"android package"* ]]; then
        CAT="APK"
        TYPE_FR="Application Android (APK)"
        ACTION_DESC="Decompiler l'application + ouvrir le code Java dans VS Code"
        GUIDE_TIP="Dans VS Code : Ctrl+Shift+F et cherche 'CYBN', 'flag', 'pass' ou 'secret'."
        CAT_FOLDER="12-Other*"
    elif [[ "$FTYPE_LOW" == *pe32* || "$FTYPE_LOW" == *ms-dos* || "$FTYPE_LOW" == *elf* ]]; then
        if grep -qia -m 1 "godotengine\.org\|GDPC" "$INPUT" 2>/dev/null; then
            CAT="GODOT"
            TYPE_FR="Jeu Godot"
            ACTION_DESC="Extraire tout le jeu (GDRE Tools) + ouvrir les scripts dans VS Code"
            GUIDE_TIP="Dans VS Code : Ctrl+Shift+F et cherche 'CYBN', 'flag' ou regarde les fichiers .gd."
            CAT_FOLDER="09-Cracking*/4-Game-Hacking"
        elif [[ "$FTYPE_LOW" == *mono* || "$FTYPE_LOW" == *.net* ]] || grep -qia -m 1 "UnityEngine\|mscoree\.dll" "$INPUT" 2>/dev/null; then
            CAT="UNITY"
            TYPE_FR="Jeu Unity / programme .NET (C#)"
            ACTION_DESC="Ouvrir directement le fichier dans dnSpyEx"
            GUIDE_TIP="Dans dnSpyEx : Ctrl+Shift+K et cherche 'flag', 'pass' ou 'Assembly-CSharp'."
            CAT_FOLDER="09-Cracking*/4-Game-Hacking"
        elif grep -qia -m 1 "UPX!" "$INPUT" 2>/dev/null; then
            CAT="UPX"
            TYPE_FR="Programme compresse (UPX)"
            ACTION_DESC="Decompresser automatiquement (upx -d) puis re-analyser le fichier"
            GUIDE_TIP="Une fois decompresse, relance Auto-Recon sur ${BASE_NAME}_unpacked."
            CAT_FOLDER="09-Cracking*/1-Decompilers-All-OS"
        elif grep -qia -m 1 "pyi-runtime-tmpdir\|PYZ-00\.pyz\|MEI01" "$INPUT" 2>/dev/null; then
            CAT="PYINSTALLER"
            TYPE_FR="Script Python compile (PyInstaller)"
            ACTION_DESC="Afficher les scripts Python detectes + ouvrir le dossier Cracking"
            GUIDE_TIP="Il faut extraire les fichiers .pyc avec pyinstxtractor."
            CAT_FOLDER="09-Cracking*/1-Decompilers-All-OS"
        elif [[ "$FTYPE_LOW" == *elf* ]]; then
            CAT="ELF"
            TYPE_FR="Programme Linux (ELF)"
            ACTION_DESC="Ouvrir Ghidra pour lire le code source (ou 'd' pour details)"
            GUIDE_TIP="Dans Ghidra : File -> Import File -> Double-clic -> Analyze -> fonction main()."
            CAT_FOLDER="09-Cracking*/2-Linux-Binaries"
        else
            CAT="WIN_NATIVE"
            TYPE_FR="Programme Windows (C/C++)"
            ACTION_DESC="Ouvrir Ghidra pour decompiler le programme"
            GUIDE_TIP="Dans Ghidra : File -> Import File -> Double-clic -> Analyze -> Search -> For Strings."
            CAT_FOLDER="09-Cracking*/1-Decompilers-All-OS"
        fi
    elif [[ "$FTYPE_LOW" == *pcap* || "$FTYPE_LOW" == *tcpdump* || "$FTYPE_LOW" == *wireshark* ]] || ([[ "$EXT_LOW" == "pcap" || "$EXT_LOW" == "pcapng" || "$EXT_LOW" == "cap" ]] && tshark -r "$INPUT" -c 1 >/dev/null 2>&1); then
        CAT="PCAP"
        TYPE_FR="Capture reseau (PCAP)"
        ACTION_DESC="Ouvrir directement dans Wireshark"
        GUIDE_TIP="Dans Wireshark : Ctrl+F (String) sur 'CYBN'/'FLAG', ou clic droit -> Follow -> TCP Stream."
        CAT_FOLDER="04-Network*/1-Analyze-PCAP"
    elif [[ "$FTYPE_LOW" == *btsnoop* || "$EXT_LOW" == "cfa" ]]; then
        CAT="BLUETOOTH"
        TYPE_FR="Capture Bluetooth"
        ACTION_DESC="Ouvrir directement dans Wireshark"
        GUIDE_TIP="Dans Wireshark : Statistics -> Protocol Hierarchy (si audio bta2dp, voir 08-Forensic/3-Audio)."
        CAT_FOLDER="08-Forensic*/3-Audio-and-Bluetooth"
    elif [[ "$FTYPE_LOW" == *png* || "$FTYPE_LOW" == *bmp* ]]; then
        CAT="PNG_BMP"
        TYPE_FR="Image PNG / BMP"
        ACTION_DESC="Ouvrir AperiSolve + selectionner l'image (tu n'as qu'a la glisser dedans)"
        GUIDE_TIP="Sur AperiSolve : regarde surtout 'Decompose' (plans de bits) et 'zsteg'."
        CAT_FOLDER="01-Steganography*/1-Images"
    elif [[ "$FTYPE_LOW" == *jpeg* ]]; then
        CAT="JPEG"
        TYPE_FR="Image JPEG"
        ACTION_DESC="Ouvrir AperiSolve + selectionner l'image (tu n'as qu'a la glisser dedans)"
        GUIDE_TIP="Sur AperiSolve : verifie 'Steghide', 'ExifTool' et 'Binwalk'."
        CAT_FOLDER="01-Steganography*/1-Images"
    elif [[ "$FTYPE_LOW" == *wave* || "$FTYPE_LOW" == *audio* || "$FTYPE_LOW" == *mp3* || "$FTYPE_LOW" == *flac* || "$FTYPE_LOW" == *ogg* ]]; then
        CAT="AUDIO"
        TYPE_FR="Fichier Audio"
        ACTION_DESC="Ouvrir directement dans Audacity"
        GUIDE_TIP="Dans Audacity : clique sur le nom de la piste a gauche -> Spectrogramme."
        CAT_FOLDER="01-Steganography*/2-Audio"
    elif [[ "$FTYPE_LOW" == *pdf* || "$EXT_LOW" == "pdf" ]]; then
        CAT="PDF"
        TYPE_FR="Document PDF"
        ACTION_DESC="Extraire tout le texte cache + les images et ouvrir dans VS Code"
        GUIDE_TIP="Cherche du texte blanc sur fond blanc ou une image cachee dans le dossier extrait."
        CAT_FOLDER="08-Forensic*/1-Files-and-Carving"
    elif [[ "$FTYPE_LOW" == *sqlite* || "$EXT_LOW" == "sqlite" || "$EXT_LOW" == "sqlite3" || "$EXT_LOW" == "db" ]]; then
        CAT="SQLITE"
        TYPE_FR="Base de donnees SQLite"
        ACTION_DESC="Exporter toute la base en texte (.sql) et l'ouvrir dans VS Code"
        GUIDE_TIP="Dans VS Code : fais Ctrl+F pour chercher 'flag', 'admin' ou 'password'."
        CAT_FOLDER="08-Forensic*/1-Files-and-Carving"
    elif [[ "$FTYPE_LOW" == *zip* || "$FTYPE_LOW" == *word* || "$FTYPE_LOW" == *excel* || "$FTYPE_LOW" == *powerpoint* || "$EXT_LOW" == "docx" || "$EXT_LOW" == "xlsx" || "$EXT_LOW" == "pptx" ]]; then
        CAT="ARCHIVE"
        TYPE_FR="Archive ZIP / Document Office"
        ACTION_DESC="Decompresser automatiquement + chercher le flag + ouvrir le dossier"
        GUIDE_TIP="Les .docx/.xlsx sont des ZIP : un flag peut etre dans les fichiers XML ou media."
        CAT_FOLDER="00-Prerequisites*"
    elif [[ "$FTYPE_LOW" == *evtx* || "$EXT_LOW" == "evtx" ]]; then
        CAT="EVTX"
        TYPE_FR="Journal d'evenements Windows (EVTX)"
        ACTION_DESC="Extraire les commandes PowerShell/cmd/flags dans un .txt et ouvrir VS Code"
        GUIDE_TIP="Cherche les commandes executees, les connexions admin ou du Base64."
        CAT_FOLDER="08-Forensic*/1-Files-and-Carving"
    elif [[ "$FTYPE_LOW" == *text* || "$FTYPE_LOW" == *ascii* || "$FTYPE_LOW" == *utf-* || "$FTYPE_LOW" == *unicode* ]]; then
        if [[ "$EXT_LOW" == "py" || "$EXT_LOW" == "js" || "$EXT_LOW" == "c" || "$EXT_LOW" == "cpp" || "$EXT_LOW" == "html" || "$EXT_LOW" == "php" || "$EXT_LOW" == "sh" || "$EXT_LOW" == "json" ]]; then
            CAT="CODE"
            TYPE_FR="Code source (.$EXT_LOW)"
            ACTION_DESC="Ouvrir directement dans VS Code"
            GUIDE_TIP="Lis le code ou fais Ctrl+F sur 'flag', 'pass', 'key'."
            CAT_FOLDER="03-Programming*"
        else
            CAT="TEXT"
            TYPE_FR="Fichier Texte / Message encode"
            ACTION_DESC="Copier le contenu + ouvrir CyberChef (fais juste Ctrl+V dedans !)"
            GUIDE_TIP="Dans CyberChef : fais Ctrl+V dans 'Input', puis glisse 'Magic' dans 'Recipe'."
            CAT_FOLDER="06-Cryptanalysis*/1-Encoding-and-Ciphers"
        fi
    fi

    # --- Quick silent clue checks (only show if something real is found!) ---
    FLAG_HITS=""
    if [ "$FSIZE" -le 52428800 ]; then
        FLAG_HITS=$(timeout 4s strings -n 6 "$INPUT" 2>/dev/null | grep -iE "CYBN\{|FLAG\{|CTF\{|RM\{" | head -n 5 || true)
    fi

    EXIF_CLUES=$(exiftool -s -Comment -UserComment -Description -ImageDescription -Artist -Author -Creator -Copyright -GPSPosition -Title -Subject -Warning "$INPUT" 2>/dev/null | head -n 6 || true)

    ZSTEG_CLUES=""
    if [[ "$CAT" == "PNG_BMP" ]]; then
        ZSTEG_CLUES=$(timeout 6s zsteg "$INPUT" 2>/dev/null | grep -iE "text:|file:|CYBN|FLAG|CTF|zip|png" | head -n 5 || true)
    fi

    STEGHIDE_MSG=""
    if [[ "$CAT" == "JPEG" ]]; then
        if timeout 4s steghide info "$INPUT" -p "" 2>/dev/null | grep -qi "embedded file"; then
            ABS_IN=$(realpath "$INPUT")
            mkdir -p "${BASE_NAME}_steghide"
            (cd "${BASE_NAME}_steghide" && steghide extract -sf "$ABS_IN" -p "" -f >/dev/null 2>&1) || true
            STEGHIDE_MSG="Fichier cache extrait par steghide dans : Workspace/${BASE_NAME}_steghide/"
        fi
    fi

    # --- Display clean, minimal card ---
    echo
    echo -e "${CYAN}------------------------------------------------------------------${NC}"
    printf "  %bFichier :%b %s (%s)\n" "$BOLD" "$NC" "$INPUT" "$SIZE_LABEL"
    printf "  %bDetecte :%b %b%s%b\n" "$BOLD" "$NC" "$GREEN" "$TYPE_FR" "$NC"
    echo -e "${CYAN}------------------------------------------------------------------${NC}"

    if [ -n "$FLAG_HITS" ]; then
        echo -e "  ${GREEN}[!] FLAG DETECTE DIRECTEMENT :${NC}"
        echo "$FLAG_HITS" | sed 's/^/      /'
    fi
    if [ -n "$EXIF_CLUES" ]; then
        echo -e "  ${YELLOW}[!] Indice dans les metadonnees (ExifTool) :${NC}"
        echo "$EXIF_CLUES" | sed 's/^/      /'
    fi
    if [ -n "$ZSTEG_CLUES" ]; then
        echo -e "  ${GREEN}[!] Donnees cachees trouvees (zsteg) :${NC}"
        echo "$ZSTEG_CLUES" | sed 's/^/      /'
    fi
    if [ -n "$STEGHIDE_MSG" ]; then
        echo -e "  ${GREEN}[!] $STEGHIDE_MSG${NC}"
    fi
    if [[ "$CAT" == "TEXT" || "$CAT" == "CODE" ]]; then
        echo -e "  ${DIM}Apercu :${NC}"
        head -n 6 "$INPUT" | sed 's/^/    /'
    fi

    echo
    printf "  %b-> Action auto :%b %s\n" "$GREEN" "$NC" "$ACTION_DESC"
    printf "  %b-> Quoi faire  :%b %s\n" "$YELLOW" "$NC" "$GUIDE_TIP"
    echo
    read -rp "  [Entree] Lancer maintenant  |  [d] Details/Dossier  |  [n] Autre fichier : " ACT
    echo

    if [[ "$ACT" == "n" || "$ACT" == "N" ]]; then
        continue
    elif [[ "$ACT" == "q" || "$ACT" == "Q" ]]; then
        break
    elif [[ "$ACT" == "d" || "$ACT" == "D" ]]; then
        show_details
        read -rp "Appuie sur Entree pour continuer..." _
        echo
        continue
    fi

    # --- Execute the single smart action + always open the matching Categories folder ---
    case "$CAT" in
        APK)
            bash ../Tools/android_recon.sh "$INPUT"
            if [ -d "${BASE_NAME}_results/${BASE_NAME}_jadx/sources" ]; then
                launch_vscode "${BASE_NAME}_results/${BASE_NAME}_jadx/sources"
            elif [ -d "${BASE_NAME}_results" ]; then
                launch_vscode "${BASE_NAME}_results"
            fi
            ;;
        GODOT)
            OUT_DIR="${BASE_NAME}_godot"
            GDRE_BIN=$(find ../Tools/GDRE_Tools -name 'gdre_tools.exe' 2>/dev/null | head -n 1)
            if [ -n "$GDRE_BIN" ]; then
                echo -e "  ${CYAN}Extraction du jeu Godot en cours...${NC}"
                "$GDRE_BIN" --headless --recover="$INPUT" --output="$OUT_DIR"
                FLAGS_FOUND=$(grep -rnE "CYBN\{|FLAG\{|CTF\{|RM\{" "$OUT_DIR/" 2>/dev/null | head -n 10 || true)
                if [ -n "$FLAGS_FOUND" ]; then
                    echo -e "  ${GREEN}[!] FLAG TROUVE DANS LE JEU :${NC}"
                    echo "$FLAGS_FOUND" | sed 's/^/      /'
                fi
                launch_vscode "$OUT_DIR"
            fi
            ;;
        UNITY)
            DNSPY_BIN=$(find ../Tools/dnSpyEx -name 'dnSpy.exe' 2>/dev/null | head -n 1)
            launch_win_app "$DNSPY_BIN" "$INPUT" || true
            ;;
        UPX)
            OUT_FILE="${BASE_NAME}_unpacked"
            cp "$INPUT" "$OUT_FILE"
            if upx -d "$OUT_FILE"; then
                printf "  %bDecompresse :%b %s (choisis ce fichier au prochain tour !)\n" "$GREEN" "$NC" "$OUT_FILE"
            else
                echo -e "  ${RED}Echec UPX.${NC}"
            fi
            ;;
        PYINSTALLER)
            echo -e "  ${CYAN}Scripts .py detectes dans l'executable :${NC}"
            strings -n 5 "$INPUT" 2>/dev/null | grep -iE "\.py$" | head -n 20 | sed 's/^/    /' || true
            ;;
        ELF|WIN_NATIVE)
            launch_ghidra || true
            ;;
        PCAP|BLUETOOTH)
            WS_BIN=$(find_win_exe "/mnt/c/Program Files/Wireshark/Wireshark.exe" "/mnt/c/Program Files (x86)/Wireshark/Wireshark.exe" || true)
            launch_win_app "$WS_BIN" "$INPUT" "-r" || true
            ;;
        PNG_BMP|JPEG)
            if [ -n "$STEGHIDE_MSG" ] && [ -d "${BASE_NAME}_steghide" ]; then
                launch_vscode "${BASE_NAME}_steghide"
            fi
            win_start "https://www.aperisolve.com/"
            select_in_explorer "$INPUT"
            printf "  %bAperiSolve ouvert + fichier selectionne :%b glisse '%s' dans le navigateur !\n" "$GREEN" "$NC" "$INPUT"
            ;;
        AUDIO)
            AUD_BIN=$(find_win_exe "/mnt/c/Program Files/Audacity/Audacity.exe" "/mnt/c/Program Files (x86)/Audacity/Audacity.exe" || true)
            launch_win_app "$AUD_BIN" "$INPUT" || true
            ;;
        PDF)
            OUT_DIR="${BASE_NAME}_pdf"
            mkdir -p "$OUT_DIR"
            pdftotext "$INPUT" "$OUT_DIR/texte.txt" 2>/dev/null || true
            pdfimages -png "$INPUT" "$OUT_DIR/img" 2>/dev/null || true
            FLAGS_FOUND=$(grep -iE "CYBN\{|FLAG\{|CTF\{|RM\{" "$OUT_DIR/texte.txt" 2>/dev/null | head -n 10 || true)
            if [ -n "$FLAGS_FOUND" ]; then
                echo -e "  ${GREEN}[!] FLAG TROUVE DANS LE TEXTE DU PDF :${NC}"
                echo "$FLAGS_FOUND" | sed 's/^/      /'
            fi
            launch_vscode "$OUT_DIR"
            ;;
        SQLITE)
            OUT_FILE="${BASE_NAME}_dump.sql"
            sqlite3 "$INPUT" ".dump" > "$OUT_FILE" 2>/dev/null || true
            launch_vscode "$OUT_FILE"
            ;;
        ARCHIVE)
            OUT_DIR="${BASE_NAME}_extracted"
            unzip -o -q "$INPUT" -d "$OUT_DIR"
            FLAGS_FOUND=$(grep -rnE "CYBN\{|FLAG\{|CTF\{|RM\{" "$OUT_DIR/" 2>/dev/null | head -n 10 || true)
            if [ -n "$FLAGS_FOUND" ]; then
                echo -e "  ${GREEN}[!] FLAG TROUVE DANS L'ARCHIVE :${NC}"
                echo "$FLAGS_FOUND" | sed 's/^/      /'
            fi
            launch_vscode "$OUT_DIR"
            ;;
        EVTX)
            OUT_FILE="${BASE_NAME}_events.txt"
            strings -el -n 6 "$INPUT" 2>/dev/null | grep -iE "CYBN\{|FLAG\{|CTF\{|powershell|cmd\.exe|password|admin|secret" > "$OUT_FILE" || true
            launch_vscode "$OUT_FILE"
            ;;
        CODE)
            launch_vscode "$INPUT"
            ;;
        TEXT)
            if [ "$FSIZE" -le 65536 ] && [ -f "$CLIP_EXE" ]; then
                "$CLIP_EXE" < "$INPUT" 2>/dev/null || true
                echo -e "  ${GREEN}Contenu copie dans ton presse-papiers ! Fais Ctrl+V dans CyberChef.${NC}"
            fi
            launch_cyberchef
            ;;
        *)
            echo -e "  ${CYAN}Extraction automatique (binwalk -e)...${NC}"
            timeout 10s binwalk -e "$INPUT" 2>/dev/null | head -n 20 || true
            ;;
    esac

    # Always open the matching Categories folder so all other tools for this category are 1 click away
    open_cat_folder "$CAT_FOLDER"

    echo
    read -rp "Appuie sur Entree pour analyser un autre fichier ('q' pour le terminal) : " AGAIN
    if [[ "$AGAIN" == "q" || "$AGAIN" == "Q" ]]; then
        break
    fi
    echo
done
'@
    [IO.File]::WriteAllText("$Tools\auto_recon.sh", ($autoReconSh -replace "`r`n", "`n"))

    $manquants = @()
    $ws = New-Object -ComObject WScript.Shell
    $distro = Get-Distro
    $dArg = if ($distro) { "-d $distro --" } else { "--" }
    $WorkWsl = "/mnt/" + $Work.Substring(0,1).ToLower() + $Work.Substring(2).Replace("\", "/")
    $ToolsWsl = "/mnt/" + $Tools.Substring(0,1).ToLower() + $Tools.Substring(2).Replace("\", "/")

    if ($distro) {
        $decodeScript = @"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Write-Host "Scapy - Decode Hex Frame" -ForegroundColor Green
Write-Host "Making sure python3-scapy is installed in Kali (runs as root, no password needed)..." -ForegroundColor DarkGray
& "$wslExe" -d $distro -u root -- bash -c "dpkg -s python3-scapy >/dev/null 2>&1 || (apt-get update -y >/dev/null 2>&1; apt-get install -y python3-scapy >/dev/null 2>&1)"
Write-Host ""
Write-Host "Paste a raw hex frame dump (Root-Me network challenges), it gets decoded automatically."
Write-Host ""
& "$wslExe" -d $distro -- bash -c "cd '$WorkWsl'; python3 '$ToolsWsl/hexframe.py'; exec bash"
"@
        Set-Content -Path "$Tools\decode_hex_frame.ps1" -Encoding UTF8 -Value $decodeScript
    }

    # Folders added to PATH inside the shortcut terminals (exiftool, nmap, java, python scripts)
    $extra = @()
    function Add-ExtraDir($name, $filter) {
        if (Get-Command $name -ErrorAction SilentlyContinue) { return }
        foreach ($r in $racinesExe) {
            if (-not (Test-Path $r)) { continue }
            $f = Get-ChildItem $r -Recurse -Filter $filter -ErrorAction SilentlyContinue -Depth 4 | Select-Object -First 1
            if ($f) { $script:extra += $f.DirectoryName; return }
        }
    }
    Add-ExtraDir "exiftool" "exiftool*.exe"
    Add-ExtraDir "nmap" "nmap.exe"
    Add-ExtraDir "java" "java.exe"
    $pyExe = Find-Python
    if ($pyExe) {
        $extra += (Split-Path $pyExe)
        foreach ($d in (& $pyExe -c "import sysconfig,site,os;print(sysconfig.get_path('scripts'));print(os.path.join(site.getuserbase(),'Scripts'))" 2>$null)) {
            if ($d -and (Test-Path $d)) { $extra += $d }
        }
    }
    $extraPath = ($extra | Select-Object -Unique) -join ";"

    function Get-Cat($nom) {
        $p = Join-Path $Racine $nom
        New-Item -ItemType Directory -Force -Path $p | Out-Null
        return $p
    }
    function New-Lnk($chemin, $cible, $arguments) {
        $s = $ws.CreateShortcut($chemin)
        $s.TargetPath = $cible
        if ($arguments) { $s.Arguments = $arguments }
        $s.WorkingDirectory = $env:USERPROFILE
        $s.Save()
    }
    # Missing tool: a .txt named like the shortcut, with the download link
    function Add-Missing($cat, $label, $url, $note) {
        $txt = "Tool: $label`r`nStatus: NOT INSTALLED`r`nDownload it here: $url`r`n"
        if ($note) { $txt += "$note`r`n" }
        Set-Content -Path (Join-Path (Get-Cat $cat) "$label.txt") -Value $txt -Encoding ASCII
        $script:manquants += $label
    }
    # GUI program: Start Menu shortcut first, then search for the exe
    function Add-App($cat, $label, $motif, $exe, $url, $note) {
        $dest = Join-Path (Get-Cat $cat) "$label.lnk"
        $trouve = $null
        foreach ($m in $startMenus) {
            $trouve = Get-ChildItem $m -Recurse -Filter *.lnk -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -like $motif } | Select-Object -First 1
            if ($trouve) { break }
        }
        if ($trouve) { Copy-Item $trouve.FullName $dest -Force; return }
        if ($exe) {
            foreach ($r in $racinesExe) {
                if (-not (Test-Path $r)) { continue }
                $f = Get-ChildItem $r -Recurse -Filter $exe -ErrorAction SilentlyContinue -Depth 5 | Select-Object -First 1
                if ($f) { New-Lnk $dest $f.FullName ""; return }
            }
        }
        Add-Missing $cat $label $url $note
    }
    # Windows terminal: banner with an example, opens in the Workspace folder
    function Add-Cmd($cat, $label, $example, $run) {
        $example = $example.Replace("'", "''")     # goes inside a '...' string below
        $cmd = "[Console]::OutputEncoding = [Text.Encoding]::UTF8; `$env:Path += ';$extraPath'; Set-Location '$Work'; Write-Host '$label' -ForegroundColor Green; Write-Host 'Example: $example'; Write-Host 'Your files go in: $Work'; Write-Host ''"
        if ($run) { $cmd += "; $run" }
        New-Lnk (Join-Path (Get-Cat $cat) "$label.lnk") $psExe "-NoExit -ExecutionPolicy Bypass -Command `"$cmd`""
    }
    # Kali terminal: banner with an example, opens in the Workspace folder
    function Add-Wsl($cat, $label, $example, $run) {
        $example = $example.Replace("'", "'\''")     # goes inside a '...' string below
        $inner = "cd '$WorkWsl'; echo '$label'; "
        if ($example) { $inner += "echo 'Example: $example'; " }
        $inner += "echo; "
        if ($run) { $inner += "$run; " }
        $inner += "exec bash"
        New-Lnk (Join-Path (Get-Cat $cat) "$label.lnk") $wslExe "$dArg bash -c `"$inner`""
    }
    function Add-Dossier($cat, $label, $chemin, $url) {
        if (Test-Path $chemin) { New-Lnk (Join-Path (Get-Cat $cat) "$label.lnk") $chemin "" } else { Add-Missing $cat $label $url "" }
    }
    function Add-Url($cat, $label, $url) {
        Set-Content -Path (Join-Path (Get-Cat $cat) "$label.url") -Value "[InternetShortcut]`r`nURL=$url" -Encoding ASCII
    }
    # CyberChef: offline copy only
    function Add-CyberChef($cat) {
        $html = Get-ChildItem "$Tools\CyberChef" -Recurse -Filter "CyberChef_*.html" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($html) { New-Lnk (Join-Path (Get-Cat $cat) "CyberChef - Data Conversion.lnk") $html.FullName "" }
        else { Add-Missing $cat "CyberChef - Data Conversion" "https://github.com/gchq/CyberChef/releases/latest" "Download the CyberChef_*.zip asset, unzip it into $Tools\CyberChef, then run the script again." }
    }
    # VS Code opened directly on the Workspace folder
    function Add-VSCode($cat) {
        $codeExe = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($codeExe) { New-Lnk (Join-Path (Get-Cat $cat) "VS Code - Open Workspace.lnk") $codeExe ('"' + $Work + '"') }
        else { Add-Missing $cat "VS Code - Open Workspace" "https://code.visualstudio.com/" "" }
    }

    # 00 - Prerequisites
    $c = "00-Prerequisites${sep}Prerequis"
    Add-Wsl $c "0-Auto-Recon - Analyze Any File" "" "bash '$ToolsWsl/auto_recon.sh'"
    Add-Dossier $c "1-Workspace - Challenge Files" $Work ""
    Add-Wsl $c "2-Kali - Linux Terminal" "ls then cd to your files" ""
    Add-VSCode $c
    $guide = Join-Path $Work 'GUIDE-DEBUTANT.md'
    if (Test-Path $guide) { New-Lnk (Join-Path (Get-Cat $c) "0-GUIDE Debutant - Lire en premier.lnk") $guide "" }
    $tplDir = Join-Path $Work 'templates'
    if (Test-Path $tplDir) { Add-Dossier $c "3-Script Templates (nc, carving, hash)" $tplDir "" }
    $cheat = Join-Path $Work 'CHEATSHEET.md'
    if (Test-Path $cheat) { New-Lnk (Join-Path (Get-Cat $c) "4-Cheatsheet - Techniques CTF.lnk") $cheat "" }
    Add-App $c "7-Zip - Archives and DOCX" "7-Zip*" "7zFM.exe" "https://www.7-zip.org/" ""
    Add-App $c "VirtualBox - Virtual Machine" "*VirtualBox*" "VirtualBox.exe" "https://www.virtualbox.org/wiki/Downloads" ""

    # 01 - Steganography (sorted by file type)
    $base = "01-Steganography${sep}Steganographie"
    $c = "$base\1-Images"
    Add-Cmd $c "ExifTool - Read Metadata" "exiftool image.jpg" "function exiftool { & exiftool.exe -a -u -ee -api Geolocation -c '%.13f' `@args; & '$Tools\exifgeo.ps1' `@args }; Write-Host 'Shows the ExifTool place name, then the city found online from the GPS coordinates'; exiftool -ver"
    if (Test-Path "$Tools\stegsolve.jar") { Add-Cmd $c "Stegsolve - Color Planes" "open your image with File then Open" "java -jar '$Tools\stegsolve.jar'" }
    else { Add-Missing $c "Stegsolve - Color Planes" "http://www.caesum.com/handbook/Stegsolve.jar" "Save Stegsolve.jar as $Tools\stegsolve.jar (needs Java)." }
    Add-Url $c "AperiSolve - Bit Planes and All-in-One" "https://www.aperisolve.com/"
    Add-Wsl $c "Zsteg - PNG and BMP LSB" "zsteg image.png" "zsteg --version"
    Add-Wsl $c "Steghide - JPG Hidden Data" "steghide extract -sf image.jpg" "steghide --version"

    $c = "$base\2-Audio"
    Add-App $c "Audacity - Audio Spectrogram" "*Audacity*" "Audacity.exe" "https://www.audacityteam.org/download/" "Track menu, then Spectrogram view."

    $c = "$base\3-Raw-File"
    Add-App $c "HxD - Hex Editor" "HxD*" "HxD*.exe" "https://mh-nexus.de/en/hxd/" "Check magic bytes (file headers) here."

    # 02 - Web Client
    $c = "02-Web-Client"
    Add-Url $c "Webhook.site - Blind XSS Callback" "https://webhook.site/"
    Add-Dossier $c "BeEF - Browser Exploitation" "$Tools\BeEF" "https://github.com/beefproject/beef"

    # 03 - Programming
    $c = "03-Programming${sep}Programmation"
    Add-VSCode $c
    Add-CyberChef $c
    Add-Url $c "regex101 - Regex Debugger" "https://regex101.com/"
    Add-Wsl $c "Pwntools - Network Scripting (Kali)" "from pwn import * then remote(host, port)" "pwn version"

    # 04 - Network (sorted by use case)
    $base = "04-Network${sep}Reseau"
    $c = "$base\1-Analyze-PCAP"
    Add-App $c "Wireshark - Packet Analysis" "*Wireshark*" "Wireshark.exe" "https://www.wireshark.org/download.html" ""
    Add-Wsl $c "Tshark - Packet CLI" "tshark -r capture.pcap -Y dns -T fields -e dns.qry.name" "tshark --version | head -n 1"
    if ($distro) {
        New-Lnk (Join-Path (Get-Cat $c) "Scapy - Decode Hex Frame.lnk") $psExe "-NoExit -ExecutionPolicy Bypass -File `"$Tools\decode_hex_frame.ps1`""
    } else {
        Add-Missing $c "Scapy - Decode Hex Frame" "" "No WSL distro found: install Kali first, then run the script again."
    }

    $c = "$base\2-Connect-and-Scan"
    Add-Wsl $c "Netcat - TCP Connections" "nc host port" "nc -h 2>&1 | head -n 3"
    Add-Cmd $c "Nmap - Port Scan" "nmap -sV -p- target" "nmap --version"
    Add-Cmd $c "Scapy - Packet Forging" "sniff(count=5) then packets.summary()" "scapy"

    $c = "$base\3-VoIP-and-IoT"
    Add-Wsl $c "SIPpts - SIP and VoIP Audit" "sippts exten -i HOST / sippts rcrack -i HOST" "sippts --version 2>&1 | head -n 1"
    Add-Wsl $c "Mosquitto - MQTT Client" "mosquitto_sub -h HOST -t '#' -v" "mosquitto_sub --help 2>&1 | head -n 1"

    $c = "$base\4-CAN-Bus"
    Add-Wsl $c "CAN-Utils - Automotive CAN" "candump vcan0 / cansend vcan0 18EAFFFA#DAFE00" "candump -h 2>&1 | head -n 3"

    # 05 - Web Server
    $c = "05-Web-Server${sep}Web-Serveur"
    Add-App $c "Burp - HTTP Proxy" "*Burp*" "BurpSuiteCommunity.exe" "https://portswigger.net/burp/communitydownload" ""
    Add-Wsl $c "Gobuster - Hidden Directories" "gobuster dir -u URL -w /usr/share/seclists/Discovery/Web-Content/common.txt" "gobuster version"
    Add-Wsl $c "ffuf - Web Fuzzing" "ffuf -u URL/FUZZ -w /usr/share/seclists/Discovery/Web-Content/common.txt" "ffuf -V"
    Add-Wsl $c "feroxbuster - Recursive Fuzzing" "feroxbuster -u URL -w /usr/share/seclists/Discovery/Web-Content/raft-medium-directories.txt" "feroxbuster --version"
    Add-Wsl $c "Nuclei - Known-CVE Scanner" "nuclei -u URL" "nuclei -version 2>&1 | head -n 1"
    Add-Wsl $c "Nikto - Web Server Scan" "nikto -h URL" "nikto -Version 2>&1 | head -n 1"
    Add-Cmd $c "SQLmap - SQL Injection" "sqlmap -u http://target/page?id=1 --dbs" "sqlmap --version"
    Add-Dossier $c "Payloads - Payload Library" "$Tools\PayloadsAllTheThings" "https://github.com/swisskyrepo/PayloadsAllTheThings"

    # 06 - Cryptanalysis (sorted by challenge type)
    $base = "06-Cryptanalysis${sep}Cryptanalyse"
    $c = "$base\1-Encoding-and-Ciphers"
    Add-CyberChef $c
    Add-Url $c "dCode - Classic Ciphers" "https://www.dcode.fr/"

    $c = "$base\2-Password-Cracking"
    Add-Wsl $c "Name-That-Hash - Identify a Hash" "nth -t 5f4dcc3b5aa765d61d8327deb882cf99" "nth --version 2>&1 | head -n 1"
    Add-Url $c "hashes.com - Online Lookup" "https://hashes.com/en/decrypt/hash"
    Add-Wsl $c "Hashcat - Crack Hashes" "" "printf '  1. echo 5f4dcc3b5aa765d61d8327deb882cf99 > hash.txt\n  2. hashcat -m 0 hash.txt /usr/share/wordlists/rockyou.txt\n       -m sets the hash type: 0=MD5  100=SHA1  1000=NTLM  1800=sha512crypt   (-a 3 = brute-force mode)\n  3. hashcat -m 0 hash.txt --show\n       re-shows a hash already cracked, does not re-crack it\n  4. rm hash.txt\n       cleanup once done; the cracked password stays cached in ~/.hashcat/hashcat.potfile,\n       delete that file too if you want --show to really forget it\n\n'; hashcat --version"
    Add-Wsl $c "John - Crack Passwords" "" "printf '  1. echo 5f4dcc3b5aa765d61d8327deb882cf99 > hash.txt\n  2. john --format=raw-md5 --wordlist=/usr/share/wordlists/rockyou.txt hash.txt\n       omit --format and John auto-detects the hash type (slower); --list=formats shows all names\n  3. john --show hash.txt\n       re-shows a hash already cracked, does not re-crack it\n  4. rm hash.txt\n       cleanup once done; the cracked password stays cached in ~/.john/john.pot,\n       delete that file too if you want --show to really forget it\n\n'; john --version 2>&1 | head -n 1"
    Add-Wsl $c "Wordlists - rockyou and SecLists" "ls /usr/share/wordlists" "ls /usr/share/wordlists | head -n 20"

    $c = "$base\3-RSA-and-Math"
    Add-Dossier $c "RsaCtfTool - Break RSA" "$Tools\RsaCtfTool" "https://github.com/RsaCtfTool/RsaCtfTool"
    if ($InstallSage) { Add-Wsl $c "SageMath - Math for Crypto" "sage then factor(N)" "sage" }

    # 07 - App Script
    $c = "07-App-Script"
    Add-Url $c "GTFOBins - Binary Exploits" "https://gtfobins.org/"
    Add-Dossier $c "PEASS - Privilege Escalation" "$Tools\PEASS-ng" "https://github.com/peass-ng/PEASS-ng"
    Add-Wsl $c "Kali - Linux Terminal" "sudo -l then find / -perm -4000 2>/dev/null" ""

    # 08 - Forensic (sorted by evidence type)
    $base = "08-Forensic${sep}Forensique"
    $c = "$base\1-Files-and-Carving"
    Add-Wsl $c "Strings - Extract Text" "strings -n 8 file" "strings --version | head -n 1"
    Add-Wsl $c "Binwalk - Embedded Files" "binwalk -e file" "binwalk --help | head -n 3"
    Add-Wsl $c "Foremost - File Carving" "foremost -i file -o out" "foremost -V"
    Add-App $c "HxD - Hex Editor" "HxD*" "HxD*.exe" "https://mh-nexus.de/en/hxd/" ""

    $c = "$base\2-Disk-and-RAM"
    Add-App $c "Autopsy - Disk Analysis" "Autopsy*" "autopsy64.exe" "https://www.autopsy.com/download/" ""
    Add-Dossier $c "Volatility - RAM Analysis" "$Tools\volatility3" "https://github.com/volatilityfoundation/volatility3"
    Add-Wsl $c "Sleuth Kit - Disk Images" "mmls disk.img then fls -r -o OFFSET disk.img" "fls -V 2>&1 | head -n 1"
    Add-Wsl $c "secretsdump - Dump SAM/NTDS Hashes" "impacket-secretsdump -sam SAM -system SYSTEM LOCAL" "impacket-secretsdump 2>&1 | head -n 1"

    $c = "$base\4-Locked-Archives"
    Add-Wsl $c "fcrackzip - Crack ZIP Password" "fcrackzip -u -D -p /usr/share/wordlists/rockyou.txt file.zip" "fcrackzip --version 2>&1 | head -n 1"
    Add-Wsl $c "pdfcrack - Crack PDF Password" "pdfcrack -f file.pdf -w /usr/share/wordlists/rockyou.txt" "pdfcrack 2>&1 | head -n 1"

    $c = "$base\3-Audio-and-Bluetooth"
    Add-Wsl $c "FFmpeg - Convert Raw Audio" "ffmpeg -f sbc -i flag.sbc flag.wav" "ffmpeg -version | head -n 1"
    Add-Wsl $c "Tshark - Extract Bluetooth Stream" "tshark -r capture.cfa --disable-protocol sbc -Y bta2dp -T fields -e data" "tshark --version | head -n 1"

    # 09 - Cracking / Reverse Engineering (sorted by platform + Game Hacking)
    $base = "09-Cracking${sep}Retro-ingenierie"
    $c = "$base\1-Decompilers-All-OS"
    Add-App $c "Ghidra - Decompile Code" "*Ghidra*" "ghidraRun.bat" "https://github.com/NationalSecurityAgency/ghidra/releases/latest" "Unzip it, then run ghidraRun.bat (needs Java 21)."
    Add-App $c "Cutter - Free Decompiler" "*Cutter*" "cutter.exe" "https://github.com/rizinorg/cutter/releases/latest" ""
    Add-Wsl $c "Radare2 - Reverse CLI" "r2 -A ./binary then afl" "r2 -v | head -n 1"
    Add-App $c "IDA - Disassemble Code" "IDA Free*" "ida.exe" "https://hex-rays.com/ida-free" "Free Hex-Rays account required: download and install it yourself."

    $c = "$base\2-Linux-Binaries"
    Add-Wsl $c "Strace - Syscall Tracing" "strace ./binary" "strace -V | head -n 1"
    Add-Wsl $c "Ltrace - Library Calls" "ltrace ./binary" "ltrace -V | head -n 1"

    $c = "$base\3-Windows-Binaries"
    Add-App $c "x64dbg - Windows Debugger" "*x64dbg*" "x96dbg.exe" "https://github.com/x64dbg/x64dbg/releases/latest" ""

    $c = "$base\4-Game-Hacking"
    Add-App $c "GDRE Tools - Godot Decompiler" "*gdre*" "gdre_tools.exe" "https://github.com/GDRETools/gdsdecomp/releases/latest" "Extract textures and .gd scripts from Godot games."
    Add-App $c "dnSpyEx - Unity and .NET Decompiler" "*dnSpy*" "dnSpy.exe" "https://github.com/dnSpyEx/dnSpy/releases/latest" "Decompile and edit Unity / C# assemblies."
    Add-Url $c "Cheat Engine - Memory Scanner" "https://www.cheatengine.org/"

    # 10 - App System
    $c = "10-App-System${sep}App-Systeme"
    Add-Wsl $c "GDB + pwndbg - Linux Debugger" "gdb ./binary then run" "gdb --version | head -n 1"
    Add-Wsl $c "Pwntools - Exploit Crafting (Kali)" "pwn checksec ./binary" "pwn version"
    Add-Wsl $c "Ropper - Find ROP Gadgets" "ropper -f ./binary --search 'pop rdi'" "ropper --version 2>&1 | head -n 1"

    # 11 - Realistic
    $c = "11-Realistic${sep}Realiste"
    Add-Wsl $c "Metasploit - Exploit Framework" "search CVE-2017-0144" "msfconsole"
    Add-Wsl $c "Searchsploit - Exploit Search" "searchsploit apache 2.4" "searchsploit -h | head -n 5"
    Add-Cmd $c "Nmap - Port Scan" "nmap -sV -p- target" "nmap --version"
    Add-App $c "Burp - HTTP Proxy" "*Burp*" "BurpSuiteCommunity.exe" "https://portswigger.net/burp/communitydownload" ""

    # 12 - Other (Mobile)
    $c = "12-Other${sep}Autres"
    Add-Wsl $c "Android - Reverse an APK (start here)" "" "echo 'Drop your .apk or .xapk into this Workspace folder first, then run this.'; echo 'It will unzip it if needed, run aapt + jadx + apktool in the right order,'; echo 'and tell you exactly where to look and in what order. Just answer the prompt below.'; echo; bash '$ToolsWsl/android_recon.sh'"

    # 13 - Hardware
    $c = "13-Hardware${sep}Electronique"
    if ($InstallHardware) {
        Add-App $c "Arduino IDE - Microcontrollers" "*Arduino*" "Arduino IDE.exe" "https://www.arduino.cc/en/software" ""
    }
    Add-Url $c "nRF Connect - Bluetooth BLE" "https://www.nordicsemi.com/Products/Development-tools/nRF-Connect-for-Desktop"
    Add-Cmd $c "Python BLE and Serial" "python -c 'import serial, bleak, plotly'" "python --version"
    Add-Wsl $c "AVR-Objdump - Arduino Firmware" "avr-objdump -d firmware.elf" "avr-objdump --version | head -n 1"

    Write-Host "Shortcuts in: $Racine" -ForegroundColor Green
    if ($manquants) { Write-Host "Missing (a .txt with the download link was created instead): $(($manquants | Select-Object -Unique) -join ', ')" -ForegroundColor Yellow }
    if (-not $distro) { Write-Host "No WSL distro found: Kali shortcuts will not work until Kali is installed (restart, then run the script again)." -ForegroundColor Yellow }
    Start-Process explorer.exe $Racine

    # ---------- Summary ----------
    Write-Host ""
    Write-Host "===== SUMMARY =====" -ForegroundColor Green
    Write-Host "Installed : $($ok -join ', ')"
    Write-Host "Already   : $($deja -join ', ')"
    if ($echec) { Write-Host "Failed    : $($echec -join ', ')" -ForegroundColor Red }
    if ($sacOn -and $echec) { Write-Host "Smart App Control is on: failures above may come from blocked unsigned installers." -ForegroundColor Yellow }
    if ($sacWasOn) {
        Write-Host ""
        Write-Host "Smart App Control was on before the script. Turn it back on now:" -ForegroundColor Yellow
        Write-Host "Windows Security, App and browser control, Smart App Control settings, then On." -ForegroundColor Yellow
        Write-Host "Warning: once it is on again, unsigned tools (ExifTool, x64dbg, Cutter...) may be blocked at launch." -ForegroundColor Yellow
        Start-Process "windowsdefender://appbrowser" -ErrorAction SilentlyContinue
    }
}
catch {
    Write-Host ""
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    try { Stop-Transcript | Out-Null } catch {}
    Write-Host ""
    Read-Host "Press Enter to close"
}
