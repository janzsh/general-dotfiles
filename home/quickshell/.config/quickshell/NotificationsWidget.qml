// Campana de la barra: puntito si hay avisos sin ver y panel con el historial,
// "No molestar" y borrar todo. El servicio vive en Notifications.qml.

import Quickshell
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    required property var notifs

    implicitWidth: 38
    implicitHeight: 36
    popupWidth: 380

    onOpenChanged: notifs.panelOpen = open
    Connections {
        target: root.notifs
        function onToggleRequested() { root.open ? root.close() : root.show() }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    function ago(id) {
        const t = notifs.times[id]
        if (!t) return ""
        const min = Math.floor((clock.date - t) / 60000)
        return min < 1 ? "ahora" : min < 60 ? min + " min" : Qt.formatDateTime(t, min < 720 ? "HH:mm" : "dd/MM HH:mm")
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }
    Text {
        anchors.centerIn: parent
        text: root.notifs.dnd ? "\u{f009b}" : root.notifs.unread > 0 ? "\u{f009a}" : "\u{f009c}"
        color: root.notifs.dnd ? Theme.overlay0 : Theme.mauve
        font { family: Theme.font; pixelSize: Theme.iconSize }
    }
    Rectangle {
        visible: root.notifs.unread > 0
        anchors { right: parent.right; top: parent.top; margins: 5 }
        width: Math.max(14, badge.implicitWidth + 6); height: 14; radius: 7
        color: Theme.red
        Text {
            id: badge
            anchors.centerIn: parent
            text: root.notifs.unread > 9 ? "9+" : root.notifs.unread
            color: Theme.crust
            font { family: Theme.font; pixelSize: 9; weight: Font.Bold }
        }
    }

    popup: Component {
        ColumnLayout {
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: "Notificaciones"
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
                }
                Rectangle {
                    implicitWidth: dndText.implicitWidth + 20
                    implicitHeight: 28
                    radius: 9
                    color: root.notifs.dnd ? Theme.mauve : dndMa.containsMouse ? Theme.surface1 : Theme.surface0
                    Text {
                        id: dndText
                        anchors.centerIn: parent
                        text: "No molestar"
                        color: root.notifs.dnd ? Theme.crust : Theme.text
                        font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                    }
                    MouseArea {
                        id: dndMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.notifs.dnd = !root.notifs.dnd
                    }
                }
                IconButton {
                    visible: root.notifs.history.length > 0
                    size: 28
                    icon: "\u{f0a7a}"
                    onClicked: root.notifs.clear()
                }
            }

            Text {
                visible: root.notifs.history.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 14
                Layout.bottomMargin: 14
                horizontalAlignment: Text.AlignHCenter
                text: "No tienes notificaciones"
                color: Theme.overlay1
                font { family: Theme.font; pixelSize: 12 }
            }

            ListView {
                visible: count > 0
                Layout.fillWidth: true
                implicitHeight: Math.min(contentHeight, 440)
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: root.notifs.history }
                delegate: NotificationCard {
                    required property var modelData
                    width: ListView.view.width
                    n: modelData
                    time: modelData ? root.ago(modelData.id) : ""
                    onOpened: { root.close(); root.notifs.open(modelData) }
                    onClosed: modelData.dismiss()
                }
            }
        }
    }
}
