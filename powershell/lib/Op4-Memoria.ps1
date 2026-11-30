# =============================================================================
# Opcion 4 - Cantidad de memoria libre y cantidad del espacio de swap en uso
#            (en bytes y porcentaje).
# Responsable: Integrante 2
#
# En Windows la "swap" es el archivo de paginacion (pagefile.sys).
#   Win32_OperatingSystem  da la memoria en KB (multiplicar por 1024).
#   Win32_PageFileUsage    da el archivo de paginacion en MB (multiplicar por
#                          1024*1024). Puede haber varios (uno por disco):
#                          se suman con Measure-Object -Sum.
# Para verificar: Administrador de tareas > Rendimiento > Memoria, y
#                 Get-CimInstance Win32_PageFileUsage
# =============================================================================

function Invoke-Opcion4Memoria {
    Write-Header '4. MEMORIA LIBRE Y SWAP EN USO'

    $os            = Get-CimInstance Win32_OperatingSystem
    $memTotal      = [double]$os.TotalVisibleMemorySize * 1KB        # KB -> bytes
    $memLibre      = [double]$os.FreePhysicalMemory     * 1KB

    $pf        = @(Get-CimInstance Win32_PageFileUsage)
    $swapTotal = [double](($pf | Measure-Object AllocatedBaseSize -Sum).Sum) * 1MB     # MB -> bytes
    $swapUso   = [double](($pf | Measure-Object CurrentUsage      -Sum).Sum) * 1MB

    Write-Host ''
    Write-Host 'MEMORIA RAM' -ForegroundColor White
    [PSCustomObject]@{
        'Total (bytes)' = Format-Bytes $memTotal
        'Libre (bytes)' = Format-Bytes $memLibre
        'Libre legible' = ConvertTo-HumanSize $memLibre
        '% Libre'       = Format-Percent (Get-Percent $memLibre $memTotal)
    } | Format-Table -AutoSize | Out-Host

    Write-Host 'SWAP (archivo de paginacion)' -ForegroundColor White
    # Si no hay archivo de paginacion no se divide entre cero.
    if ($swapTotal -eq 0) { Write-Aviso 'No hay archivo de paginacion configurado.'; return }
    [PSCustomObject]@{
        'Archivo(s)'     = ($pf.Name -join ', ')
        'Total (bytes)'  = Format-Bytes $swapTotal
        'En uso (bytes)' = Format-Bytes $swapUso
        'En uso legible' = ConvertTo-HumanSize $swapUso
        '% En uso'       = Format-Percent (Get-Percent $swapUso $swapTotal)
    } | Format-Table -AutoSize | Out-Host
}
