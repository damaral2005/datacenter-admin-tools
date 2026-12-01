#!/usr/bin/env bash
# =============================================================================
# Opción 2 - Filesystems / discos conectados con su tamaño y espacio libre
#            (en bytes).
# Responsable: Integrante 1
#
# Se usa 'df -B1' (tamaño de bloque = 1 byte) para obtener los valores exactos
# en bytes. Se excluyen los filesystems virtuales (tmpfs, devtmpfs, overlay,
# squashfs de snaps, etc.) que no corresponden a discos reales.
# =============================================================================

opcion2_discos() {
    print_header "2. FILESYSTEMS / DISCOS CONECTADOS"
    require_cmd df || return

    # La columna del filesystem es ancha porque los volúmenes LVM tienen
    # nombres largos (ej: /dev/mapper/ubuntu--vg-ubuntu--lv).
    printf "\n%-34s %-8s %22s %22s %7s  %s\n" \
        "FILESYSTEM" "TIPO" "TAMAÑO (bytes)" "LIBRE (bytes)" "%LIBRE" "MONTADO EN"
    printf "%-34s %-8s %22s %22s %7s  %s\n" \
        "----------------------------------" "--------" "----------------------" "----------------------" "-------" "----------------"

    local count=0 fs type size avail target
    while read -r fs type size avail target; do
        printf "%-34s %-8s %22s %22s %6s%%  %s\n" \
            "$fs" "$type" "$(format_bytes "$size")" "$(format_bytes "$avail")" \
            "$(percent "$avail" "$size")" "$target"
        count=$((count + 1))
    done < <(df -B1 --output=source,fstype,size,avail,target \
                -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs 2>/dev/null \
             | tail -n +2 | sort -k1,1)

    echo
    info "Total de filesystems: ${count}"

    # Información adicional: discos físicos detectados (si lsblk existe).
    if command -v lsblk >/dev/null 2>&1; then
        echo
        echo "${C_BOLD}Discos físicos detectados (lsblk):${C_RESET}"
        lsblk -b -d -o NAME,SIZE,TYPE,MODEL 2>/dev/null | grep -v -E "loop|ram" \
            | awk 'NR==1 {printf "%-12s %22s %-6s %s\n", $1, "SIZE (bytes)", $3, $4; next}
                   {m=""; for(i=4;i<=NF;i++) m=m" "$i; printf "%-12s %22s %-6s%s\n", $1, $2, $3, m}'
    fi
}
