# =============================================================================
# Opcion 2 - Filesystems / discos conectados con su tamano y espacio libre
#            (en bytes).
# Responsable: Integrante 1
#
# Se usa la clase CIM Win32_LogicalDisk, cuyas propiedades Size y FreeSpace ya
# vienen en bytes. Tambien se listan los discos fisicos (Win32_DiskDrive).
# =============================================================================

function Invoke-Opcion2Discos {
    Write-Header '2. FILESYSTEMS / DISCOS CONECTADOS'

    # DriveType: 2=Removible (USB), 3=Disco local, 4=Red, 5=CD/DVD
    $tipos = @{ 0 = 'Desconocido'; 1 = 'Sin raiz'; 2 = 'Removible'; 3 = 'Local'; 4 = 'Red'; 5 = 'CD/DVD'; 6 = 'RAM' }

    $discos = Get-CimInstance Win32_LogicalDisk | Where-Object { $_.Size } | ForEach-Object {
        [PSCustomObject]@{
            Unidad           = $_.DeviceID
            Etiqueta         = $_.VolumeName
            Tipo             = $tipos[[int]$_.DriveType]
            Filesystem       = $_.FileSystem
            'Tamano (bytes)' = Format-Bytes $_.Size
            'Libre (bytes)'  = Format-Bytes $_.FreeSpace
            '% Libre'        = Format-Percent (Get-Percent $_.FreeSpace $_.Size)
        }
    }

    $discos | Format-Table -AutoSize | Out-Host
    Write-Info ("Total de filesystems: {0}" -f @($discos).Count)

    Write-Host ''
    Write-Host 'Discos fisicos detectados:' -ForegroundColor White
    Get-CimInstance Win32_DiskDrive | ForEach-Object {
        [PSCustomObject]@{
            Disco            = $_.DeviceID
            Modelo           = $_.Model
            Interfaz         = $_.InterfaceType
            'Tamano (bytes)' = Format-Bytes $_.Size
        }
    } | Format-Table -AutoSize | Out-Host
}
