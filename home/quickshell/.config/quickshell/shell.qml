// La API de Quickshell cambia entre versiones — revisa quickshell.org/docs
// contra la versión instalada antes de ampliar esto.
//
// Lee ~/.cache/wm-state.json, escrito en vivo por
// wm-state-bridge.sh (uno para hyprland y otro para sway).

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

ShellRoot {
    Launcher { id: launcher }
    PowerMenu { id: powerMenu; windows: (stateFile.state.groups || []).reduce((n, g) => n + g.windows, 0) }
    Lock { id: lockScreen }
    Clipboard { id: clipboard }
    OSD { id: osd }
    Ringer { id: ringer }
    Pomodoro { id: pomodoro; ringer: ringer }
    Alarms { id: alarms; ringer: ringer }
    Countdown { id: countdown; ringer: ringer }
    Stopwatch { id: stopwatch }
    AiUsage { id: aiUsage }
    Notifications { id: notifications }
    Switcher { windows: stateFile.state.windows || [] }

    FileView {
        id: stateFile
        path: Quickshell.env("HOME") + "/.cache/wm-state.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: parseState()

        property var state: ({ groups: [], layout: "" })

        // Se muestran solo los workspaces "activos": enfocado, con ventanas o
        // urgente.
        function isShown(g) { return !!g && (g.focused || g.open || g.urgent) }

        // El "0" es el workspace 10.
        function goTo(g) {
            Quickshell.execDetached([Quickshell.shellDir + "/wmctl.sh", "workspace",
                g.name === "0" ? "10" : g.name])
        }
        // Siguiente (+1) o anterior (-1) de los que se ven, dando la vuelta.
        function step(dir) {
            const g = (state.groups || []).filter(isShown)
            const i = g.findIndex(w => w.focused)
            if (g.length > 1 && i >= 0) goTo(g[(i + dir + g.length) % g.length])
        }

        function parseState() {
            try {
                state = JSON.parse(text())
            } catch (e) {
                // Lectura a medias: se conserva el estado anterior.
            }
        }
    }

    PanelWindow {
        id: bar
        WlrLayershell.namespace: "qs-bar"   // swayfx lo usa en layer_effects
        anchors { top: true; left: true; right: true }
        implicitHeight: 48
        color: "transparent"   // la barra son "islas" flotantes con gap

        // Fondo común de cada isla: translúcido, borde sutil.
        component Island: Rectangle {
            height: 36
            radius: 12
            color: Qt.alpha(Theme.crust, 0.78)
            border.width: 1
            border.color: Qt.alpha(Theme.surface1, 0.55)
        }

        // Izquierda: menú de Arch, workspaces, reproductor y ventana activa
        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Island {
                width: 38
                ArchMenu {
                    anchors.centerIn: parent
                    launcherRef: launcher
                }
            }

            Island {
                width: wsRow.width + 12

                // Rueda: abajo = siguiente, arriba = anterior. Se acumula hasta
                // un paso de rueda (120) para que el touchpad no salte de más.
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    property real acc: 0
                    onWheel: event => {
                        acc += event.angleDelta.y
                        if (Math.abs(acc) < 120) return
                        stateFile.step(acc < 0 ? 1 : -1)
                        acc = 0
                    }
                }

                Row {
                    id: wsRow
                    anchors.centerIn: parent
                    spacing: 6

                    // Diez botones fijos que se muestran u ocultan: con la lista
                    // como modelo se recreaban todos en cada cambio (sin
                    // animación y perdiendo clics).
                    Repeater {
                        model: 10
                        WorkspaceButton {
                            required property int index
                            group: (stateFile.state.groups || [])[index] ?? null
                            visible: stateFile.isShown(group)
                            onActivated: stateFile.goTo(group)
                        }
                    }
                }
            }
            // Reproductor multimedia (solo visible si hay un player MPRIS)
            Island {
                visible: media.hasPlayer
                width: media.implicitWidth
                MediaWidget { id: media; anchors.fill: parent }
            }
            // Va al final: al cambiar de largo no mueve nada. Se recorta a 260 px
            // o a lo que quede libre antes del reloj, y si no cabe se oculta.
            Island {
                id: titleIsland
                readonly property real room: centerRow.x - leftRow.x - x - 16
                visible: title.win !== null && title.title !== "" && room >= 90
                width: title.implicitWidth
                WindowTitle {
                    id: title
                    anchors.fill: parent
                    win: (stateFile.state.windows || []).find(w => w.focused) ?? null
                    maxWidth: Math.min(260, titleIsland.room)
                }
            }
        }

        // Centro: fecha (calendario) y hora (pomodoro, alarmas, temporizador...)
        Row {
            id: centerRow
            anchors.centerIn: parent
            spacing: 8
            Island {
                width: calendar.implicitWidth
                CalendarWidget { id: calendar; anchors.fill: parent; alignCenter: true }
            }
            Island {
                width: clockWidget.implicitWidth
                ClockWidget { id: clockWidget; anchors.fill: parent; alignCenter: true; pomo: pomodoro; alarms: alarms; countdown: countdown; stopwatch: stopwatch }
            }
        }

        // Derecha: bandeja, CPU/RAM, audio + wifi + bluetooth, IA (tokens),
        // batería, notificaciones y energía, cada uno en su isla
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Island {
                visible: tray.count > 0
                width: tray.implicitWidth
                TrayWidget { id: tray; anchors.fill: parent }
            }
            Island {
                width: sysStats.implicitWidth
                CpuRamWidget { id: sysStats; anchors.fill: parent }
            }
            Island {
                width: vol.implicitWidth + wifi.implicitWidth + bt.implicitWidth + 8
                Row {
                    anchors.centerIn: parent
                    spacing: 0
                    VolumeWidget { id: vol }
                    WifiWidget { id: wifi }
                    BluetoothWidget { id: bt }
                }
            }
            Island {
                width: aiBtn.implicitWidth
                AiWidget { id: aiBtn; anchors.fill: parent; ai: aiUsage }
            }
            Island {
                width: battery.implicitWidth
                BatteryWidget { id: battery; anchors.fill: parent }
            }
            Island {
                width: bell.implicitWidth
                NotificationsWidget { id: bell; anchors.fill: parent; notifs: notifications }
            }
            Island {
                width: 38
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 9
                    color: powerArea.containsMouse || powerMenu.shown ? Theme.surface0 : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "\u{f0425}"
                        color: Theme.red
                        font { family: Theme.font; pixelSize: Theme.iconSize }
                    }
                    MouseArea {
                        id: powerArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: powerMenu.shown = !powerMenu.shown
                    }
                }
            }
        }
    }
}
