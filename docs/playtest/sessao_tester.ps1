param(
    [string]$Code = '',
    [string]$Station = '',
    [switch]$Once,
    [switch]$AssumeYes
)
$ErrorActionPreference = 'Stop'
$ExportedGame = Join-Path $PSScriptRoot 'jogo\P2D.exe'
$UserData = if ($env:P2D_USERDATA) { $env:P2D_USERDATA } else { Join-Path $env:APPDATA 'P2D' }
$OutDir = if ($env:P2D_OUT) { $env:P2D_OUT } else { Join-Path $PSScriptRoot 'dados' }
$StationFile = Join-Path $PSScriptRoot 'posto.txt'
$InProgressFile = Join-Path $OutDir '_em_curso.txt'
$FormUrlFile = Join-Path $PSScriptRoot 'formulario_url.txt'
$CodePlaceholder = 'CODIGO'
$MovedFiles = @('deaths_log.csv', 'offers_log.csv', 'events_log.csv', 'settings.cfg')
$SaveFilter = 'save*.cfg'
$GameLog = 'logs\godot.log'
$Receiver = 'Joka'
$Stations = [ordered]@{
    'Joka'      = @(1, 9)
    'von Hafe'  = @(10, 19)
    'Verissimo' = @(20, 29)
    'Cisco'     = @(30, 39)
    'Sofia'     = @(40, 49)
}
$script:BeforeDir = ''

function Read-YesNo([string]$Question) {
    if ($AssumeYes) { return $true }
    while ($true) {
        $answer = (Read-Host "$Question (S/N)").Trim().ToUpper()
        if ($answer -eq 'S') { return $true }
        if ($answer -eq 'N') { return $false }
    }
}

function Wait-Enter([string]$Prompt) {
    if (-not $AssumeYes) { Read-Host $Prompt | Out-Null }
}

function Resolve-Game {
    if ($env:P2D_GAME) { return @{ Path = $env:P2D_GAME; Args = $env:P2D_GAME_ARGS } }
    if (Test-Path -LiteralPath $ExportedGame) { return @{ Path = $ExportedGame; Args = '' } }
    Write-Host "Nao encontro o jogo em $ExportedGame." -ForegroundColor Yellow
    exit 1
}

function Read-Station {
    $name = $Station
    if (-not $name -and (Test-Path -LiteralPath $StationFile)) {
        $saved = @(Get-Content -LiteralPath $StationFile)
        if ($saved.Count -ge 2 -and $saved[1].Trim() -eq $env:COMPUTERNAME) {
            $name = $saved[0].Trim()
        } else {
            Write-Host 'O posto.txt veio de outro PC.' -ForegroundColor Yellow
        }
    }
    if ($name -and $Stations.Contains($name)) { return $name }
    if ($name) { Write-Host "Posto desconhecido: $name." -ForegroundColor Yellow }
    $names = @($Stations.Keys)
    Write-Host 'Quem esta a correr este PC?'
    for ($i = 0; $i -lt $names.Count; $i++) {
        $range = $Stations[$names[$i]]
        Write-Host "  $($i + 1)) $($names[$i]) (P$($range[0]) a P$($range[1]))"
    }
    while ($true) {
        $answer = (Read-Host "Numero de 1 a $($names.Count)").Trim()
        $index = 0
        if ([int]::TryParse($answer, [ref]$index) -and $index -ge 1 -and $index -le $names.Count) {
            $name = $names[$index - 1]
            Set-Content -LiteralPath $StationFile -Value @($name, $env:COMPUTERNAME) -Encoding ASCII
            return $name
        }
    }
}

function Get-NextCode([int[]]$Range) {
    for ($n = $Range[0]; $n -le $Range[1]; $n++) {
        if (-not (Test-Path -LiteralPath (Join-Path $OutDir "P$n"))) { return "P$n" }
    }
    return ''
}

function Format-Code([string]$Answer) {
    $text = $Answer.Trim().ToUpper()
    if ($text -match '^P(\d{1,3})$') { return "P$([int]$Matches[1])" }
    return $text
}

function Test-InRange([string]$Answer, [int[]]$Range) {
    if ($Answer -notmatch '^P(\d{1,3})$') { return $false }
    $n = [int]$Matches[1]
    return $n -ge $Range[0] -and $n -le $Range[1]
}

function Read-Code([int[]]$Range) {
    if ($Code) {
        $given = Format-Code $Code
        if ($given -eq 'TESTE' -or (Test-InRange $given $Range)) { return $given }
        Write-Host "Codigo fora da gama deste PC: $given." -ForegroundColor Yellow
        exit 1
    }
    while ($true) {
        $next = Get-NextCode $Range
        $offer = if ($next) { "Enter = $next" } else { "a gama P$($Range[0]) a P$($Range[1]) acabou" }
        $answer = Format-Code (Read-Host "Codigo do jogador ($offer; TESTE para ensaiar; Q para sair)")
        if ($answer -eq 'Q') { return '' }
        if (-not $answer -and $next) { return $next }
        if ($answer -eq 'TESTE' -or (Test-InRange $answer $Range)) { return $answer }
        Write-Host "Este PC da os codigos P$($Range[0]) a P$($Range[1]), ou TESTE." -ForegroundColor Yellow
    }
}

function Get-FormUrl([string]$TesterCode) {
    if (-not (Test-Path -LiteralPath $FormUrlFile)) { return '' }
    $line = Get-Content -LiteralPath $FormUrlFile | Where-Object { $_.Trim() -match '^https?://' } |
        Select-Object -First 1
    if (-not $line) { return '' }
    return $line.Trim().Replace($CodePlaceholder, $TesterCode)
}

function Get-SessionFiles {
    if (-not (Test-Path -LiteralPath $UserData)) { return @() }
    $files = @($MovedFiles | ForEach-Object { Join-Path $UserData $_ } |
        Where-Object { Test-Path -LiteralPath $_ })
    $files += @(Get-ChildItem -LiteralPath $UserData -Filter $SaveFilter -File | ForEach-Object { $_.FullName })
    return $files
}

function Move-SessionFiles([string]$Destination) {
    $files = @(Get-SessionFiles)
    New-Item -ItemType Directory -Path $Destination | Out-Null
    foreach ($file in $files) { Move-Item -LiteralPath $file -Destination $Destination }
    $log = Join-Path $UserData $GameLog
    if (Test-Path -LiteralPath $log) { Copy-Item -LiteralPath $log -Destination $Destination }
    return $files.Count
}

function Get-Stamp([datetime]$When) { return $When.ToString('yyyy-MM-dd_HHmmss') }

function Show-Code([string]$TesterCode) {
    Write-Host ''
    Write-Host "    CODIGO DO JOGADOR: $TesterCode" -ForegroundColor Cyan
    Write-Host ''
}

function Start-Session([hashtable]$Game, [string]$TesterCode, [string]$StationName) {
    if (Test-Path -LiteralPath (Join-Path $OutDir $TesterCode)) {
        Write-Host "Atencao: o $TesterCode ja tem uma sessao. Esta fica numa pasta nova." -ForegroundColor Yellow
    }
    if ($TesterCode -ne 'TESTE') {
        Show-Code $TesterCode
        $formUrl = Get-FormUrl $TesterCode
        if ($formUrl -and -not $env:P2D_NO_OPEN) {
            Start-Process $formUrl
            Write-Host 'O formulario abriu no browser, com o codigo ja escrito.'
            Write-Host 'O jogador le o codigo QR da pagina com o telemovel (no Edge: botao direito na pagina >'
            Write-Host 'Criar codigo QR para esta pagina). Sem telemovel, responde neste browser.'
        } elseif ($formUrl) {
            Write-Host "Formulario: $formUrl"
        } else {
            Write-Host "Sem link em formulario_url.txt: o jogador abre o formulario e escreve $TesterCode na pergunta 2." -ForegroundColor Yellow
        }
        Wait-Enter 'Quando o jogador chegar a seccao STOP HERE AND PLAY, carrega Enter para abrir o jogo'
    }
    $loose = @(Get-SessionFiles)
    if ($loose.Count -gt 0) {
        $looseDir = Join-Path $OutDir ('_soltos_' + (Get-Stamp (Get-Date)))
        Move-SessionFiles $looseDir | Out-Null
        Write-Host "$($loose.Count) ficheiro(s) do jogo apareceram fora das sessoes e foram para $looseDir." -ForegroundColor Yellow
    }
    $start = Get-Date
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
    @($TesterCode, $start.ToString('s')) | Set-Content -LiteralPath $InProgressFile -Encoding ASCII
    Write-Host 'Jogo aberto: New Game, um slot, Normal. Esta janela espera que o jogo feche.'
    $process = if ($Game.Args) {
        Start-Process -FilePath $Game.Path -ArgumentList $Game.Args -PassThru -Wait
    } else {
        Start-Process -FilePath $Game.Path -PassThru -Wait
    }
    $end = Get-Date
    $destination = Join-Path (Join-Path $OutDir $TesterCode) (Get-Stamp $start)
    $moved = Move-SessionFiles $destination
    $modified = ''
    if (Test-Path -LiteralPath $Game.Path) { $modified = (Get-Item -LiteralPath $Game.Path).LastWriteTime.ToString('s') }
    @(
        "codigo=$TesterCode"
        "posto=$StationName"
        "inicio=$($start.ToString('s'))"
        "fim=$($end.ToString('s'))"
        "minutos=$([math]::Round(($end - $start).TotalMinutes, 1))"
        "jogo=$($Game.Path) $($Game.Args)"
        "jogo_modificado=$modified"
        "codigo_de_saida=$($process.ExitCode)"
    ) | Set-Content -LiteralPath (Join-Path $destination 'sessao.txt') -Encoding ASCII
    Remove-Item -LiteralPath $InProgressFile
    Write-Host "$moved ficheiro(s) do jogo em $destination"
    if ($moved -eq 0) { Write-Host 'O jogo nao gravou nada.' -ForegroundColor Yellow }
    if ($TesterCode -ne 'TESTE') {
        Show-Code $TesterCode
        Write-Host 'O jogador volta ao formulario no telemovel, carrega Next e responde logo, sem conversar antes.'
        Wait-Enter 'Quando o formulario estiver enviado e a conversa final acabar, carrega Enter'
    }
}

function Save-InterruptedSession([string]$StationName) {
    if (-not (Test-Path -LiteralPath $InProgressFile)) { return }
    $saved = @(Get-Content -LiteralPath $InProgressFile)
    $testerCode = $saved[0].Trim()
    $destination = Join-Path (Join-Path $OutDir $testerCode) ((Get-Stamp (Get-Date)) + '_recuperada')
    $moved = Move-SessionFiles $destination
    @(
        "codigo=$testerCode"
        "posto=$StationName"
        "inicio=$($saved[1].Trim())"
        'fim=desconhecido: a janela do lancador fechou durante a sessao'
    ) | Set-Content -LiteralPath (Join-Path $destination 'sessao.txt') -Encoding ASCII
    Remove-Item -LiteralPath $InProgressFile
    Write-Host "A sessao do $testerCode ficou a meio. $moved ficheiro(s) recuperados para $destination." -ForegroundColor Yellow
}

function Save-ReturnZip([string]$StationName) {
    if ($StationName -eq $Receiver -or -not (Test-Path -LiteralPath $OutDir)) { return }
    $players = @(Get-ChildItem -LiteralPath $OutDir -Directory | Where-Object { $_.Name -match '^P\d+$' })
    if ($players.Count -eq 0) { return }
    if (-not (Read-YesNo "Criar o zip com os dados dos $($players.Count) jogador(es) para o $Receiver?")) { return }
    $zip = Join-Path $PSScriptRoot ('playtest_' + ($StationName -replace '\s', '') + '_' + (Get-Stamp (Get-Date)) + '.zip')
    Compress-Archive -Path @($players | ForEach-Object { $_.FullName }) -DestinationPath $zip
    Write-Host "Zip pronto: $zip"
    Write-Host "Manda-o ao $Receiver. Tem so as pastas dos jogadores: os teus saves e o TESTE ficam de fora."
}

function Restore-OwnFiles {
    if (-not $script:BeforeDir -or -not (Test-Path -LiteralPath $script:BeforeDir)) { return }
    $files = @(Get-ChildItem -LiteralPath $script:BeforeDir -File |
        Where-Object { $_.Name -eq 'settings.cfg' -or $_.Name -like $SaveFilter })
    if ($files.Count -eq 0) { return }
    if (-not (Read-YesNo "Repor os teus $($files.Count) ficheiro(s) do jogo de antes das sessoes (saves e opcoes)?")) {
        Write-Host "Ficam em $($script:BeforeDir)."
        return
    }
    $kept = 0
    foreach ($file in $files) {
        $target = Join-Path $UserData $file.Name
        if (Test-Path -LiteralPath $target) { $kept++; continue }
        Move-Item -LiteralPath $file.FullName -Destination $target
    }
    Write-Host "$($files.Count - $kept) ficheiro(s) de volta a $UserData. Os registos antigos ficam em $($script:BeforeDir)."
    if ($kept -gt 0) { Write-Host "$kept ficaram em $($script:BeforeDir): ja havia um com o mesmo nome." -ForegroundColor Yellow }
}

Write-Host '== Playtest O Deus!: Game QA Pitch de CDJ =='
$game = Resolve-Game
$stationName = Read-Station
$range = $Stations[$stationName]
Write-Host "Este PC: $stationName, codigos P$($range[0]) a P$($range[1]). Para mudar, apaga o posto.txt."
Write-Host "Jogo: $($game.Path) $($game.Args)"
if (-not (Get-FormUrl 'P0')) {
    Write-Host 'Sem link do formulario em formulario_url.txt.' -ForegroundColor Yellow
}
Save-InterruptedSession $stationName
$leftovers = @(Get-SessionFiles)
if ($leftovers.Count -gt 0) {
    Write-Host "Ha $($leftovers.Count) ficheiro(s) do jogo sem codigo em ${UserData}:"
    $leftovers | ForEach-Object { Write-Host "  $(Split-Path $_ -Leaf)" }
    if (-not (Read-YesNo 'Guardar em dados\_antes_<hora> antes de comecar? (o jogo arranca limpo; no fim podes repo-los)')) {
        Write-Host 'Nada mudou. Sem isto, os dados dos jogadores misturam-se com estes.'
        exit 1
    }
    $script:BeforeDir = Join-Path $OutDir ('_antes_' + (Get-Stamp (Get-Date)))
    $moved = Move-SessionFiles $script:BeforeDir
    Write-Host "$moved ficheiro(s) guardados em $($script:BeforeDir)."
}
do {
    $testerCode = Read-Code $range
    if (-not $testerCode) { break }
    Start-Session $game $testerCode $stationName
} while (-not ($Once -or $Code))
Save-ReturnZip $stationName
Restore-OwnFiles
Write-Host 'Fim das sessoes.'
