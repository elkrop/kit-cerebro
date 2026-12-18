# Prepara una maquina Windows para el segundo cerebro.
# Se puede ejecutar varias veces: cada paso comprueba si ya esta hecho.
#
#   powershell -ExecutionPolicy Bypass -File $HOME\cerebro\cerebro\sistema\setup.ps1
#
# Requisitos: Git for Windows (trae Git Bash, con el que corren los hooks), GitHub CLI (gh)
# con sesion iniciada, jq no hace falta aqui. Llegar al servidor del repo privado.
# (Sin acentos a proposito: PowerShell 5.1 lee mal UTF-8 sin BOM.)
#
# Regla para Windows PowerShell 5.1: ningun programa nativo (ssh, git, gh...) lleva
# 2> ni *> directamente; con ErrorActionPreference=Stop su stderr se vuelve error y
# el script aborta. Esas llamadas van envueltas en cmd /c "... 2>nul".

$ErrorActionPreference = 'Stop'
# Recoge programas instalados despues de abrir esta ventana (p. ej. gh recien instalado)
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$Base    = Join-Path $HOME 'cerebro'
$Aqui    = $PSScriptRoot
$SshDir  = Join-Path $HOME '.ssh'
$Key     = Join-Path $SshDir 'id_ed25519_cerebro'
$Maquina = "$($env:COMPUTERNAME.ToLower())-windows"

function Ok($m)    { Write-Host "  [ok] $m" -ForegroundColor Green }
function Paso($m)  { Write-Host ""; Write-Host "> $m" -ForegroundColor Cyan }
function Fallo($m) { Write-Host "  [x] $m" -ForegroundColor Red; exit 1 }
function EscribeUtf8($ruta, $texto) { [IO.File]::WriteAllText($ruta, $texto, (New-Object Text.UTF8Encoding($false))) }
function LeeUtf8($ruta) { [IO.File]::ReadAllText($ruta, [Text.Encoding]::UTF8) }

# Lee cerebro.conf (formato CLAVE="valor")
$Conf = @{}
foreach ($l in (LeeUtf8 (Join-Path $Aqui 'cerebro.conf')) -split "`n") {
    if ($l -match '^\s*([A-Z_]+)="(.*)"\s*$') { $Conf[$Matches[1]] = $Matches[2] }
}
$Nombre = $Conf['NOMBRE']; $RepoGitHub = $Conf['REPO_GITHUB']; $PrivadoUrl = $Conf['PRIVADO_URL']

Paso 'Herramientas'
$falta = @('git', 'gh', 'ssh', 'ssh-keygen') | Where-Object { -not (Get-Command $_ -ErrorAction SilentlyContinue) }
if ($falta) { Fallo "Faltan: $($falta -join ', '). Instala con: winget install Git.Git GitHub.cli" }
Ok 'git, gh, ssh'

Paso 'GitHub'
cmd /c "gh auth status >nul 2>&1"
if ($LASTEXITCODE -ne 0) { Fallo 'Inicia sesion primero: gh auth login --hostname github.com --git-protocol https --web' }
gh auth setup-git
if (-not (cmd /c "git config --global user.name 2>nul"))  { git config --global user.name  (Read-Host '  Tu nombre para git') }
if (-not (cmd /c "git config --global user.email 2>nul")) { git config --global user.email (Read-Host '  Tu email para git') }
Ok "sesion de gh; identidad de git: $(git config --global user.name) <$(git config --global user.email)>"

Paso 'Repo general'
New-Item -ItemType Directory -Force $Base | Out-Null
if (Test-Path "$Base\cerebro\.git") { Ok 'cerebro ya clonado' } else { gh repo clone $RepoGitHub "$Base\cerebro" -- -q; Ok 'cerebro clonado' }

Paso 'Repo privado'
if (Test-Path "$Base\cerebro-privado\.git") { Ok 'cerebro-privado ya clonado' }
elseif (-not $PrivadoUrl) {
    Write-Host '  ! cerebro-privado es solo local (PRIVADO_URL vacio en cerebro.conf). Esta maquina tendra solo la parte general.'
} else {
    New-Item -ItemType Directory -Force $SshDir | Out-Null
    if (Test-Path $Key) { Ok "ya existe $Key" } else {
        ssh-keygen -q -t ed25519 -f $Key -N '""' -C "$Maquina-cerebro"
        Ok "creada $Key"
    }
    # git ejecuta GIT_SSH_COMMAND con el sh de Git for Windows: ruta al estilo Unix
    $env:GIT_SSH_COMMAND = 'ssh -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new -i ~/.ssh/id_ed25519_cerebro'
    cmd /c "git ls-remote $PrivadoUrl >nul 2>&1"
    if ($LASTEXITCODE -eq 0) {
        git clone -q $PrivadoUrl "$Base\cerebro-privado"
        git -C "$Base\cerebro-privado" config core.sshCommand 'ssh -i ~/.ssh/id_ed25519_cerebro'
        Ok 'cerebro-privado clonado'
    } else {
        Write-Host ''
        Write-Host '  El servidor privado todavia no acepta esta maquina. Anade esta clave publica:'
        Write-Host ''
        Write-Host "    $((Get-Content "$Key.pub" -Raw).Trim())"
        Write-Host ''
        Write-Host "  - Forgejo/Gitea: Ajustes > Claves SSH/GPG > Anadir clave (titulo: $Maquina)"
        Write-Host '  - Repo bare por SSH: anadela a ~/.ssh/authorized_keys del servidor'
        Fallo 'Despues vuelve a ejecutar este script. (Si ya la anadiste: estas en casa o con la VPN?)'
    }
}

function AnadeGuia($ruta, $agente) {
    New-Item -ItemType Directory -Force (Split-Path $ruta) | Out-Null
    $previo = if (Test-Path $ruta) { LeeUtf8 $ruta } else { '' }
    if ($previo.Contains("Segundo cerebro de $Nombre")) { Ok "$ruta ya apunta al cerebro"; return }
    $guia = (LeeUtf8 "$Base\cerebro\sistema\agente-global.md").Replace('claude-code@', "$agente@")
    if ($previo) { $previo += "`n" }
    EscribeUtf8 $ruta ($previo + $guia)
    Ok $ruta
}

Paso 'Claude Code'
AnadeGuia (Join-Path $HOME '.claude\CLAUDE.md') 'claude-code'
$S = Join-Path $HOME '.claude\settings.json'
$cfg = if ((Test-Path $S) -and (Get-Item $S).Length -gt 0) { LeeUtf8 $S | ConvertFrom-Json } else { New-Object psobject }
if (-not $cfg.PSObject.Properties['hooks']) { $cfg | Add-Member -NotePropertyName hooks -NotePropertyValue (New-Object psobject) }
$cambio = $false
foreach ($par in @(@('SessionStart', 'pull'), @('SessionEnd', 'push'))) {
    $ev = $par[0]; $cmd = "bash ~/cerebro/cerebro/sistema/cerebro-sync.sh $($par[1])"
    $lista = @(); if ($cfg.hooks.PSObject.Properties[$ev]) { $lista = @($cfg.hooks.$ev) }
    if (-not ($lista | ForEach-Object { $_.hooks } | Where-Object { $_.command -eq $cmd })) {
        $lista += [pscustomobject]@{ hooks = @([pscustomobject]@{ type = 'command'; command = $cmd; shell = 'bash'; timeout = 60 }) }
        $cfg.hooks | Add-Member -NotePropertyName $ev -NotePropertyValue $lista -Force
        $cambio = $true
    }
}
if ($cambio) {
    if (Test-Path $S) { Copy-Item $S "$S.antes-cerebro" -Force }
    EscribeUtf8 $S ($cfg | ConvertTo-Json -Depth 20)
}
Ok 'hooks de inicio y cierre en ~/.claude/settings.json (se ejecutan con Git Bash)'

Paso 'Codex (si lo usas)'
AnadeGuia (Join-Path $HOME '.codex\AGENTS.md') 'codex'

Paso 'Prueba'
$bash = Join-Path (Split-Path (Split-Path (Get-Command git).Source)) 'bin\bash.exe'
if (Test-Path $bash) { & $bash -lc 'bash ~/cerebro/cerebro/sistema/cerebro-sync.sh pull' } else { Write-Host '  (no encuentro Git Bash para probar; abre Claude Code y mira la linea "Cerebro (pull)")' }
Write-Host ''
Write-Host "Listo. Pidele a Claude que apunte esta maquina ($Maquina) en sistema/segundo-cerebro.md."
