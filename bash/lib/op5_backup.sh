#!/usr/bin/env bash
# =============================================================================
# Opción 5 - Copia de seguridad (backup) de un directorio especificado a una
#            memoria USB, más un catálogo con los nombres de los archivos y su
#            fecha de última modificación.
# Responsable: Integrante 3
#
# Comandos usados y por qué:
#   lsblk -o NAME,TRAN,RM,...  TRAN es el transporte del dispositivo ("usb") y
#                              RM indica si es removible (1). Con esas dos
#                              columnas se identifican las memorias USB.
#   du -sb                     tamaño total del directorio de origen en bytes
#                              (-s resumen, -b bytes) para comparar con el
#                              espacio libre.
#   df -B1 --output=avail      espacio libre del destino en bytes exactos
#                              (bloques de 1 byte).
#   cp -r --preserve=timestamps  copia recursiva conservando las fechas de
#                              modificación. No se usa 'cp -a' porque intentaría
#                              copiar dueño y permisos, algo que FAT32/exFAT (el
#                              formato típico de una USB) no soporta y haría
#                              fallar la copia.
#   find -printf               genera el catálogo: %P es la ruta relativa al
#                              origen, %f el nombre del archivo, %s el tamaño y
#                              %TY-%Tm-%Td %TH:%TM:%.2TS la fecha/hora de última
#                              modificación (mtime).
#
# Las fechas del catálogo se toman del ORIGEN porque son las reales del archivo;
# así el catálogo sigue siendo válido aunque el sistema de archivos de la USB
# redondee las marcas de tiempo (FAT32 tiene precisión de 2 segundos).
# =============================================================================

# Lista los puntos de montaje candidatos a memoria USB.
# Se combinan dos fuentes: lsblk (dispositivos con TRAN=usb o RM=1) y las rutas
# donde los escritorios Linux montan automáticamente los medios extraíbles.
_usb_mountpoints() {
    if command -v lsblk >/dev/null 2>&1; then
        # -P da salida "CLAVE=valor" fácil de evaluar y a prueba de espacios.
        lsblk -P -o NAME,TRAN,RM,HOTPLUG,MOUNTPOINT 2>/dev/null | while read -r line; do
            eval "$line" 2>/dev/null || continue
            [[ -z "$MOUNTPOINT" ]] && continue
            if [[ "$TRAN" == "usb" || "$RM" == "1" || "$HOTPLUG" == "1" ]]; then
                echo "$MOUNTPOINT"
            fi
        done
    fi
    # Montajes automáticos de escritorio (udisks2).
    ls -d /media/*/* /media/* /run/media/*/* /mnt/* 2>/dev/null
}

opcion5_backup() {
    print_header "5. COPIA DE SEGURIDAD (BACKUP) A MEMORIA USB"
    require_cmd du || return
    require_cmd df || return

    # ---------------------------------------------------------------- ORIGEN
    local origen
    read -r -p "Directorio a respaldar: " origen
    origen="${origen%\"}"; origen="${origen#\"}"          # quita comillas pegadas
    origen="${origen/#\~/$HOME}"                          # expande ~
    if [[ -z "$origen" ]]; then
        error "No ingresó ningún directorio."; return
    fi
    if [[ ! -e "$origen" ]]; then
        error "'$origen' no existe."; return
    fi
    if [[ ! -d "$origen" ]]; then
        error "'$origen' existe pero no es un directorio."; return
    fi
    if [[ ! -r "$origen" ]]; then
        error "No hay permiso de lectura sobre '$origen'."; return
    fi
    origen=$(realpath "$origen")

    # ---------------------------------------------------------------- DESTINO
    echo
    echo "${C_BOLD}Memorias USB / medios removibles detectados:${C_RESET}"
    local encontrados
    encontrados=$(_usb_mountpoints | sort -u)
    if [[ -z "$encontrados" ]]; then
        warn "No se detectó ninguna memoria USB montada."
        echo "   Conéctela y verifique con 'lsblk'. Si no se monta sola:"
        echo "     sudo mkdir -p /mnt/usb && sudo mount /dev/sdb1 /mnt/usb"
    else
        # Para cada punto de montaje se muestra su espacio libre.
        local mp libre_mp
        while read -r mp; do
            libre_mp=$(df -B1 --output=avail "$mp" 2>/dev/null | tail -n 1 | tr -d ' ')
            printf "   %-40s libre: %s\n" "$mp" "$(human_bytes "${libre_mp:-0}")"
        done <<< "$encontrados"
    fi
    echo
    local destino
    read -r -p "Punto de montaje de la USB (ej: /media/$USER/MIUSB): " destino
    destino="${destino%\"}"; destino="${destino#\"}"
    destino="${destino/#\~/$HOME}"
    if [[ -z "$destino" ]]; then
        error "No ingresó ningún destino."; return
    fi
    if [[ ! -d "$destino" ]]; then
        error "'$destino' no existe o no es un directorio. ¿Está montada la USB?"; return
    fi
    if [[ ! -w "$destino" ]]; then
        error "No hay permiso de escritura en '$destino'."; return
    fi
    destino=$(realpath "$destino")

    # Aviso (no error) si el destino no parece un medio removible: el profesor
    # puede querer probar con una carpeta normal.
    if ! grep -qxF "$destino" <<< "$encontrados"; then
        warn "'$destino' no figura entre los medios removibles detectados."
    fi

    # El destino no puede estar dentro del origen: 'cp -r' se copiaría a sí
    # mismo de forma recursiva y llenaría el disco.
    if [[ "$destino" == "$origen" || "$destino" == "$origen/"* ]]; then
        error "El destino está dentro del directorio a respaldar. Elija otra ubicación."
        return
    fi

    # ---------------------------------------------------- ESPACIO DISPONIBLE
    local necesario libre
    necesario=$(du -sb "$origen" 2>/dev/null | cut -f1)
    libre=$(df -B1 --output=avail "$destino" 2>/dev/null | tail -n 1 | tr -d ' ')
    if [[ -z "$necesario" || -z "$libre" ]]; then
        error "No se pudo calcular el espacio necesario o disponible."; return
    fi
    echo
    printf " %-22s %s (%s bytes)\n" "Tamaño del origen:" "$(human_bytes "$necesario")" "$(format_bytes "$necesario")"
    printf " %-22s %s (%s bytes)\n" "Espacio libre USB:"  "$(human_bytes "$libre")"     "$(format_bytes "$libre")"
    if (( necesario > libre )); then
        error "Espacio insuficiente: se necesitan $(human_bytes "$necesario") y solo hay $(human_bytes "$libre")."
        return
    fi

    # FAT32 no admite archivos de más de 4 GiB: se avisa antes de intentar.
    local fstype_destino
    fstype_destino=$(df --output=fstype "$destino" 2>/dev/null | tail -n 1 | tr -d ' ')
    if [[ "$fstype_destino" == "vfat" || "$fstype_destino" == "msdos" ]]; then
        local grandes
        grandes=$(find "$origen" -type f -size +4194304k -printf 'x\n' 2>/dev/null | wc -l)
        if (( grandes > 0 )); then
            error "La USB está formateada en FAT32 y hay $grandes archivo(s) de más de 4 GB: no se pueden copiar."
            echo "   Formatee la memoria en exFAT o NTFS para respaldar esos archivos."
            return
        fi
    fi

    # ------------------------------------------------------------ LA COPIA
    # Carpeta con marca de tiempo para no sobrescribir backups anteriores.
    local carpeta
    carpeta="${destino}/backup_$(basename "$origen")_$(date +%Y%m%d_%H%M%S)"
    if ! mkdir -p "$carpeta"; then
        error "No se pudo crear la carpeta '$carpeta'."; return
    fi

    info "Copiando $(human_bytes "$necesario") desde '$origen'..."
    # "$origen/." copia el CONTENIDO del directorio (incluidos los archivos
    # ocultos) dentro de la carpeta de backup.
    if ! cp -r --preserve=timestamps "$origen/." "$carpeta/" 2>/tmp/op5_cp_err.$$; then
        error "Falló la copia de archivos:"
        sed 's/^/   /' /tmp/op5_cp_err.$$ | head -n 5
        rm -f /tmp/op5_cp_err.$$
        warn "La carpeta '$carpeta' puede haber quedado incompleta."
        return
    fi
    rm -f /tmp/op5_cp_err.$$

    # Se reafirma la fecha de los archivos que quedaron con una más reciente que
    # la del origen. Pasa con una USB FAT32 montada en WSL: 'cp' pone la fecha con
    # el archivo aún abierto y el sistema la cambia por la actual al cerrarlo.
    # -nt = "más nuevo que"; touch -r copia la fecha de un archivo de referencia.
    local rel
    while IFS= read -r -d '' rel; do
        if [[ "$carpeta/$rel" -nt "$origen/$rel" ]]; then
            touch -c -r "$origen/$rel" "$carpeta/$rel" 2>/dev/null
        fi
    done < <(cd "$origen" && find . -type f -print0 2>/dev/null)

    # ------------------------------------------------------------ CATÁLOGO
    # Catálogo con el nombre de cada archivo y su fecha de última modificación.
    local catalogo="${carpeta}/catalogo.csv"
    echo "archivo,nombre,ultima_modificacion,tamano_bytes" > "$catalogo"
    # Se separan los campos con tabulador y awk los convierte a CSV, duplicando
    # las comillas internas para no romper el formato.
    find "$origen" -type f -printf '%P\t%f\t%TY-%Tm-%Td %TH:%TM:%.2TS\t%s\n' 2>/dev/null \
        | sort \
        | awk -F'\t' 'BEGIN{OFS=""} {
              gsub(/"/, "\"\"", $1); gsub(/"/, "\"\"", $2);
              print "\"", $1, "\",\"", $2, "\",\"", $3, "\",", $4
          }' >> "$catalogo"

    # ------------------------------------------------------------- RESUMEN
    local copiados en_origen
    en_origen=$(find "$origen"  -type f -printf 'x\n' 2>/dev/null | wc -l)
    copiados=$(find "$carpeta" -type f -printf 'x\n' 2>/dev/null | wc -l)
    copiados=$((copiados - 1))   # no se cuenta catalogo.csv

    echo
    info "Backup completado."
    printf " %-22s %s\n" "Carpeta destino:"   "$carpeta"
    printf " %-22s %s de %s\n" "Archivos copiados:" "$copiados" "$en_origen"
    printf " %-22s %s (%s bytes)\n" "Tamaño copiado:" "$(human_bytes "$necesario")" "$(format_bytes "$necesario")"
    printf " %-22s %s\n" "Catálogo:" "$catalogo"

    if (( copiados != en_origen )); then
        warn "La cantidad de archivos no coincide: revise los permisos de lectura del origen."
    fi
    echo
    echo "${C_BOLD}Primeras líneas del catálogo:${C_RESET}"
    head -n 6 "$catalogo" | sed 's/^/   /'
}
