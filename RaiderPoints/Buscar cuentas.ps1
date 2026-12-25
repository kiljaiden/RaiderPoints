# RaiderPoints - busca en WTF las cuentas y personajes que han usado RaiderPoints y se los deja preparados al addon.
# Solo LEE los archivos de RaiderPoints en WTF\Account (y la lista de jugadores conocidos de otros clientes de la misma carpeta) y solo ESCRIBE Cuentas.lua en la carpeta del addon.
# No envia nada a ningun sitio, no abre otros archivos de WTF y no guarda los nombres de tus cuentas.
# Creado por Don Arequipa - Lider de la Comunidad Wargames.
param([switch]$Callado)
$ErrorActionPreference = 'Stop'
$addon = Split-Path -Parent $MyInvocation.MyCommand.Path
$wtf = Join-Path $addon '..\..\..\WTF\Account'
function Decir($t) { if (-not $Callado) { Write-Host $t } }
if (-not (Test-Path -LiteralPath $wtf)) { Decir 'No encuentro la carpeta WTF\Account junto a este juego.'; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
$inicio = Get-Date '1970-01-01T00:00:00Z'

# el archivo guardado es «NOMBRE = { ... }»: se envuelve en una funcion con esa variable como local
function Trozo($ruta, $variable) {
    $f = Get-Item -LiteralPath $ruta
    if ($f.Length -gt 8MB) { return $null }
    $t = [IO.File]::ReadAllText($f.FullName, $utf8).Trim()
    if (-not ($t.StartsWith("$variable = {") -and $t.EndsWith('}'))) { return $null }
    $hora = [int64]($f.LastWriteTimeUtc - $inicio.ToUniversalTime()).TotalSeconds
    return "(function() local $variable`n$t`nreturn $variable, $hora end)()"
}
function Texto($s) { return '"' + $s.Replace('\', '\\').Replace('"', '\"') + '"' }

$sal = New-Object System.Text.StringBuilder
[void]$sal.Append("-- Generado por «Buscar cuentas». No compartas este archivo: lleva los datos de tus personajes.`nRaiderPoints = RaiderPoints or {}`nlocal A = {}`nRaiderPoints.archivos = A`n")
$cuentas = 0; $total = 0
foreach ($c in Get-ChildItem -LiteralPath $wtf | Where-Object { $_.PSIsContainer -and $_.Name -ne 'SavedVariables' }) {
    $suyos = @()
    foreach ($r in Get-ChildItem -LiteralPath $c.FullName | Where-Object { $_.PSIsContainer -and $_.Name -ne 'SavedVariables' }) {
        foreach ($p in Get-ChildItem -LiteralPath $r.FullName | Where-Object { $_.PSIsContainer }) {
            $a = Join-Path $p.FullName 'SavedVariables\RaiderPoints.lua'
            if (Test-Path -LiteralPath $a) {
                $t = Trozo $a 'RaiderPointsCharDB'
                if ($t) { $suyos += "C.p[#C.p + 1] = { reino = $(Texto $r.Name), nombre = $(Texto $p.Name), $t }"; Decir ("  {0} ({1})" -f $p.Name, $r.Name) }
            }
        }
    }
    if ($suyos.Count -eq 0) { continue }
    $cuentas++; $total += $suyos.Count
    [void]$sal.Append("do local C = { p = {} }; A[#A + 1] = C`n")
    $db = Join-Path $c.FullName 'SavedVariables\RaiderPoints.lua'
    if (Test-Path -LiteralPath $db) { $t = Trozo $db 'RaiderPointsDB'; if ($t) { [void]$sal.Append("C.db = $t`n") } }
    [void]$sal.Append(($suyos -join "`n") + "`nend`n")
}
# Otros clientes del juego junto a este y con el mismo reino: solo la lista de jugadores conocidos, para el ranking.
# Sus personajes no se cogen: tienen sus propios puntos y al mezclarlos se pisarian.
$raiz = (Resolve-Path -LiteralPath (Join-Path $addon '..\..\..')).Path
$reinos = @(Get-ChildItem -LiteralPath $wtf | Where-Object { $_.PSIsContainer } | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName } | Where-Object { $_.PSIsContainer -and $_.Name -ne 'SavedVariables' } | ForEach-Object { $_.Name } | Select-Object -Unique)
foreach ($otro in Get-ChildItem -LiteralPath (Split-Path -Parent $raiz) | Where-Object { $_.PSIsContainer -and $_.FullName -ne $raiz }) {
    $w = Join-Path $otro.FullName 'WTF\Account'
    if (-not (Test-Path -LiteralPath $w)) { continue }
    foreach ($c in Get-ChildItem -LiteralPath $w | Where-Object { $_.PSIsContainer }) {
        if (-not (Get-ChildItem -LiteralPath $c.FullName | Where-Object { $_.PSIsContainer -and $reinos -contains $_.Name })) { continue }
        foreach ($v in @('RaiderPoints', 'RaiderPointsDB'), @('RaidPoints', 'RaidPointsLiteDB')) {
            $db = Join-Path $c.FullName "SavedVariables\$($v[0]).lua"
            if (Test-Path -LiteralPath $db) { $t = Trozo $db $v[1]; if ($t) { [void]$sal.Append("do local db = $t`nA[#A + 1] = { p = {}, db = { cache = db and db.cache } } end`n") } }
        }
    }
}
$destino = Join-Path $addon 'Cuentas.lua'
[IO.File]::WriteAllText("$destino.tmp", $sal.ToString(), $utf8)
Move-Item -LiteralPath "$destino.tmp" -Destination $destino -Force
Decir ''
Decir ("{0} personajes de {1} cuentas. Entra al juego, o escribe /reload si ya estas dentro." -f $total, $cuentas)
