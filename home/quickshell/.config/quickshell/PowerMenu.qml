// Menú de energía a pantalla completa: bloquear, suspender (RAM), cerrar sesión,
// reiniciar y apagar. Se abre desde la barra o por IPC: qs ipc call power toggle
// Bloquear/suspender los hace Lock.qml.
//
// Lo que cierra los programas (`closes`) no se ejecuta al momento: empieza una
// cuenta atrás de `graceMs` que se cancela con Esc, eligiendo otra cosa o
// haciendo clic fuera; Enter o un segundo clic la saltan.
// Teclas: ←/→ o Tab elegir · Enter aceptar · L S E R P directo · Esc cerrar

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    property bool shown: false
    property int windows: 0              // ventanas abiertas, para avisar
    property int current: 0
    property bool pending: false         // cuenta atrás en marcha para `current`
    property real left: 1                // lo que queda de ella (1..0)
    readonly property int graceMs: 5000
    readonly property var action: actions[current]

    IpcHandler {
        target: "power"
        function toggle(): void { root.shown = !root.shown }
        function open(): void { root.shown = true }
        function close(): void { root.shown = false }
    }

    readonly property var actions: [
        { key: Qt.Key_L, hint: "L", label: "Bloquear",      icon: "\u{f033e}", color: Theme.sky,    closes: false, detail: "Todo sigue abierto detrás del bloqueo", cmd: ["qs", "ipc", "call", "lock", "lock"] },
        { key: Qt.Key_S, hint: "S", label: "Suspender",     icon: "\u{f04b2}", color: Theme.lavender, closes: false, detail: "Bloquea y duerme; tus programas te esperan", cmd: ["qs", "ipc", "call", "lock", "suspend"] },
        { key: Qt.Key_E, hint: "E", label: "Cerrar sesión", icon: "\u{f0343}", color: Theme.yellow, closes: true,  doing: "Cerrando sesión", cmd: [Quickshell.shellDir + "/wmctl.sh", "exit"] },
        { key: Qt.Key_R, hint: "R", label: "Reiniciar",     icon: "\u{f0709}", color: Theme.peach,  closes: true,  doing: "Reiniciando", cmd: ["systemctl", "reboot"] },
        { key: Qt.Key_P, hint: "P", label: "Apagar",        icon: "\u{f0425}", color: Theme.red,    closes: true,  doing: "Apagando", cmd: ["systemctl", "poweroff"] }
    ]

    onShownChanged: { cancel(); if (shown) { current = 0; uptime.reload() } }

    function select(i) {
        if (i === current) return
        cancel()
        current = (i + actions.length) % actions.length
    }
    function activate(i) {
        const again = pending && i === current
        select(i)
        if (!action.closes || again) run()
        else { left = 1; pending = true }
    }
    function cancel() { pending = false; left = 1 }
    function run() {
        const cmd = action.cmd
        shown = false
        Quickshell.execDetached(cmd)
    }

    NumberAnimation {
        target: root; property: "left"
        from: 1; to: 0
        duration: root.graceMs
        running: root.shown && root.pending
        onFinished: if (root.shown && root.pending) root.run()
    }

    // Tiempo encendido, para el resumen de abajo.
    property string uptimeText: ""
    FileView {
        id: uptime
        path: "/proc/uptime"
        onLoaded: {
            const min = Math.floor(parseFloat(text()) / 60), h = Math.floor(min / 60), d = Math.floor(h / 24)
            root.uptimeText = d > 0 ? d + " d " + h % 24 + " h" : h > 0 ? h + " h " + min % 60 + " min" : min + " min"
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.shown }

    PanelWindow {
        visible: root.shown || scene.opacity > 0
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-power"
        WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: root.shown ? null : none
        Region { id: none }

        onVisibleChanged: if (visible) scene.forceActiveFocus()

        Item {
            id: scene
            anchors.fill: parent
            focus: true
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            Keys.onPressed: event => {
                if (event.isAutoRepeat) { event.accepted = true; return }
                const k = event.key
                if (k === Qt.Key_Escape) root.pending ? root.cancel() : root.shown = false
                else if (k === Qt.Key_Left || k === Qt.Key_Backtab) root.select(root.current - 1)
                else if (k === Qt.Key_Right || k === Qt.Key_Tab) root.select(root.current + 1)
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.activate(root.current)
                else {
                    const i = root.actions.findIndex(a => a.key === k)
                    if (i < 0) return
                    root.activate(i)
                }
                event.accepted = true
            }

            // Fondo: el escritorio desenfocado (regla del compositor) y oscurecido,
            // con un toque del color de la acción elegida.
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.crust, 0.72)
                MouseArea { anchors.fill: parent; onClicked: root.pending ? root.cancel() : root.shown = false }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: parent.height * 0.6
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: Qt.alpha(tint.color, root.pending ? 0.3 : 0.13) }
                }
                Rectangle { id: tint; visible: false; color: root.action.color; Behavior on color { ColorAnimation { duration: 250 } } }
            }

            Column {
                anchors.centerIn: parent
                spacing: 56

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 84; weight: Font.Bold }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.locale("es_CO").toString(clock.date, "dddd d 'de' MMMM")
                        color: Theme.subtext0
                        font { family: Theme.font; pixelSize: 15 }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 28
                    Repeater {
                        model: root.actions.length
                        PowerTile {
                            required property int index
                            action: root.actions[index]
                            order: index
                            shown: root.shown
                            current: index === root.current
                            rest: current && root.pending ? root.left : 1
                            onHovered: root.select(index)
                            onActivated: root.activate(index)
                        }
                    }
                }

                // Qué va a pasar y cómo echarse atrás.
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pending ? root.action.doing + " en " + Math.max(1, Math.ceil(root.left * root.graceMs / 1000)) + " s"
                            : !root.action.closes ? root.action.detail
                            : root.windows === 0 ? "No hay ventanas abiertas"
                            : root.windows === 1 ? "Se cerrará 1 ventana abierta"
                            : "Se cerrarán " + root.windows + " ventanas abiertas"
                        color: root.pending ? root.action.color : Theme.text
                        font { family: Theme.font; pixelSize: 16; weight: root.pending ? Font.Bold : Font.Normal }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pending ? "Enter: ahora mismo  ·  Esc: cancelar"
                            : "←  → elegir  ·  Enter aceptar  ·  " + root.action.hint + " directo  ·  Esc cerrar"
                        color: Theme.overlay1
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
            }

            Text {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 36 }
                text: "Encendido hace " + root.uptimeText
                color: Theme.overlay1
                font { family: Theme.font; pixelSize: 12 }
            }
        }
    }
}
