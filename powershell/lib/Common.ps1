# =============================================================================
# Common.ps1 - Funciones utilitarias compartidas por todas las opciones.
# Este archivo es cargado (dot-source) por AdminTool.ps1. No se ejecuta solo.
# =============================================================================

# Imprime un encabezado de seccion.
function Write-Header {
    param([Parameter(Mandatory)][string]$Title)
    $line = '=' * 66
    Write-Host ''
    Write-Host $line -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host $line -ForegroundColor Cyan
}

function Write-Info  { param([string]$Message) Write-Host "[INFO] $Message"  -ForegroundColor Green }
function Write-Aviso { param([string]$Message) Write-Host "[AVISO] $Message" -ForegroundColor Yellow }
function Write-Fallo { param([string]$Message) Write-Host "[ERROR] $Message" -ForegroundColor Red }

# Pausa hasta que el usuario presione ENTER.
function Wait-Enter {
    Write-Host ''
    [void](Read-Host 'Presione ENTER para volver al menu')
}

# Formatea un numero de bytes con separador de miles.  123456789 -> 123,456,789
function Format-Bytes {
    param([Parameter(Mandatory)][double]$Bytes)
    return ([long]$Bytes).ToString('N0', [System.Globalization.CultureInfo]::InvariantCulture)
}

# Convierte bytes a una representacion legible.  1073741824 -> 1.00 GB
function ConvertTo-HumanSize {
    param([Parameter(Mandatory)][double]$Bytes)
    $units = 'B', 'KB', 'MB', 'GB', 'TB', 'PB'
    $i = 0
    while ($Bytes -ge 1024 -and $i -lt $units.Count - 1) { $Bytes /= 1024; $i++ }
    return $Bytes.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture) + ' ' + $units[$i]
}

# Calcula un porcentaje con dos decimales.  Get-Percent 25 200 -> 12.50
function Get-Percent {
    param([double]$Part, [double]$Total)
    if ($Total -eq 0) { return 0 }
    return [math]::Round(($Part / $Total) * 100, 2)
}

# Formatea un porcentaje siempre con punto decimal.  12.5 -> "12.50 %"
function Format-Percent {
    param([double]$Value)
    return $Value.ToString('N2', [System.Globalization.CultureInfo]::InvariantCulture) + ' %'
}

# Indica si la sesion actual tiene privilegios de administrador.
function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object Security.Principal.WindowsPrincipal $id).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}
