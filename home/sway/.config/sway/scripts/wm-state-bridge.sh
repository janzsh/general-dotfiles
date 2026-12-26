#!/usr/bin/env bash
# Traduce el stream de eventos de sway al mismo esquema json que usan
# qtile y Quickshell (~/.cache/wm-state.json), para que Quickshell no
# tenga que saber qué compositor está corriendo.
set -euo pipefail

STATE_FILE="$HOME/.cache/wm-state.json"
mkdir -p "$(dirname "$STATE_FILE")"

write_state() {
    # Siempre los 10 workspaces (1-9 y 0). "open" = tiene ventanas (no solo existir).
    jq -n --argjson ws "$(swaymsg -t get_workspaces)" --argjson tree "$(swaymsg -t get_tree)" '
        ([$tree | .. | objects | select(.type? == "workspace" and (.num? // -1) >= 1)
          | {key: (.num | tostring),
             value: ([(.nodes + .floating_nodes)[] | .. | objects | select(.pid? != null)] | length)}]
         | from_entries) as $count
        # Apps de cada workspace, una entrada por app con sus ventanas.
        | ([$tree | .. | objects | select(.type? == "workspace" and (.num? // -1) >= 1)
            | {key: (.num | tostring),
               value: ([(.nodes + .floating_nodes)[] | .. | objects | select(.pid? != null)
                        | (.app_id // .window_properties.class // "?")]
                   | reduce .[] as $a ([]; (map(.app) | index($a)) as $i
                       | if $i == null then . + [{app: $a, count: 1}] else .[$i].count += 1 end))}]
            | from_entries) as $apps
        # Ventanas del workspace enfocado, en orden del árbol (= orden de las
        # pestañas), para el selector de ventanas.
        | ([$tree | .. | objects | select(.type? == "workspace" and (.num? // -1) >= 1)
            | select(any(.. | objects; .focused? == true))
            | [(.nodes + .floating_nodes)[] | .. | objects | select(.pid? != null)
               | {app: (.app_id // .window_properties.class // "?"), id: .id,
                  title: (.name // ""), focused: .focused}]] | first // []) as $wins
        | {
            groups: [range(1; 11) as $n
                | ($ws | map(select(.num == $n)) | first) as $w
                | ($count[$n | tostring] // 0) as $c
                | {name: (if $n == 10 then "0" else ($n | tostring) end),
                   focused: ($w.focused // false),
                   urgent: ($w.urgent // false),
                   open: ($c > 0),
                   windows: $c,
                   apps: ($apps[$n | tostring] // [])}],
            windows: $wins,
            layout: "sway"
        }' > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
}

write_state
swaymsg -t subscribe -m '["workspace", "window"]' | while read -r _; do
    write_state
done
