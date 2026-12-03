# =============================================================================
# Opcion 1 - Usuarios creados en el sistema y fecha/hora de su ultimo login.
# Responsable: Integrante 1
#
# Se usa Get-LocalUser (modulo Microsoft.PowerShell.LocalAccounts), que entrega
# la propiedad LastLogon. Si el cmdlet no existe (p.ej. PowerShell 7 sin el
# modulo de compatibilidad), se usa CIM: Win32_UserAccount + Win32_NetworkLoginProfile.
# =============================================================================

# Devuelve una tabla usuario -> inicio de su sesion interactiva mas reciente.
# Hace falta porque Windows no actualiza LastLogon cuando se ingresa con una
# cuenta Microsoft (PIN, huella, etc.): la fecha quedaria desactualizada.
#   Win32_LogonSession  sesiones vigentes, con su hora de inicio (StartTime).
#     LogonType         2 = consola, 10 = escritorio remoto, 11 = credenciales
#                       en cache.
#   Win32_LoggedOnUser  relaciona cada sesion con su usuario.
function Get-InicioSesiones {
    $inicios = @{}
    $sesiones = @{}
    Get-CimInstance Win32_LogonSession -ErrorAction SilentlyContinue |
        Where-Object { $_.LogonType -in 2, 10, 11 -and $_.StartTime } |
        ForEach-Object { $sesiones[$_.LogonId] = $_.StartTime }

    Get-CimInstance Win32_LoggedOnUser -ErrorAction SilentlyContinue |
        Where-Object { $_.Antecedent.Domain -eq $env:COMPUTERNAME } |
        ForEach-Object {
            $nombre = $_.Antecedent.Name
            $inicio = $sesiones[$_.Dependent.LogonId]
            if ($inicio -and (-not $inicios[$nombre] -or $inicio -gt $inicios[$nombre])) {
                $inicios[$nombre] = $inicio
            }
        }
    return $inicios
}

# Escoge la fecha mas reciente entre LastLogon y la sesion vigente, como texto.
function Format-UltimoIngreso {
    param($LastLogon, $InicioSesion)
    $ultimo = @($LastLogon, $InicioSesion) | Where-Object { $_ } | Sort-Object -Descending | Select-Object -First 1
    if ($ultimo) { return $ultimo.ToString('yyyy-MM-dd HH:mm:ss') }
    return 'Nunca ha ingresado'
}

function Invoke-Opcion1Usuarios {
    Write-Header '1. USUARIOS DEL SISTEMA Y SU ULTIMO INGRESO'

    $sesiones = Get-InicioSesiones
    $usuarios = $null
    if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) {
        $usuarios = Get-LocalUser | ForEach-Object {
            [PSCustomObject]@{
                Usuario         = $_.Name
                Habilitado      = if ($_.Enabled) { 'Si' } else { 'No' }
                'Ultimo ingreso' = Format-UltimoIngreso $_.LastLogon $sesiones[$_.Name]
                Descripcion     = $_.Description
            }
        }
    }
    else {
        # Respaldo via CIM
        $perfiles = @{}
        Get-CimInstance Win32_NetworkLoginProfile -ErrorAction SilentlyContinue | ForEach-Object {
            $perfiles[($_.Name -split '\\')[-1]] = $_.LastLogon
        }
        $usuarios = Get-CimInstance Win32_UserAccount -Filter 'LocalAccount=True' | ForEach-Object {
            [PSCustomObject]@{
                Usuario         = $_.Name
                Habilitado      = if ($_.Disabled) { 'No' } else { 'Si' }
                'Ultimo ingreso' = Format-UltimoIngreso $perfiles[$_.Name] $sesiones[$_.Name]
                Descripcion     = $_.Description
            }
        }
    }

    $usuarios | Sort-Object Usuario | Format-Table -AutoSize -Wrap | Out-Host
    Write-Info ("Total de usuarios: {0}" -f @($usuarios).Count)
}
