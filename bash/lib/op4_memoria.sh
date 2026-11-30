#!/usr/bin/env bash
# =============================================================================
# Opción 4 - Cantidad de memoria libre y cantidad del espacio de swap en uso
#            (en bytes y porcentaje).
# Responsable: Integrante 2
#
# Se lee /proc/meminfo (valores en kB, hay que multiplicar por 1024).
#   MemFree       RAM totalmente sin usar.
#   MemAvailable  la que realmente pueden usar los programas (incluye caché
#                 liberable).
#   Swap en uso = SwapTotal - SwapFree.
# Para comprobar: free -b (columna "free" = MemFree, "available" =
# MemAvailable, fila "Swap" columna "used").
# =============================================================================

opcion4_memoria() {
    print_header "4. MEMORIA LIBRE Y SWAP EN USO"

    # Lee un campo de /proc/meminfo y lo devuelve en BYTES (viene en kB)
    _mem() { awk -v k="$1:" '$1 == k { print $2 * 1024 }' /proc/meminfo; }

    local mem_total mem_free mem_avail swap_total swap_free swap_used
    mem_total=$(_mem MemTotal); mem_free=$(_mem MemFree)
    mem_avail=$(_mem MemAvailable)
    swap_total=$(_mem SwapTotal); swap_free=$(_mem SwapFree)
    swap_used=$((swap_total - swap_free))

    echo
    echo "MEMORIA RAM"
    printf " %-28s %22s bytes (%s)\n" "Total:" "$(format_bytes $mem_total)" "$(human_bytes $mem_total)"
    printf " %-28s %22s bytes (%s) %s%%\n" "Libre (MemFree):" "$(format_bytes $mem_free)" \
            "$(human_bytes $mem_free)" "$(percent $mem_free $mem_total)"
    printf " %-28s %22s bytes (%s) %s%%\n" "Disponible (MemAvailable):" "$(format_bytes $mem_avail)" \
            "$(human_bytes $mem_avail)" "$(percent $mem_avail $mem_total)"
    echo
    echo "SWAP"
    # Si no hay swap no se divide entre cero.
    if [[ "$swap_total" -eq 0 ]]; then
         warn "No hay swap configurada en este sistema."
         return
    fi
    printf " %-28s %22s bytes (%s)\n" "Total:" "$(format_bytes $swap_total)" "$(human_bytes $swap_total)"
    printf " %-28s %22s bytes (%s) %s%%\n" "En uso:" "$(format_bytes $swap_used)" \
            "$(human_bytes $swap_used)" "$(percent $swap_used $swap_total)"
}
