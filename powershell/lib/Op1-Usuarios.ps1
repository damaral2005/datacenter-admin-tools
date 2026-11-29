# =============================================================================
# Opcion 1 - Usuarios creados en el sistema y fecha/hora de su ultimo login.
# Responsable: Integrante 1
#
# Se usa Get-LocalUser (modulo Microsoft.PowerShell.LocalAccounts), que entrega
# la propiedad LastLogon. Si el cmdlet no existe (p.ej. PowerShell 7 sin el
# modulo de compatibilidad), se usa CIM: Win32_UserAccount + Win32_NetworkLoginProfile.
# =============================================================================

function Invoke-Opcion1Usuarios {
    Write-Header '1. USUARIOS DEL SISTEMA Y SU ULTIMO INGRESO'

    $usuarios = $null
    if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) {
        $usuarios = Get-LocalUser | ForEach-Object {
            [PSCustomObject]@{
                Usuario         = $_.Name
                Habilitado      = if ($_.Enabled) { 'Si' } else { 'No' }
                'Ultimo ingreso' = if ($_.LastLogon) { $_.LastLogon.ToString('yyyy-MM-dd HH:mm:ss') } else { 'Nunca ha ingresado' }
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
            $ultimo = $perfiles[$_.Name]
            [PSCustomObject]@{
                Usuario         = $_.Name
                Habilitado      = if ($_.Disabled) { 'No' } else { 'Si' }
                'Ultimo ingreso' = if ($ultimo) { $ultimo.ToString('yyyy-MM-dd HH:mm:ss') } else { 'Nunca ha ingresado' }
                Descripcion     = $_.Description
            }
        }
    }

    $usuarios | Sort-Object Usuario | Format-Table -AutoSize -Wrap | Out-Host
    Write-Info ("Total de usuarios: {0}" -f @($usuarios).Count)
}
