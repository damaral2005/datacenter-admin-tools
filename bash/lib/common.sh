#!/usr/bin/env bash
# =============================================================================
# common.sh - Funciones utilitarias compartidas por todas las opciones.
# Este archivo es cargado (source) por admin_tool.sh. No se ejecuta solo.
# =============================================================================

# Colores (se desactivan si la salida no es una terminal)
if [[ -t 1 ]]; then
    C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_CYAN=$'\e[36m'
    C_GREEN=$'\e[32m'; C_YELLOW=$'\e[33m'; C_RED=$'\e[31m'
else
    C_RESET=""; C_BOLD=""; C_CYAN=""; C_GREEN=""; C_YELLOW=""; C_RED=""
fi

# Imprime un encabezado de sección.
# Uso: print_header "Titulo"
print_header() {
    local title="$1"
    echo
    echo "${C_CYAN}${C_BOLD}==================================================================${C_RESET}"
    echo "${C_CYAN}${C_BOLD}  ${title}${C_RESET}"
    echo "${C_CYAN}${C_BOLD}==================================================================${C_RESET}"
}

# Mensajes con formato.
info()  { echo "${C_GREEN}[INFO]${C_RESET} $*"; }
warn()  { echo "${C_YELLOW}[AVISO]${C_RESET} $*"; }
error() { echo "${C_RED}[ERROR]${C_RESET} $*" >&2; }

# Pausa hasta que el usuario presione ENTER.
pause() {
    echo
    read -r -p "Presione ENTER para volver al menú..." _
}

# Formatea un número entero de bytes con separador de miles.
# Uso: format_bytes 123456789   ->  123,456,789
format_bytes() {
    # Se usa sed para no depender del locale instalado en la máquina.
    echo "$1" | sed ':a;s/\B[0-9]\{3\}\>/,&/;ta'
}

# Convierte bytes a una representación legible (KB, MB, GB, TB).
# Uso: human_bytes 1073741824   ->  1.00 GB
human_bytes() {
    awk -v b="$1" 'BEGIN {
        split("B KB MB GB TB PB", u, " ");
        i = 1;
        while (b >= 1024 && i < 6) { b /= 1024; i++ }
        printf "%.2f %s", b, u[i]
    }'
}

# Calcula un porcentaje con dos decimales.
# Uso: percent 25 200   ->  12.50
percent() {
    awk -v p="$1" -v t="$2" 'BEGIN { if (t == 0) print "0.00"; else printf "%.2f", (p / t) * 100 }'
}

# Verifica que un comando exista.
# Uso: require_cmd df || return
require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        error "El comando '$1' no está disponible en este sistema."
        return 1
    fi
}
