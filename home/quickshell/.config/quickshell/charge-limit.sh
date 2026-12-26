#!/usr/bin/env bash
# Límite de carga de la batería vía UPower (sin root; UPower guarda la elección
# y la vuelve a aplicar al arrancar).
#   charge-limit.sh get       imprime el modo actual: careful | full
#   charge-limit.sh careful   deja de cargar en el límite de UPower (80 %)
#   charge-limit.sh full      carga hasta el 100 %
#   charge-limit.sh toggle    alterna entre los dos
# Siempre imprime el modo resultante; "unsupported" si el equipo no lo permite.
set -u

svc=org.freedesktop.UPower
iface=$svc.Device

prop() { busctl get-property "$svc" "$1" "$iface" "$2" 2>/dev/null | cut -d' ' -f2; }

dev=""
for d in $(upower -e | grep '/battery_BAT'); do
    [[ "$(prop "$d" ChargeThresholdSupported)" == true ]] && { dev=$d; break; }
done
[[ -n "$dev" ]] || { echo unsupported; exit 1; }

mode() { [[ "$(prop "$dev" ChargeThresholdEnabled)" == true ]] && echo careful || echo full; }
set_limit() { busctl call "$svc" "$dev" "$iface" EnableChargeThreshold b "$1" >/dev/null; }

rc=0
case "${1:-get}" in
    get)     ;;
    careful) set_limit true || rc=1 ;;
    full)    set_limit false || rc=1 ;;
    toggle)  if [[ "$(mode)" == careful ]]; then set_limit false; else set_limit true; fi || rc=1 ;;
    *)       echo "uso: ${0##*/} [get|careful|full|toggle]" >&2; exit 2 ;;
esac
mode
exit $rc
