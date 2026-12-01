#!/usr/bin/env bash
# =============================================================================
#  Herramienta de Administración de Data Center - Versión BASH
#  Universidad Icesi - Sistemas Operacionales - Proyecto Final
#
#  Uso:   sudo ./admin_tool.sh
#  (Se recomienda ejecutar como root para que las opciones 1 y 3 puedan leer
#   toda la información del sistema.)
# =============================================================================

set -o pipefail

# Directorio donde está este script (para poder ejecutarlo desde cualquier ruta)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/lib"

# Carga de módulos. Cada opción del menú vive en su propio archivo para que
# cada integrante del equipo trabaje en un archivo distinto (sin conflictos).
# shellcheck source=lib/common.sh
source "${LIB_DIR}/common.sh"
source "${LIB_DIR}/op1_usuarios.sh"          # Opción 1
source "${LIB_DIR}/op2_discos.sh"            # Opción 2
source "${LIB_DIR}/op3_archivos_grandes.sh"  # Opción 3
source "${LIB_DIR}/op4_memoria.sh"           # Opción 4
source "${LIB_DIR}/op5_backup.sh"            # Opción 5

show_menu() {
    clear 2>/dev/null || true
    echo "${C_CYAN}${C_BOLD}"
    echo "  ╔══════════════════════════════════════════════════════════════╗"
    echo "  ║        HERRAMIENTA DE ADMINISTRACIÓN DE DATA CENTER          ║"
    echo "  ║                       (versión BASH)                         ║"
    echo "  ╚══════════════════════════════════════════════════════════════╝"
    echo "${C_RESET}"
    echo "   Equipo: $(hostname)   |   Usuario: $(whoami)   |   $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "   1) Usuarios del sistema y su último ingreso (login)"
    echo "   2) Filesystems / discos conectados (tamaño y espacio libre)"
    echo "   3) Los 10 archivos más grandes de un disco / filesystem"
    echo "   4) Memoria libre y swap en uso"
    echo "   5) Copia de seguridad (backup) de un directorio a una USB"
    echo "   0) Salir"
    echo
}

main() {
    local option
    while true; do
        show_menu
        # Si 'read' falla es porque se acabó la entrada (Ctrl+D o entrada
        # redirigida): hay que salir, si no el bucle while quedaría girando.
        if ! read -r -p "   Seleccione una opción [0-5]: " option; then
            echo; info "Fin de la entrada. Hasta luego."; exit 0
        fi
        case "$option" in
            1) opcion1_usuarios ;;
            2) opcion2_discos ;;
            3) opcion3_archivos_grandes ;;
            4) opcion4_memoria ;;
            5) opcion5_backup ;;
            0) echo; info "Hasta luego."; exit 0 ;;
            *) warn "Opción inválida: '$option'. Intente de nuevo." ;;
        esac
        pause
    done
}

main "$@"
