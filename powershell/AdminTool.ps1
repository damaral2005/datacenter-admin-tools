# =============================================================================
#  Herramienta de Administracion de Data Center - Version POWERSHELL
#  Universidad Icesi - Sistemas Operacionales - Proyecto Final
#
#  Uso (en una consola de PowerShell, preferiblemente como Administrador):
#     powershell -ExecutionPolicy Bypass -File .\AdminTool.ps1
# =============================================================================

$ErrorActionPreference = 'Stop'

# Carga de modulos. Cada opcion del menu vive en su propio archivo para que
# cada integrante del equipo trabaje en un archivo distinto (sin conflictos).
$LibDir = Join-Path $PSScriptRoot 'lib'
. (Join-Path $LibDir 'Common.ps1')
. (Join-Path $LibDir 'Op1-Usuarios.ps1')         # Opcion 1
. (Join-Path $LibDir 'Op2-Discos.ps1')           # Opcion 2
. (Join-Path $LibDir 'Op3-ArchivosGrandes.ps1')  # Opcion 3
. (Join-Path $LibDir 'Op4-Memoria.ps1')          # Opcion 4
. (Join-Path $LibDir 'Op5-Backup.ps1')           # Opcion 5

# Lee la opcion del menu. Se usa [Console]::ReadLine() en lugar de Read-Host
# porque devuelve $null cuando se acaba la entrada (Ctrl+D / entrada
# redirigida); con Read-Host el bucle while quedaria girando para siempre.
function Read-MenuOption {
    param([string]$Prompt)
    Write-Host $Prompt -NoNewline
    $linea = [Console]::ReadLine()
    if ($null -eq $linea) { return $null }
    if ([Console]::IsInputRedirected) { Write-Host $linea }   # eco al leer de un archivo
    return $linea
}

function Show-Menu {
    Clear-Host
    Write-Host ''
    Write-Host '  ================================================================' -ForegroundColor Cyan
    Write-Host '         HERRAMIENTA DE ADMINISTRACION DE DATA CENTER' -ForegroundColor Cyan
    Write-Host '                     (version PowerShell)' -ForegroundColor Cyan
    Write-Host '  ================================================================' -ForegroundColor Cyan
    Write-Host ''
    Write-Host ("   Equipo: {0}   |   Usuario: {1}   |   {2}" -f $env:COMPUTERNAME, $env:USERNAME, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    Write-Host ''
    Write-Host '   1) Usuarios del sistema y su ultimo ingreso (login)'
    Write-Host '   2) Filesystems / discos conectados (tamano y espacio libre)'
    Write-Host '   3) Los 10 archivos mas grandes de un disco / filesystem'
    Write-Host '   4) Memoria libre y swap en uso'
    Write-Host '   5) Copia de seguridad (backup) de un directorio a una USB'
    Write-Host '   0) Salir'
    Write-Host ''
}

while ($true) {
    Show-Menu
    $option = Read-MenuOption '   Seleccione una opcion [0-5]: '
    if ($null -eq $option) { Write-Host ''; Write-Info 'Fin de la entrada. Hasta luego.'; return }
    try {
        switch ($option.Trim()) {
            '1' { Invoke-Opcion1Usuarios }
            '2' { Invoke-Opcion2Discos }
            '3' { Invoke-Opcion3ArchivosGrandes }
            '4' { Invoke-Opcion4Memoria }
            '5' { Invoke-Opcion5Backup }
            '0' { Write-Host ''; Write-Info 'Hasta luego.'; return }
            default { Write-Aviso "Opcion invalida: '$option'. Intente de nuevo." }
        }
    }
    catch {
        # Ningun error de una opcion debe cerrar el programa.
        Write-Fallo $_.Exception.Message
    }
    Wait-Enter
}
