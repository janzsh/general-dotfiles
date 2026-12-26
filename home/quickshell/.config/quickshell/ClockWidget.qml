// Hora en la barra, con lo que esté en marcha al lado. Hover de 2 s / clic abre
// un panel con pestañas: pomodoro, alarmas, temporizador y cronómetro
// (*View.qml). El estado de cada uno vive en shell.qml y sigue con el panel
// cerrado. Por IPC: qs ipc call clock next | prev
// Para añadir una pestaña: una entrada en `tabs` y su vista con `visible: root.page === N`.

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    required property var pomo
    required property var alarms
    required property var countdown
    required property var stopwatch

    property int page: 0
    readonly property var tabs: [
        { label: "Pomodoro",     active: pomo.active,      color: Theme.mauve },
        { label: "Alarmas",      active: false,            color: Theme.yellow },
        { label: "Temporizador", active: countdown.active, color: Theme.ok },
        { label: "Cronómetro",   active: stopwatch.active, color: Theme.yellow }
    ]
    function go(n) { page = (page + n + tabs.length) % tabs.length }

    // Se abre en lo que esté en marcha; si no hay nada, donde se quedó.
    onOpenChanged: {
        const i = tabs.findIndex(t => t.active)
        if (open && i >= 0 && !tabs[page].active) page = i
    }

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 36
    popupWidth: 440

    IpcHandler {
        target: "clock"
        function next(): void { root.go(1) }
        function prev(): void { root.go(-1) }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Tiempo de algo en curso (o pausado a medias).
    component Running: Text {
        property string icon
        property string time
        anchors.verticalCenter: parent.verticalCenter
        font { family: Theme.font; pixelSize: Theme.barText; weight: Font.Bold }
        text: icon + " " + time
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }
    Row {
        id: label
        anchors.centerIn: parent
        spacing: 10
        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.barText; weight: Font.Bold }
            text: Qt.formatDateTime(clock.date, "HH:mm")
        }
        Running {
            visible: root.countdown.active
            icon: "\u{f051b}"; time: root.countdown.fmt(root.countdown.remaining)
            color: root.countdown.running ? Theme.ok : Theme.overlay1
        }
        Running {
            visible: root.stopwatch.active
            icon: "\u{f04c5}"; time: root.stopwatch.fmt(root.stopwatch.elapsed, false)
            color: root.stopwatch.running ? Theme.yellow : Theme.overlay1
        }
        Running {
            visible: root.pomo.active
            icon: "\u{f13ab}"; time: root.pomo.fmt(root.pomo.remaining)
            color: root.pomo.running ? root.pomo.phaseColor : Theme.overlay1
        }
    }

    popup: Component {
        ColumnLayout {
            spacing: 18

            // Pestañas arriba: el panel puede cambiar de alto sin que el cursor
            // se quede fuera al cambiar de una a otra.
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 11
                color: Theme.mantle
                Row {
                    id: tabRow
                    anchors { fill: parent; margins: 3 }
                    spacing: 6
                    Repeater {
                        model: root.tabs
                        Rectangle {
                            id: tab
                            required property var modelData
                            required property int index
                            readonly property bool current: index === root.page
                            width: (tabRow.width - tabRow.spacing * (root.tabs.length - 1)) / root.tabs.length
                            height: tabRow.height
                            radius: 9
                            color: current ? Theme.surface1 : tabMa.containsMouse ? Theme.surface0 : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: tab.modelData.label
                                color: tab.current ? tab.modelData.color : Theme.subtext0
                                font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                            }
                            // Punto: está en marcha.
                            Rectangle {
                                visible: tab.modelData.active
                                anchors { right: parent.right; top: parent.top; margins: 5 }
                                width: 5; height: 5; radius: 2.5
                                color: tab.modelData.color
                            }
                            MouseArea {
                                id: tabMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = tab.index
                            }
                        }
                    }
                }
            }

            PomodoroView {
                Layout.fillWidth: true
                visible: root.page === 0
                pomo: root.pomo
                onOpenSettings: { root.close(); root.pomo.settingsShown = true }
            }
            AlarmsView {
                Layout.fillWidth: true
                visible: root.page === 1
                al: root.alarms
                pomo: root.pomo
                onEditRequested: idx => { root.close(); root.alarms.openEditor(idx) }
            }
            CountdownView {
                Layout.fillWidth: true
                visible: root.page === 2
                cd: root.countdown
                pomo: root.pomo
            }
            StopwatchView {
                Layout.fillWidth: true
                visible: root.page === 3
                sw: root.stopwatch
            }
        }
    }
}
