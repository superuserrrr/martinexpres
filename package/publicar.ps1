[CmdletBinding()]
param(
    [ValidateSet('x64','x86','both')][string]$Arch='both',
    [switch]$Familiar,
    [switch]$Firmar,
    [string]$Salida
)
$ErrorActionPreference='Stop'
$flags=@((Join-Path $PSScriptRoot 'release.py'), '--arch', $Arch)
if ($Familiar) { $flags+='--private' }
if ($Firmar) { $flags+='--signed' }
if ($Salida) { $flags+=@('--output', $Salida) }
if (Get-Command py.exe -ErrorAction SilentlyContinue) {
    & py.exe -3 @flags
} elseif (Get-Command python.exe -ErrorAction SilentlyContinue) {
    & python.exe @flags
} else { throw 'Instala Python 3.10 o posterior.' }
if ($LASTEXITCODE -ne 0) { throw 'No se ha completado la distribución de Windows.' }
