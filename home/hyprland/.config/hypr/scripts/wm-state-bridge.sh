#!/usr/bin/env bash
# Traduce los eventos de Hyprland al mismo esquema json que usa sway
# (config/sway/scripts/wm-state-bridge.sh): ~/.cache/wm-state.json, para que
# Quickshell no tenga que saber qué compositor está corriendo.
set -euo pipefail

STATE_FILE="$HOME/.cache/wm-state.json"
SOCK="${XDG_RUNTIME_DIR:-/run/user/$UID}/hypr/${HYPRLAND_INSTANCE_SIGNATURE}/.socket2.sock"
mkdir -p "$(dirname "$STATE_FILE")"

# Ventanas que piden atención. Hyprland solo lo avisa con un evento, así que se
# recuerdan aquí hasta que se entra en su workspace o se cierran.
declare -A urgent=()
last=""

write_state() {
    local out addr
    # Siempre los 10 workspaces (1-9 y 0). "open" = tiene ventanas.
    out=$({ hyprctl -j workspaces; hyprctl -j clients; hyprctl -j activeworkspace; } |
        jq -s --arg urgent "${!urgent[*]}" '
        if length != 3 then error("respuesta incompleta de hyprctl") else . end
        | .[0] as $ws | .[1] as $cl | .[2].id as $act
        | ($urgent | split(" ")) as $urg
        | [$cl[] | select(.address | IN($urg[])) | select(.workspace.id != $act)] as $uw
        # Ventanas mapeadas del workspace enfocado, en orden de apertura (el
        # de las "pestañas" de sway), para el selector de ventanas.
        | ([$cl[] | select(.mapped and .workspace.id == $act)]
            | sort_by(.stableId)
            | map({app: (.class // "?"), id: .address, title: (.title // ""),
                   focused: (.focusHistoryID == 0)})) as $wins
        # Apps de cada workspace, una entrada por app con sus ventanas.
        | def apps($n): [$cl[] | select(.mapped and .workspace.id == $n)] | sort_by(.stableId)
            | reduce .[] as $w ([]; ($w.class // "?") as $a | (map(.app) | index($a)) as $i
                | if $i == null then . + [{app: $a, count: 1}] else .[$i].count += 1 end);
        {
            groups: [range(1; 11) as $n
                | ($ws | map(select(.id == $n)) | first) as $w
                | ($w.windows // 0) as $c
                | {name: (if $n == 10 then "0" else ($n | tostring) end),
                   focused: ($n == $act),
                   urgent: any($uw[]; .workspace.id == $n),
                   open: ($c > 0),
                   windows: $c,
                   apps: apps($n)}],
            windows: $wins,
            urgentIds: [$uw[].address],
            layout: "hyprland"
        }') || return 1

    # Olvida las urgentes ya atendidas o cerradas.
    if ((${#urgent[@]})); then
        urgent=()
        for addr in $(jq -r '.urgentIds[]' <<<"$out"); do urgent[$addr]=1; done
    fi

    # Sin cambios no se toca el archivo: Quickshell no repinta por nada.
    [[ "$out" == "$last" ]] && return 0
    printf '%s\n' "$out" >"$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE" && last=$out
}

note_event() {
    [[ "$1" == "urgent>>"* ]] && urgent["0x${1#urgent>>}"]=1
    return 0
}

# Un fallo puntual de hyprctl/jq (p. ej. durante un reload) no debe matar el
# puente: se conserva el estado anterior y se espera al siguiente evento.
write_state || true
# Los eventos llegan en ráfagas (cambiar de workspace manda varios): se juntan
# los que lleguen seguidos, hasta un tope, y se escribe el estado una vez.
socat -U - "UNIX-CONNECT:$SOCK" | while read -r ev; do
    note_event "$ev"
    for ((i = 0; i < 50; i++)); do
        read -r -t 0.01 ev || break
        note_event "$ev"
    done
    write_state || true
done
