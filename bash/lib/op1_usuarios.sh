#!/usr/bin/env bash
# =============================================================================
# Opción 1 - Usuarios creados en el sistema y fecha/hora de su último login.
# Responsable: Integrante 1
#
# "Usuarios creados" = cuentas de personas: UID >= UID_MIN (normalmente 1000,
# se lee de /etc/login.defs) más la cuenta root. Se excluye 'nobody'.
#
# Para el último login se intenta, en orden:
#   1. lastlog2  (distribuciones nuevas, p.ej. Ubuntu 24.10+ / Debian 13)
#   2. lastlog   (clásico, lee /var/log/lastlog)
#   3. last      (lee /var/log/wtmp)
# =============================================================================

# Devuelve el último login de un usuario como texto, o "Nunca ha ingresado".
_ultimo_login() {
    local user="$1" line

    if command -v lastlog2 >/dev/null 2>&1; then
        # Formato: Username  Port  From  Latest
        line=$(lastlog2 -u "$user" 2>/dev/null | tail -n +2)
        if [[ -n "$line" && "$line" != *"Never logged in"* ]]; then
            # Las últimas 5 columnas corresponden a la fecha (ej: Fri Nov 29 13:05:01 2026)
            echo "$line" | awk '{n=NF; print $(n-4), $(n-3), $(n-2), $(n-1), $n}'
            return
        fi
    fi

    if command -v lastlog >/dev/null 2>&1; then
        line=$(lastlog -u "$user" 2>/dev/null | tail -n +2)
        if [[ -n "$line" && "$line" != *"Never logged in"* && "$line" != *"Nunca"* ]]; then
            # Ej: juan  pts/0  192.168.1.5  Fri Nov 29 13:05:01 -0500 2026
            echo "$line" | awk '{n=NF; print $(n-5), $(n-4), $(n-3), $(n-2), $(n-1), $n}'
            return
        fi
    fi

    if command -v last >/dev/null 2>&1; then
        # -F muestra fecha/hora completas; nos quedamos con la primera línea.
        line=$(last -F -n 1 "$user" 2>/dev/null | head -n 1)
        if [[ -n "$line" && "$line" != wtmp* && "$line" != "" ]]; then
            # Ej: juan pts/0 1.2.3.4 Fri Nov 29 13:05:01 2026 - Fri Nov ...
            echo "$line" | awk '{print $4, $5, $6, $7, $8}'
            return
        fi
    fi

    echo "Nunca ha ingresado"
}

opcion1_usuarios() {
    print_header "1. USUARIOS DEL SISTEMA Y SU ÚLTIMO INGRESO"

    local uid_min
    uid_min=$(awk '/^UID_MIN/ {print $2}' /etc/login.defs 2>/dev/null)
    uid_min=${uid_min:-1000}

    printf "\n%-20s %-8s %-25s %s\n" "USUARIO" "UID" "DIRECTORIO HOME" "ÚLTIMO INGRESO"
    printf "%-20s %-8s %-25s %s\n" "--------------------" "--------" "-------------------------" "------------------------------"

    local total=0 user uid home
    # getent incluye usuarios locales y de servicios de directorio (LDAP, etc.)
    while IFS=: read -r user _ uid _ _ home _; do
        if [[ "$uid" -eq 0 || ( "$uid" -ge "$uid_min" && "$user" != "nobody" ) ]]; then
            printf "%-20s %-8s %-25s %s\n" "$user" "$uid" "$home" "$(_ultimo_login "$user")"
            total=$((total + 1))
        fi
    done < <(getent passwd 2>/dev/null || cat /etc/passwd)

    echo
    info "Total de usuarios: ${total}"
    if [[ $EUID -ne 0 ]]; then
        warn "Ejecute como root (sudo) si alguna fecha de último ingreso no aparece."
    fi
}
