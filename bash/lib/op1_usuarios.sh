#!/usr/bin/env bash
# =============================================================================
# Opción 1 - Usuarios creados en el sistema y fecha/hora de su último login.
# Responsable: Integrante 1
#
# "Usuarios creados" = cuentas de personas. Se toman root (UID 0) y las cuentas
# con UID entre UID_MIN y UID_MAX (normalmente 1000 y 60000), ambos leídos de
# /etc/login.defs. Ese es justamente el rango que useradd asigna a los usuarios
# normales, así que quedan fuera las cuentas de servicio (daemon, www-data,
# libvirt-qemu, nobody, ...) que no las creó el administrador.
#
# El último login se busca en varias fuentes porque ninguna existe en todas las
# distribuciones. Se prueban en este orden:
#   1. lastlog2    (Ubuntu 24.10+ / Debian 13: reemplazo de lastlog, usa SQLite)
#   2. wtmpdb      (el nuevo registro de logins basado en SQLite)
#   3. lastlog     (clásico, lee /var/log/lastlog)
#   4. last        (lee /var/log/wtmp)
#   5. loginctl    (systemd: sesiones activas, con su Timestamp de inicio)
#   6. journalctl  (systemd: mensajes "New session ... of user ..." de logind)
#
# OJO: Ubuntu 26.04 ya NO instala last/lastlog/lastlog2 por defecto (el paquete
# util-linux dejó de traerlos), por eso hacen falta los respaldos 5 y 6. Sin
# ellos la columna saldría "Nunca ha ingresado" para todos los usuarios.
# =============================================================================

# Caché usuario -> epoch del último inicio de sesión visto vía systemd.
declare -A _ULTIMA_SESION

# Guarda un inicio de sesión si es más reciente que el ya registrado.
_registrar_sesion() {
    local usuario="$1" epoch="$2"
    [[ -z "$usuario" || -z "$epoch" ]] && return
    [[ "$epoch" =~ ^[0-9]+$ ]] || return
    if [[ -z "${_ULTIMA_SESION[$usuario]:-}" ]] || (( epoch > ${_ULTIMA_SESION[$usuario]} )); then
        _ULTIMA_SESION["$usuario"]="$epoch"
    fi
}

# Llena la caché con la información de systemd (se hace una sola vez por
# ejecución de la opción, no una vez por usuario).
_cargar_sesiones_systemd() {
    _ULTIMA_SESION=()

    # --- loginctl: sesiones vigentes (incluye la del usuario actual) ---------
    if command -v loginctl >/dev/null 2>&1; then
        local id usuario ts
        while read -r id _; do
            [[ -z "$id" ]] && continue
            usuario=$(loginctl show-session "$id" -p Name      --value 2>/dev/null)
            ts=$(     loginctl show-session "$id" -p Timestamp --value 2>/dev/null)
            [[ -z "$usuario" || -z "$ts" ]] && continue
            _registrar_sesion "$usuario" "$(date -d "$ts" +%s 2>/dev/null)"
        done < <(loginctl list-sessions --no-legend 2>/dev/null)
    fi

    # --- journalctl: sesiones ya cerradas que quedaron en el journal ---------
    # systemd-logind registra "New session '3' of user 'wick' ..." (el formato
    # con comillas es el nuevo; el antiguo era "New session 3 of user wick.").
    # La expresión regular acepta ambos.
    if command -v journalctl >/dev/null 2>&1; then
        local fecha usuario
        while read -r usuario fecha; do
            _registrar_sesion "$usuario" "$(date -d "$fecha" +%s 2>/dev/null)"
        done < <(journalctl -q --no-pager -o short-iso -g 'New session .* of user' 2>/dev/null \
                 | sed -nE "s/^([0-9T:+-]+)[[:space:]].*of user '?([^' ]+)'?[[:space:].].*$/\2 \1/p")
    fi
}

# Devuelve el último login de un usuario como texto, o "Nunca ha ingresado".
_ultimo_login() {
    local user="$1" line

    # 1. lastlog2: formato "Username Port From Latest"
    if command -v lastlog2 >/dev/null 2>&1; then
        line=$(lastlog2 -u "$user" 2>/dev/null | tail -n +2)
        if [[ -n "$line" && "$line" != *"Never logged in"* ]]; then
            # Las últimas 5 columnas son la fecha (ej: Fri Nov 29 13:05:01 2026)
            echo "$line" | awk '{n=NF; print $(n-4), $(n-3), $(n-2), $(n-1), $n}'
            return
        fi
    fi

    # 2. wtmpdb: el nuevo registro de logins (misma idea que 'last')
    if command -v wtmpdb >/dev/null 2>&1; then
        line=$(wtmpdb last "$user" 2>/dev/null | grep -v '^wtmp' | head -n 1)
        if [[ -n "$line" ]]; then
            echo "$line" | awk '{print $4, $5, $6, $7}'
            return
        fi
    fi

    # 3. lastlog clásico (/var/log/lastlog)
    if command -v lastlog >/dev/null 2>&1; then
        line=$(lastlog -u "$user" 2>/dev/null | tail -n +2)
        if [[ -n "$line" && "$line" != *"Never logged in"* && "$line" != *"Nunca"* ]]; then
            # Ej: juan pts/0 192.168.1.5 Fri Nov 29 13:05:01 -0500 2026
            echo "$line" | awk '{n=NF; print $(n-5), $(n-4), $(n-3), $(n-2), $(n-1), $n}'
            return
        fi
    fi

    # 4. last (/var/log/wtmp). -F muestra la fecha/hora completa.
    if command -v last >/dev/null 2>&1; then
        line=$(last -F -n 1 "$user" 2>/dev/null | head -n 1)
        if [[ -n "$line" && "$line" != wtmp* ]]; then
            echo "$line" | awk '{print $4, $5, $6, $7, $8}'
            return
        fi
    fi

    # 5 y 6. Caché de systemd (loginctl + journalctl)
    if [[ -n "${_ULTIMA_SESION[$user]:-}" ]]; then
        date -d "@${_ULTIMA_SESION[$user]}" '+%Y-%m-%d %H:%M:%S' 2>/dev/null
        return
    fi

    echo "Nunca ha ingresado"
}

opcion1_usuarios() {
    print_header "1. USUARIOS DEL SISTEMA Y SU ÚLTIMO INGRESO"

    # Rango de UID de los usuarios normales, según /etc/login.defs.
    local uid_min uid_max
    uid_min=$(awk '/^UID_MIN/ {print $2}' /etc/login.defs 2>/dev/null)
    uid_max=$(awk '/^UID_MAX/ {print $2}' /etc/login.defs 2>/dev/null)
    uid_min=${uid_min:-1000}
    uid_max=${uid_max:-60000}

    _cargar_sesiones_systemd

    printf "\n%-20s %-8s %-25s %s\n" "USUARIO" "UID" "DIRECTORIO HOME" "ÚLTIMO INGRESO"
    printf "%-20s %-8s %-25s %s\n" "--------------------" "--------" "-------------------------" "------------------------------"

    local total=0 user uid home
    # getent incluye usuarios locales y de servicios de directorio (LDAP, etc.)
    while IFS=: read -r user _ uid _ _ home _; do
        if [[ "$uid" -eq 0 || ( "$uid" -ge "$uid_min" && "$uid" -le "$uid_max" && "$user" != "nobody" ) ]]; then
            printf "%-20s %-8s %-25s %s\n" "$user" "$uid" "$home" "$(_ultimo_login "$user")"
            total=$((total + 1))
        fi
    done < <(getent passwd 2>/dev/null || cat /etc/passwd)

    echo
    info "Total de usuarios: ${total}  (root + UID ${uid_min}-${uid_max}, según /etc/login.defs)"
    if [[ $EUID -ne 0 ]]; then
        warn "Ejecute como root (sudo) si alguna fecha de último ingreso no aparece."
    fi
}
