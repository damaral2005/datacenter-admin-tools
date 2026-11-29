# Herramientas de Administración de Data Center

**Universidad Icesi — Sistemas Operacionales — Proyecto Final de Curso**
Sustentación: **3 de diciembre de 2026** (mañana)

Dos herramientas, una en **PowerShell** (Windows) y otra en **BASH** (Linux), que facilitan las
labores del administrador de un data center. Ambas despliegan un menú con las mismas 5 opciones:

| # | Opción | Estado BASH | Estado PowerShell |
|---|--------|:-----------:|:-----------------:|
| 1 | Usuarios creados en el sistema y fecha/hora de su último ingreso (login) | ✅ | ✅ |
| 2 | Filesystems / discos conectados con tamaño y espacio libre (en bytes) | ✅ | ✅ |
| 3 | Los 10 archivos más grandes de un disco/filesystem indicado por el usuario (con ruta completa) | ⏳ | ⏳ |
| 4 | Memoria libre y swap en uso (en bytes y porcentaje) | ⏳ | ⏳ |
| 5 | Backup de un directorio a una memoria USB + catálogo (nombre y fecha de última modificación) | ⏳ | ⏳ |

## Estructura del repositorio

```
datacenter-admin-tools/
├── bash/
│   ├── admin_tool.sh              # Menú principal (punto de entrada)
│   └── lib/
│       ├── common.sh              # Utilidades compartidas (encabezados, formato de bytes, %)
│       ├── op1_usuarios.sh        # Opción 1
│       ├── op2_discos.sh          # Opción 2
│       ├── op3_archivos_grandes.sh# Opción 3
│       ├── op4_memoria.sh         # Opción 4
│       └── op5_backup.sh          # Opción 5
├── powershell/
│   ├── AdminTool.ps1              # Menú principal (punto de entrada)
│   └── lib/
│       ├── Common.ps1             # Utilidades compartidas
│       ├── Op1-Usuarios.ps1       # Opción 1
│       ├── Op2-Discos.ps1         # Opción 2
│       ├── Op3-ArchivosGrandes.ps1# Opción 3
│       ├── Op4-Memoria.ps1        # Opción 4
│       └── Op5-Backup.ps1         # Opción 5
└── docs/                          # Asignación de tareas del equipo
```

Cada opción vive en su propio archivo: el menú principal solo carga los módulos y llama a la
función correspondiente. Así cada integrante trabaja en archivos distintos sin conflictos de Git.

## Uso

### BASH (Linux)

```bash
cd bash
chmod +x admin_tool.sh
sudo ./admin_tool.sh
```

Se recomienda `sudo` para que el último login (opción 1) y la búsqueda de archivos (opción 3)
puedan leer todo el sistema.

### PowerShell (Windows)

En una consola de PowerShell **como Administrador**:

```powershell
cd powershell
powershell -ExecutionPolicy Bypass -File .\AdminTool.ps1
```

## Detalle de las opciones

### 1. Usuarios y último ingreso
- **BASH:** se listan las cuentas con `UID >= UID_MIN` (de `/etc/login.defs`, normalmente 1000)
  más `root`, usando `getent passwd`. El último login se obtiene con `lastlog2`, `lastlog` o
  `last` (en ese orden, según lo que exista en la distribución).
- **PowerShell:** `Get-LocalUser` (propiedad `LastLogon`). Si el cmdlet no está disponible se usa
  CIM (`Win32_UserAccount` + `Win32_NetworkLoginProfile`).

### 2. Filesystems y discos
- **BASH:** `df -B1 --output=source,fstype,size,avail,target` (bloque de 1 byte = valores exactos
  en bytes), excluyendo filesystems virtuales (`tmpfs`, `devtmpfs`, `squashfs`, `overlay`).
  Además se muestran los discos físicos con `lsblk -b`.
- **PowerShell:** `Get-CimInstance Win32_LogicalDisk` (propiedades `Size` y `FreeSpace` en bytes)
  y `Win32_DiskDrive` para los discos físicos.

### 3, 4 y 5
_Pendiente — se documentarán al implementarse._

## Equipo y distribución del trabajo

| Integrante | Responsabilidad |
|------------|-----------------|
| Integrante 1 | Estructura del proyecto, menús, utilidades comunes, opciones 1 y 2 (BASH y PowerShell), README base |
| Integrante 2 | Opciones 3 y 4 (BASH y PowerShell) — ver [`docs/Parte2_Integrante2.pdf`](docs/Parte2_Integrante2.pdf) |
| Integrante 3 | Opción 5 (BASH y PowerShell), documentación final y pruebas integrales — ver [`docs/Parte3_Integrante3.pdf`](docs/Parte3_Integrante3.pdf) |
