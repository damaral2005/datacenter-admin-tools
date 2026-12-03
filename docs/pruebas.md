# Matriz de pruebas

Proyecto Final — Herramientas de Administración de Data Center
Universidad Icesi — Sistemas Operacionales

## Entornos usados

| Entorno | Detalle |
|---------|---------|
| Linux | Ubuntu 26.04 LTS, `bash` 5.x, kernel 7.0 — herramienta BASH ejecutada desde el menú |
| PowerShell (sintaxis y lógica) | PowerShell 7 sobre Linux: validación del *parser* de los 7 archivos `.ps1` y prueba de la opción 5 con un simulador de `Win32_LogicalDisk` |
| Windows | Windows 11 con PowerShell 5.1, sin privilegios de administrador (3 de diciembre de 2026) |

> **Pendiente:** probar la opción 5 con una **memoria USB real**. En Windows se probó copiando a una
> carpeta del disco, y la detección de la USB solo con un simulador.

## Resultados

Leyenda: ✅ probado y correcto · (carpeta) = destino en una carpeta del disco, no en una USB real

| Prueba | BASH | PowerShell |
|--------|:----:|:----------:|
| Menú: opción inválida (letra, número 9, vacío) muestra aviso y no se cierra | ✅ | ✅ |
| Menú: fin de la entrada (Ctrl+D) cierra el programa sin quedar en bucle | ✅ | ✅ |
| Opción 1: lista los usuarios con la fecha y hora de su último login | ✅ | ✅ |
| Opción 2: discos con tamaño y espacio libre en bytes | ✅ | ✅ |
| Opción 3: top 10 con ruta completa y tamaño en bytes | ✅ | ✅ |
| Opción 3: ruta inexistente / vacía da error | ✅ | ✅ |
| Opción 4: memoria libre y swap en uso, en bytes y porcentaje | ✅ | ✅ |
| Opción 5: backup a USB + `catalogo.csv` correcto | ✅ | ✅ (carpeta) |
| Opción 5: se copian subcarpetas, archivos con espacios y archivos ocultos | ✅ | ✅ (carpeta) |
| Opción 5: se conservan las fechas de modificación | ✅ | ✅ (carpeta) |
| Opción 5: directorio de origen vacío / inexistente / que es un archivo da error | ✅ | ✅ |
| Opción 5: USB inexistente o sin permiso de escritura da error | ✅ | ✅ |
| Opción 5: espacio insuficiente da error | ✅ | ✅ |
| Opción 5: destino dentro del origen da error | ✅ | ✅ |
| Opción 5: FAT32 con un archivo de más de 4 GB da error | n/a | ✅ (simulado) |
| Opción 5: dos backups seguidos no se sobrescriben | ✅ | ✅ |
| Opción 0: sale correctamente | ✅ | ✅ |

### Detalle de la prueba de la opción 5

Directorio de origen usado en las pruebas:

```
prueba_origen/
├── archivo1.txt                  (fecha de modificación forzada a 2026-01-15)
├── archivo con espacios.txt
├── .oculto                       (archivo oculto)
├── raro"quote.txt                (comilla doble en el nombre)
└── sub carpeta/
    ├── datos.bin                 (50 KB)
    └── nivel2/
        └── hondo.txt
```

Resultado en ambas herramientas: **6 de 6 archivos copiados**, estructura de subcarpetas
reproducida, `catalogo.csv` con 6 filas de datos más la cabecera, y la fecha de `archivo1.txt`
idéntica en el origen y en la copia. El catálogo se validó como CSV bien formado (la comilla doble
del nombre queda duplicada, que es la forma correcta de escaparla en CSV).

## Defectos encontrados y corregidos durante las pruebas

| # | Defecto | Dónde | Corrección |
|---|---------|-------|------------|
| 1 | La opción 1 mostraba "Nunca ha ingresado" para **todos** los usuarios en Ubuntu 26.04, porque esa versión ya no instala `last`, `lastlog` ni `lastlog2` | `bash/lib/op1_usuarios.sh` | Se añadieron `wtmpdb`, `loginctl` y `journalctl` como fuentes de respaldo |
| 2 | Los menús quedaban en un **bucle infinito** al terminarse la entrada (Ctrl+D o entrada redirigida) | `bash/admin_tool.sh`, `powershell/AdminTool.ps1` | Se detecta el fin de la entrada y el programa termina |
| 3 | Todo archivo **oculto** se reportaba como fallido en el backup, porque `Get-Item` sin `-Force` no devuelve archivos ocultos | `powershell/lib/Op5-Backup.ps1` | Se añadió `-Force` a `Get-Item` |
| 4 | La opción 1 listaba cuentas de servicio con UID alto (p. ej. `libvirt-qemu`, UID 64055) como si fueran usuarios creados | `bash/lib/op1_usuarios.sh` | Se acotó el rango con `UID_MAX` de `/etc/login.defs` |
| 5 | Los nombres largos de volúmenes LVM desalineaban la tabla de la opción 2 | `bash/lib/op2_discos.sh` | Se amplió la columna a 34 caracteres |
| 6 | La opción 1 mostraba una fecha de hace meses para el usuario actual, porque Windows no actualiza `LastLogon` en las cuentas Microsoft | `powershell/lib/Op1-Usuarios.ps1` | Se compara con el inicio de la sesión vigente (`Win32_LogonSession`) y se usa la fecha más reciente |
| 7 | La fecha obtenida con `last` salía cortada en ingresos locales (p. ej. `seat0 login screen`), porque se leía por número de columna | `bash/lib/op1_usuarios.sh` | La fecha se busca por su forma con una expresión regular |

## Cómo repetir las pruebas

```bash
# Sintaxis de todos los scripts de BASH, sin ejecutarlos
for f in bash/admin_tool.sh bash/lib/*.sh; do bash -n "$f" && echo "ok $f"; done

# Herramienta BASH completa
cd bash && sudo ./admin_tool.sh
```

```powershell
# Sintaxis de todos los scripts de PowerShell, sin ejecutarlos
Get-ChildItem powershell -Filter *.ps1 -Recurse | ForEach-Object {
    $e = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$e)
    if ($e.Count) { "FALLA $($_.Name)"; $e } else { "ok $($_.Name)" }
}

# Herramienta PowerShell completa (como Administrador)
powershell -ExecutionPolicy Bypass -File .\powershell\AdminTool.ps1
```
