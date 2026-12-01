# =============================================================================
# Opcion 5 - Copia de seguridad (backup) de un directorio especificado a una
#            memoria USB, mas un catalogo con los nombres de los archivos y su
#            fecha de ultima modificacion.
# Responsable: Integrante 3
#
# Comandos usados y por que:
#   Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2'
#                        DriveType 2 = unidad removible, o sea las memorias USB.
#                        Las propiedades Size y FreeSpace ya vienen en bytes.
#   Get-ChildItem -File -Recurse -Force
#                        recorre todos los archivos, incluidos los ocultos
#                        (-Force) y los de las subcarpetas (-Recurse).
#   Measure-Object -Sum  suma los tamanos para saber cuanto espacio se necesita.
#   Copy-Item            copia cada archivo conservando su LastWriteTime.
#   Export-Csv           genera el catalogo en formato CSV (se encarga del
#                        entrecomillado, asi que soporta nombres con comas).
#
# Las fechas del catalogo se toman del ORIGEN porque son las reales del archivo;
# asi el catalogo sigue siendo valido aunque el sistema de archivos de la USB
# redondee las marcas de tiempo (FAT32 tiene precision de 2 segundos).
# =============================================================================

function Invoke-Opcion5Backup {
    Write-Header '5. COPIA DE SEGURIDAD (BACKUP) A MEMORIA USB'

    # ---------------------------------------------------------------- ORIGEN
    $origen = (Read-Host 'Directorio a respaldar').Trim().Trim('"')
    if (-not $origen) { Write-Fallo 'No ingreso ningun directorio.'; return }
    if (-not (Test-Path -LiteralPath $origen)) {
        Write-Fallo "'$origen' no existe."; return
    }
    if (-not (Test-Path -LiteralPath $origen -PathType Container)) {
        Write-Fallo "'$origen' existe pero no es un directorio."; return
    }
    # El separador de rutas se toma del sistema ('\' en Windows) para no
    # depender de literales al calcular las rutas relativas.
    $sep = [System.IO.Path]::DirectorySeparatorChar
    $origen = (Resolve-Path -LiteralPath $origen).ProviderPath.TrimEnd($sep)

    # --------------------------------------------------------------- DESTINO
    $usbs = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' -ErrorAction SilentlyContinue |
              Where-Object { $_.Size })
    Write-Host ''
    if ($usbs.Count -eq 0) {
        Write-Aviso 'No se detecto ninguna memoria USB conectada.'
        Write-Host '   Conectela y verifique que aparezca en el Explorador de archivos.'
    }
    else {
        Write-Host 'Memorias USB detectadas:'
        $usbs | ForEach-Object {
            [PSCustomObject]@{
                Unidad           = $_.DeviceID
                Etiqueta         = $_.VolumeName
                Filesystem       = $_.FileSystem
                'Libre (bytes)'  = Format-Bytes $_.FreeSpace
                'Libre legible'  = ConvertTo-HumanSize $_.FreeSpace
            }
        } | Format-Table -AutoSize | Out-Host
    }

    $destino = (Read-Host 'Unidad USB destino (ej: E: o E:\respaldos)').Trim().Trim('"')
    if (-not $destino) { Write-Fallo 'No ingreso ningun destino.'; return }
    # "E" o "E:" se convierten en "E:\"
    if ($destino -match '^[A-Za-z]:?$') { $destino = $destino.Substring(0,1) + ':\' }
    if (-not (Test-Path -LiteralPath $destino -PathType Container)) {
        Write-Fallo "'$destino' no existe o no es una carpeta. Esta conectada la USB?"; return
    }
    $destino = (Resolve-Path -LiteralPath $destino).ProviderPath

    # Aviso (no error) si el destino no es una unidad removible: el profesor
    # puede querer probar con una carpeta normal del disco duro.
    $raizDestino = [System.IO.Path]::GetPathRoot($destino).TrimEnd($sep)
    $usb = $usbs | Where-Object { $_.DeviceID -eq $raizDestino }
    if (-not $usb) {
        Write-Aviso "'$raizDestino' no es una de las memorias USB detectadas."
    }

    # El destino no puede estar dentro del origen: la copia se incluiria a si
    # misma de forma recursiva y llenaria el disco.
    $oCmp = $origen.TrimEnd($sep) + $sep
    $dCmp = $destino.TrimEnd($sep) + $sep
    if ($dCmp.StartsWith($oCmp, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Fallo 'El destino esta dentro del directorio a respaldar. Elija otra ubicacion.'
        return
    }

    # Permiso de escritura: se comprueba creando y borrando un archivo temporal.
    $prueba = Join-Path $destino ('.permiso_' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        New-Item -ItemType File -Path $prueba -ErrorAction Stop | Out-Null
        Remove-Item -LiteralPath $prueba -Force -ErrorAction SilentlyContinue
    }
    catch {
        Write-Fallo "No hay permiso de escritura en '$destino'."; return
    }

    # ---------------------------------------------------- ESPACIO DISPONIBLE
    Write-Info 'Calculando el tamano del directorio...'
    $archivos = @(Get-ChildItem -LiteralPath $origen -File -Recurse -Force -ErrorAction SilentlyContinue)
    if ($archivos.Count -eq 0) {
        Write-Aviso 'El directorio de origen no contiene archivos. No hay nada que respaldar.'
        return
    }
    $necesario = [double](($archivos | Measure-Object -Property Length -Sum).Sum)

    # Espacio libre: de la USB si se detecto, si no del volumen del destino.
    if ($usb) { $libre = [double]$usb.FreeSpace }
    else {
        $vol = Get-CimInstance Win32_LogicalDisk -Filter ("DeviceID='" + $raizDestino + "'") -ErrorAction SilentlyContinue
        if ($vol) { $libre = [double]$vol.FreeSpace } else { $libre = [double]::MaxValue }
    }

    Write-Host ''
    Write-Host ("  Tamano del origen:  {0} ({1} bytes)" -f (ConvertTo-HumanSize $necesario), (Format-Bytes $necesario))
    if ($libre -ne [double]::MaxValue) {
        Write-Host ("  Espacio libre USB:  {0} ({1} bytes)" -f (ConvertTo-HumanSize $libre), (Format-Bytes $libre))
    }
    if ($necesario -gt $libre) {
        Write-Fallo ("Espacio insuficiente: se necesitan {0} y solo hay {1}." -f
            (ConvertTo-HumanSize $necesario), (ConvertTo-HumanSize $libre))
        return
    }

    # FAT32 no admite archivos de mas de 4 GiB: se avisa antes de intentar.
    if ($usb -and ($usb.FileSystem -eq 'FAT32' -or $usb.FileSystem -eq 'FAT')) {
        $grandes = @($archivos | Where-Object { $_.Length -gt 4GB })
        if ($grandes.Count -gt 0) {
            Write-Fallo ("La USB esta formateada en {0} y hay {1} archivo(s) de mas de 4 GB: no se pueden copiar." -f
                $usb.FileSystem, $grandes.Count)
            Write-Host '   Formatee la memoria en exFAT o NTFS para respaldar esos archivos.'
            return
        }
    }

    # ------------------------------------------------------------- LA COPIA
    # Carpeta con marca de tiempo para no sobrescribir backups anteriores.
    $nombreCarpeta = 'backup_{0}_{1}' -f (Split-Path $origen -Leaf), (Get-Date -Format 'yyyyMMdd_HHmmss')
    $carpeta = Join-Path $destino $nombreCarpeta
    try { New-Item -ItemType Directory -Path $carpeta -ErrorAction Stop | Out-Null }
    catch { Write-Fallo "No se pudo crear la carpeta '$carpeta': $($_.Exception.Message)"; return }

    Write-Info ("Copiando {0} archivos ({1})..." -f $archivos.Count, (ConvertTo-HumanSize $necesario))

    # Primero se recrea el arbol de subcarpetas (asi tambien se copian las
    # carpetas vacias), y despues se copia archivo por archivo.
    Get-ChildItem -LiteralPath $origen -Directory -Recurse -Force -ErrorAction SilentlyContinue |
        ForEach-Object {
            $rel = $_.FullName.Substring($origen.Length).TrimStart($sep)
            $nueva = Join-Path $carpeta $rel
            if (-not (Test-Path -LiteralPath $nueva)) {
                New-Item -ItemType Directory -Path $nueva -Force -ErrorAction SilentlyContinue | Out-Null
            }
        }

    $copiados = 0
    $fallidos = @()
    foreach ($a in $archivos) {
        $rel = $a.FullName.Substring($origen.Length).TrimStart($sep)
        $dst = Join-Path $carpeta $rel
        try {
            $padre = Split-Path $dst -Parent
            if (-not (Test-Path -LiteralPath $padre)) {
                New-Item -ItemType Directory -Path $padre -Force -ErrorAction Stop | Out-Null
            }
            Copy-Item -LiteralPath $a.FullName -Destination $dst -Force -ErrorAction Stop
            # Se reafirma la fecha de modificacion del origen por si el
            # filesystem de la USB la altero. Hace falta -Force porque sin el
            # Get-Item no devuelve los archivos ocultos.
            (Get-Item -LiteralPath $dst -Force).LastWriteTime = $a.LastWriteTime
            $copiados++
        }
        catch {
            $fallidos += ("{0}: {1}" -f $rel, $_.Exception.Message)
        }
    }

    # ------------------------------------------------------------ CATALOGO
    # Catalogo con el nombre de cada archivo y su fecha de ultima modificacion.
    $catalogo = Join-Path $carpeta 'catalogo.csv'
    $archivos | Sort-Object FullName | Select-Object `
        @{ n = 'archivo';             e = { $_.FullName.Substring($origen.Length).TrimStart($sep) } },
        @{ n = 'nombre';              e = { $_.Name } },
        @{ n = 'ultima_modificacion'; e = { $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') } },
        @{ n = 'tamano_bytes';        e = { $_.Length } } |
        Export-Csv -LiteralPath $catalogo -NoTypeInformation -Encoding UTF8

    # ------------------------------------------------------------- RESUMEN
    Write-Host ''
    if ($fallidos.Count -eq 0) { Write-Info 'Backup completado.' }
    else { Write-Aviso 'Backup completado con errores.' }
    Write-Host ("  Carpeta destino:    {0}" -f $carpeta)
    Write-Host ("  Archivos copiados:  {0} de {1}" -f $copiados, $archivos.Count)
    Write-Host ("  Tamano copiado:     {0} ({1} bytes)" -f (ConvertTo-HumanSize $necesario), (Format-Bytes $necesario))
    Write-Host ("  Catalogo:           {0}" -f $catalogo)

    if ($fallidos.Count -gt 0) {
        Write-Fallo ("{0} archivo(s) no se pudieron copiar:" -f $fallidos.Count)
        $fallidos | Select-Object -First 5 | ForEach-Object { Write-Host "   $_" }
    }

    Write-Host ''
    Write-Host 'Primeras lineas del catalogo:'
    Get-Content -LiteralPath $catalogo -TotalCount 6 | ForEach-Object { Write-Host "   $_" }
}
