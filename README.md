# Herramientas de Administración de Data Center

**Universidad Icesi — Sistemas Operacionales — Proyecto Final de Curso**
Sustentación: **3 de diciembre de 2026**

Dos herramientas, una en **PowerShell** (Windows) y otra en **BASH** (Linux), que facilitan las
labores del administrador de un data center. Ambas despliegan un menú con las mismas 5 opciones:

| # | Opción | BASH | PowerShell |
|---|--------|:----:|:----------:|
| 1 | Usuarios creados en el sistema y fecha/hora de su último ingreso (login) | ✅ | ✅ |
| 2 | Filesystems / discos conectados con tamaño y espacio libre (en bytes) | ✅ | ✅ |
| 3 | Los 10 archivos más grandes de un disco/filesystem indicado por el usuario (con ruta completa) | ✅ | ✅ |
| 4 | Memoria libre y swap en uso (en bytes y porcentaje) | ✅ | ✅ |
| 5 | Backup de un directorio a una memoria USB + catálogo (nombre y fecha de última modificación) | ✅ | ✅ |

El detalle de las pruebas realizadas está en [`docs/pruebas.md`](docs/pruebas.md).

## Requisitos

### BASH (Linux)
- `bash` 4.0 o superior (se usan arreglos asociativos).
- **coreutils**: `df`, `du`, `cp`, `date`, `sort`, `head`, `wc`, `stat`.
- **findutils**: `find` (con soporte de `-printf`, que es propio de GNU find).
- **util-linux**: `lsblk` (para listar discos físicos y memorias USB).
- `gawk` o `mawk`, y `sed`.
- Opcional pero recomendado: `lastlog2`, `wtmpdb`, `lastlog` o `last` para el último login.
  Si no existe ninguno, la opción 1 usa `loginctl` y `journalctl` de systemd.
- Se recomienda ejecutar con `sudo`: sin privilegios, la opción 1 puede no ver todas las fechas
  de login y la opción 3 no puede leer las carpetas protegidas.

### PowerShell (Windows)
- Windows 10 u 11, o Windows Server 2016 o superior.
- **PowerShell 5.1** o superior (probado también la sintaxis en PowerShell 7).
- Acceso a **CIM/WMI**, que es el servicio del que se obtiene la información de discos, memoria y
  archivo de paginación.
- El módulo `Microsoft.PowerShell.LocalAccounts` para `Get-LocalUser` (viene con Windows).
  Si no está, la opción 1 cae automáticamente a CIM.
- Se recomienda abrir la consola **como Administrador**, por el mismo motivo que `sudo` en Linux.

## Uso

### BASH (Linux)

```bash
cd bash
chmod +x admin_tool.sh
sudo ./admin_tool.sh
```

### PowerShell (Windows)

En una consola de PowerShell **como Administrador**:

```powershell
cd powershell
powershell -ExecutionPolicy Bypass -File .\AdminTool.ps1
```

## Estructura del repositorio

```
datacenter-admin-tools/
├── .gitattributes                  # fuerza LF en .sh y CRLF en .ps1
├── README.md
├── bash/
│   ├── admin_tool.sh               # Menú principal (punto de entrada)
│   └── lib/
│       ├── common.sh               # Utilidades compartidas (encabezados, formato de bytes, %)
│       ├── op1_usuarios.sh         # Opción 1
│       ├── op2_discos.sh           # Opción 2
│       ├── op3_archivos_grandes.sh # Opción 3
│       ├── op4_memoria.sh          # Opción 4
│       └── op5_backup.sh           # Opción 5
├── powershell/
│   ├── AdminTool.ps1               # Menú principal (punto de entrada)
│   └── lib/
│       ├── Common.ps1              # Utilidades compartidas
│       ├── Op1-Usuarios.ps1        # Opción 1
│       ├── Op2-Discos.ps1          # Opción 2
│       ├── Op3-ArchivosGrandes.ps1 # Opción 3
│       ├── Op4-Memoria.ps1         # Opción 4
│       └── Op5-Backup.ps1          # Opción 5
└── docs/
    ├── pruebas.md                  # Matriz de pruebas
    ├── capturas/                   # Capturas de pantalla
    └── *.pdf                       # Asignación de tareas del equipo
```

Cada opción vive en su propio archivo: el menú principal solo carga los módulos (`source` en BASH,
dot-source en PowerShell) y llama a la función correspondiente. Así cada integrante trabajó en
archivos distintos sin conflictos de Git.

## Detalle de las opciones

### 1. Usuarios y último ingreso

**Qué cuenta como "usuario creado":** root (UID 0) más las cuentas con UID entre `UID_MIN` y
`UID_MAX` (normalmente 1000 y 60000), ambos leídos de `/etc/login.defs`. Ese es el rango que
`useradd` asigna a los usuarios normales, así que quedan fuera las cuentas de servicio
(`daemon`, `www-data`, `libvirt-qemu`, `nobody`, …), que no las creó el administrador.

**BASH:** las cuentas se listan con `getent passwd`, que incluye tanto los usuarios locales como
los de un servicio de directorio (LDAP). El último login se busca en varias fuentes, porque
ninguna existe en todas las distribuciones; se usa la primera que responda:

| Orden | Fuente | De dónde lee |
|-------|--------|--------------|
| 1 | `lastlog2 -u <usuario>` | base SQLite (Ubuntu 24.10+ / Debian 13) |
| 2 | `wtmpdb last -F <usuario>` | base SQLite del nuevo registro de logins |
| 3 | `lastlog -u <usuario>` | `/var/log/lastlog` |
| 4 | `last -F -n 1 <usuario>` | `/var/log/wtmp` |
| 5 | `loginctl show-session <id> -p Timestamp` | systemd-logind (sesiones vigentes) |
| 6 | `journalctl -g 'New session ... of user'` | journal de systemd (sesiones ya cerradas) |

> **Importante para la sustentación:** Ubuntu 26.04 **ya no instala** `last`, `lastlog` ni
> `lastlog2` por defecto. En esa versión los que responden son `loginctl` y `journalctl` (fuentes
> 5 y 6). Sin ellas la columna saldría "Nunca ha ingresado" para todos los usuarios.

**PowerShell:** `Get-LocalUser`, que entrega la propiedad `LastLogon`. Si el cmdlet no está
disponible se usa CIM: `Win32_UserAccount` combinado con `Win32_NetworkLoginProfile`.
Windows **no actualiza `LastLogon` cuando se ingresa con una cuenta Microsoft** (PIN, huella, etc.),
así que esa fecha se compara con el inicio de la sesión vigente del usuario (`Win32_LogonSession` +
`Win32_LoggedOnUser`) y se muestra la más reciente.

### 2. Filesystems y discos

**BASH:** `df -B1 --output=source,fstype,size,avail,target`. La clave es `-B1`: fija el tamaño de
bloque en 1 byte, así que las columnas salen en **bytes exactos** y no en bloques de 1 K. Se
excluyen los filesystems virtuales (`tmpfs`, `devtmpfs`, `squashfs` de los snaps, `overlay`,
`efivarfs`), que no corresponden a discos reales. Además se listan los discos físicos con
`lsblk -b -d` (`-b` = bytes, `-d` = solo el disco, sin sus particiones).

**PowerShell:** `Get-CimInstance Win32_LogicalDisk`, cuyas propiedades `Size` y `FreeSpace` ya
vienen en bytes. La propiedad `DriveType` distingue el tipo de unidad (2 = removible/USB,
3 = disco local, 4 = red, 5 = CD/DVD). Los discos físicos salen de `Win32_DiskDrive`.

### 3. Los diez archivos más grandes

**BASH:** `find "$fs" -xdev -type f -printf '%s\t%p\n' | sort -t'\t' -k1,1 -nr | head -n 10`

- `-xdev` impide que `find` se salga del filesystem elegido: si el usuario escribe `/`, no se mete
  en `/boot`, en la USB montada ni en `/proc`.
- `-type f` deja solo archivos regulares (sin directorios ni enlaces).
- `-printf '%s\t%p\n'` imprime el tamaño en bytes (`%s`) y la ruta completa (`%p`) separados por un
  **tabulador**, que permite nombres de archivo con espacios.
- `2>/dev/null` descarta los "Permiso denegado".
- `sort -nr` ordena numéricamente de mayor a menor y `head -n 10` toma los diez primeros.

**PowerShell:** `Get-ChildItem -File -Recurse -Force` recorre todas las subcarpetas incluyendo los
archivos ocultos (`-Force`) e ignorando las carpetas sin permiso
(`-ErrorAction SilentlyContinue`); luego `Sort-Object Length -Descending` y
`Select-Object -First 10`. La ruta completa es la propiedad `FullName`.

### 4. Memoria libre y swap en uso

**BASH:** se lee `/proc/meminfo`, cuyos valores vienen en kB y se multiplican por 1024 para
pasarlos a bytes. Se muestran tres cifras:

- `MemFree`: RAM totalmente sin usar.
- `MemAvailable`: la que *realmente* pueden pedir los programas, porque incluye la caché que el
  kernel puede liberar. Es la cifra útil en la práctica.
- Swap en uso = `SwapTotal - SwapFree`.

Se puede verificar con `free -b` (columna `free` = `MemFree`, `available` = `MemAvailable`, y la
fila `Swap` columna `used`).

**PowerShell:** en Windows la swap es el **archivo de paginación** (`pagefile.sys`).
`Win32_OperatingSystem` entrega `TotalVisibleMemorySize` y `FreePhysicalMemory` en KB, y
`Win32_PageFileUsage` entrega `AllocatedBaseSize` y `CurrentUsage` en MB. Puede haber varios
archivos de paginación (uno por disco), así que se suman con `Measure-Object -Sum`.

### 5. Backup a memoria USB con catálogo

Ambas versiones hacen lo mismo:

1. Piden el directorio a respaldar y validan que no esté vacío, que exista y que sea un directorio.
2. Muestran las memorias USB detectadas con su espacio libre, y piden el destino.
3. Validan que el destino exista y que se pueda escribir en él.
4. Verifican que el destino **no esté dentro** del directorio de origen (si no, la copia se
   incluiría a sí misma de forma recursiva y llenaría el disco).
5. Comparan el tamaño del origen contra el espacio libre del destino.
6. Avisan si la USB es FAT32 y hay archivos de más de 4 GB (FAT32 no los admite).
7. Crean en la USB una carpeta con marca de tiempo —
   `backup_<nombreDir>_<AAAAMMDD_HHMMSS>` — para **no sobrescribir** backups anteriores.
8. Copian el directorio completo, con subcarpetas y archivos ocultos, conservando las fechas.
9. Generan el catálogo `catalogo.csv` dentro de la carpeta del backup.
10. Muestran un resumen: carpeta destino, archivos copiados, tamaño y ubicación del catálogo.

**El catálogo** (`catalogo.csv`) tiene una fila por archivo y cuatro columnas:

```csv
archivo,nombre,ultima_modificacion,tamano_bytes
"archivo1.txt","archivo1.txt","2026-01-15 08:30:00",11
"sub carpeta/datos.bin","datos.bin","2026-12-01 14:36:57",51200
```

Las fechas se toman del **origen**, no de la copia, porque son las reales del archivo: así el
catálogo sigue siendo válido aunque el filesystem de la USB redondee las marcas de tiempo (FAT32
tiene una precisión de 2 segundos).

**BASH:**
- Las USB se detectan con `lsblk -P -o NAME,TRAN,RM,HOTPLUG,MOUNTPOINT`, donde `TRAN` es el
  transporte del dispositivo (`usb`) y `RM`/`HOTPLUG` indican que es removible. Se añaden también
  las rutas donde los escritorios Linux montan los medios extraíbles
  (`/media/<usuario>/<etiqueta>`, `/run/media/...`, `/mnt/...`).
- El tamaño del origen sale de `du -sb` (`-s` resumen, `-b` bytes) y el espacio libre del destino de
  `df -B1 --output=avail`.
- La copia es `cp -r --preserve=timestamps "$origen/." "$carpeta/"`. Se usa `"$origen/."` para
  copiar el **contenido** del directorio, incluidos los archivos ocultos.
  **No se usa `cp -a`** a propósito: `cp -a` intenta copiar dueño y permisos, algo que FAT32 y
  exFAT (el formato típico de una USB) no soportan, y la copia fallaría. Una alternativa sería
  `rsync -rt`.
- Después de copiar se reafirma la fecha con `touch -r` en los archivos que quedaron más nuevos que
  el origen. Ocurre con una USB FAT32 montada en WSL, donde la fecha que pone `cp` se pierde.
- El catálogo se genera con `find -printf '%P\t%f\t%TY-%Tm-%Td %TH:%TM:%.2TS\t%s\n'`, donde `%P` es
  la ruta relativa al origen, `%f` el nombre del archivo, `%s` el tamaño y la expresión `%T...` la
  fecha de última modificación (mtime). `awk` convierte esa salida a CSV duplicando las comillas
  internas, para que un nombre con comillas no rompa el formato.

**PowerShell:**
- Las USB se detectan con `Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2'` (2 = unidad
  removible).
- El tamaño necesario se calcula con `Get-ChildItem -File -Recurse -Force` y `Measure-Object -Sum`.
- La copia recrea primero el árbol de subcarpetas (así también se copian las carpetas vacías) y
  después copia archivo por archivo con `Copy-Item`, reafirmando el `LastWriteTime` del origen.
  Hace falta `Get-Item -Force` para que los archivos **ocultos** no se queden sin fecha.
- El catálogo se genera con `Export-Csv -NoTypeInformation`, que se encarga del entrecomillado y
  por lo tanto soporta nombres con comas.

## Capturas de pantalla

Tomadas el 3 de diciembre de 2026 con las herramientas en ejecución: BASH en Ubuntu 26.04 (WSL) y
PowerShell 5.1 en Windows 11. Las opciones 3 y 5 usan una memoria USB real de 8 GB (`E:` en Windows,
`/mnt/e` en Linux) y una carpeta de datos de prueba.

### Menú principal

| BASH | PowerShell |
|:----:|:----------:|
| ![Menú principal (BASH)](docs/capturas/bash-menu.png) | ![Menú principal (PowerShell)](docs/capturas/ps-menu.png) |

### Opción 1: usuarios y último ingreso

| BASH | PowerShell |
|:----:|:----------:|
| ![Opción 1: usuarios y último ingreso (BASH)](docs/capturas/bash-op1.png) | ![Opción 1: usuarios y último ingreso (PowerShell)](docs/capturas/ps-op1.png) |

### Opción 2: filesystems y discos, en bytes

| BASH | PowerShell |
|:----:|:----------:|
| ![Opción 2: filesystems y discos, en bytes (BASH)](docs/capturas/bash-op2.png) | ![Opción 2: filesystems y discos, en bytes (PowerShell)](docs/capturas/ps-op2.png) |

### Opción 3: los diez archivos más grandes

| BASH | PowerShell |
|:----:|:----------:|
| ![Opción 3: los diez archivos más grandes (BASH)](docs/capturas/bash-op3.png) | ![Opción 3: los diez archivos más grandes (PowerShell)](docs/capturas/ps-op3.png) |

### Opción 4: memoria libre y swap en uso

| BASH | PowerShell |
|:----:|:----------:|
| ![Opción 4: memoria libre y swap en uso (BASH)](docs/capturas/bash-op4.png) | ![Opción 4: memoria libre y swap en uso (PowerShell)](docs/capturas/ps-op4.png) |

### Opción 5: backup a la USB con catálogo

| BASH | PowerShell |
|:----:|:----------:|
| ![Opción 5: backup a la USB con catálogo (BASH)](docs/capturas/bash-op5.png) | ![Opción 5: backup a la USB con catálogo (PowerShell)](docs/capturas/ps-op5.png) |

### El catálogo del backup

Las dos carpetas `backup_...` son de dos backups distintos: el segundo no sobrescribe al primero.

![Contenido de catalogo.csv](docs/capturas/catalogo-csv.png)

## Limitaciones conocidas

- **Opción 1 (BASH):** si el sistema no tiene `lastlog2`/`wtmpdb`/`lastlog`/`last`, la fecha sale de
  systemd. `loginctl` solo conoce las **sesiones vigentes** y `journalctl` depende de cuánto journal
  se conserve en el disco, así que una cuenta que ingresó hace mucho y cuyo journal ya rotó puede
  aparecer como "Nunca ha ingresado". Sin `sudo` también pueden faltar fechas.
- **Opción 1 (PowerShell):** solo se listan las cuentas **locales** del equipo, no las de dominio. En
  las cuentas Microsoft la fecha correcta sale de la sesión vigente: si el usuario no tiene una
  sesión abierta, se muestra `LastLogon`, que puede estar desactualizado.
- **Opción 3:** en un disco grande la búsqueda puede tardar varios minutos, porque hay que recorrer
  todo el árbol de directorios para poder ordenar por tamaño. Sin privilegios, las carpetas sin
  permiso de lectura se omiten en silencio (BASH avisa al final).
- **Opción 4 (BASH):** si el sistema no tiene swap configurada se informa y no se calcula el
  porcentaje, para no dividir entre cero. En sistemas con zram la swap "en uso" incluye la
  comprimida.
- **Opción 5:** FAT32 no admite archivos de más de 4 GB (la herramienta lo detecta y avisa antes de
  copiar) y tiene una precisión de 2 segundos en las fechas. No se copian dueño ni permisos, a
  propósito, para que la copia funcione en FAT32/exFAT. La detección de USB en BASH es heurística:
  también puede listar otros medios removibles o montajes en `/mnt`, y por eso se pide confirmar el
  punto de montaje en lugar de adivinarlo.
- **WSL:** `lsblk` no reporta `TRAN=usb` para los discos pasados desde Windows, así que la opción 5
  no los detecta automáticamente; hay que montar la USB
  (`sudo mkdir -p /mnt/e && sudo mount -t drvfs E: /mnt/e`) y escribir el punto de montaje (`/mnt/e`). Para la
  demostración es mejor una máquina virtual o Linux real.

## Equipo y distribución del trabajo

> **Pendiente:** reemplazar por los nombres y códigos reales de los tres integrantes antes de la
> entrega.

| Integrante | Código | Responsabilidad |
|------------|--------|-----------------|
| Integrante 1 | — | Estructura del proyecto, menús, utilidades comunes, opciones 1 y 2 (BASH y PowerShell), README base |
| Integrante 2 | — | Opciones 3 y 4 (BASH y PowerShell) — ver [`docs/Parte2_Integrante2.pdf`](docs/Parte2_Integrante2.pdf) |
| Integrante 3 | — | Opción 5 (BASH y PowerShell), documentación final y pruebas integrales — ver [`docs/Parte3_Integrante3.pdf`](docs/Parte3_Integrante3.pdf) |

Cada integrante implementó sus opciones en las **dos** herramientas, para poder responder preguntas
del profesor sobre BASH y sobre PowerShell.
