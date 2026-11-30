# =============================================================================
# Opcion 3 - Nombre y tamano de los 10 archivos mas grandes de un disco o
#            filesystem que el usuario especifica, con su ruta completa.
# Responsable: Integrante 2
#
#   Get-CimInstance Win32_LogicalDisk  lista las unidades (C:, D:, ...).
#   Get-ChildItem -File -Recurse       todos los archivos de todas las subcarpetas.
#     -Force                           incluye archivos ocultos.
#     -ErrorAction SilentlyContinue    ignora carpetas sin permiso.
#   Sort-Object Length -Descending     ordena por tamano de mayor a menor.
#   Select-Object -First 10            toma los 10 primeros.
#   FullName                           ruta completa del archivo.
# =============================================================================

function Invoke-Opcion3ArchivosGrandes {
    Write-Header '3. LOS 10 ARCHIVOS MAS GRANDES DE UN FILESYSTEM'

    # Lista de unidades para que el usuario sepa que escribir.
    Write-Host 'Unidades disponibles:'
    Get-CimInstance Win32_LogicalDisk | Where-Object { $_.Size } |
        Select-Object DeviceID, VolumeName, FileSystem | Format-Table -AutoSize | Out-Host

    # Validacion de la entrada.
    $ruta = (Read-Host 'Ingrese la unidad o ruta (ej: C: o D:\datos)').Trim()
    if (-not $ruta) { Write-Fallo 'No ingreso ninguna ruta.'; return }
    if ($ruta -match '^[A-Za-z]:?$') { $ruta = $ruta.Substring(0,1) + ':\' } # C o C: -> C:\
    if (-not (Test-Path -LiteralPath $ruta -PathType Container)) {
        Write-Fallo "'$ruta' no existe o no es una carpeta/unidad."; return
    }

    Write-Info "Buscando en '$ruta', esto puede tardar varios minutos..."
    $top = Get-ChildItem -LiteralPath $ruta -File -Recurse -Force -ErrorAction SilentlyContinue |
           Sort-Object Length -Descending | Select-Object -First 10

    $i = 0
    $top | ForEach-Object {
        $i++
        [PSCustomObject]@{
            '#'              = $i
            'Tamano (bytes)' = Format-Bytes $_.Length
            'Legible'        = ConvertTo-HumanSize $_.Length
            'Ruta completa'  = $_.FullName
        }
    } | Format-Table -AutoSize -Wrap | Out-Host

    if ($i -eq 0) { Write-Aviso 'No se encontraron archivos.' }
}
