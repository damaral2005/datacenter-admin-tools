#!/usr/bin/env bash
# =============================================================================
# Opción 3 - Nombre y tamaño de los 10 archivos más grandes de un disco o
#            filesystem que el usuario especifica, con su ruta completa.
# Responsable: Integrante 2
#
#   find         recorre el árbol de directorios.
#     -xdev      no se sale del filesystem elegido (si eligen "/" no entra en
#                /mnt/usb, /proc, etc.).
#     -type f    solo archivos regulares.
#     -printf '%s\t%p\n'  tamaño en bytes y ruta completa separados por un
#                tabulador (el tabulador permite espacios en el nombre).
#   2>/dev/null  descarta los mensajes de "Permiso denegado".
#   sort -nr     ordena numéricamente de mayor a menor.
#   head -n 10   toma los 10 primeros.
# =============================================================================

opcion3_archivos_grandes() {
    print_header "3. LOS 10 ARCHIVOS MÁS GRANDES DE UN FILESYSTEM"

    # Lista de filesystems para que el usuario sepa qué escribir.
    echo "Filesystems disponibles:"
    df -h --output=target,size,fstype -x tmpfs -x devtmpfs -x squashfs -x overlay
    echo
    local fs
    read -r -p "Ingrese el punto de montaje (ej: / o /home): " fs

    # Validación de la entrada.
    if [[ -z "$fs" ]]; then error "No ingresó ninguna ruta."; return; fi
    if [[ ! -d "$fs" ]]; then error "'$fs' no existe o no es un directorio."; return; fi

    info "Buscando en '$fs', esto puede tardar..."
    printf "\n%-4s %20s %12s %s\n" "#" "TAMAÑO (bytes)" "LEGIBLE" "RUTA COMPLETA"

    local n=0 size path
    # IFS=$'\t' separa cada línea por el tabulador: tamaño | ruta.
    while IFS=$'\t' read -r size path; do
        n=$((n + 1))
        printf "%-4s %20s %12s %s\n" "$n" "$(format_bytes "$size")" \
               "$(human_bytes "$size")" "$path"
    done < <(find "$fs" -xdev -type f -printf '%s\t%p\n' 2>/dev/null \
             | sort -t $'\t' -k1,1 -nr | head -n 10)

    [[ $n -eq 0 ]] && warn "No se encontraron archivos."
    [[ $EUID -ne 0 ]] && warn "Sin sudo algunas carpetas no se pueden leer."
}
