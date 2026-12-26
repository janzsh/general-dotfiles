// Fila de una red Wi-Fi: señal, nombre, candado y estado.

import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var net: null
    property string note: ""             // sustituye al estado (p. ej. un fallo)
    readonly property bool open: !!net && (net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe)
    signal activated()

    implicitHeight: 38
    radius: 10
    color: ma.containsMouse ? Theme.surface1 : Theme.surface0

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10
        Text {
            readonly property real s: root.net ? root.net.signalStrength : 0
            text: s > 0.75 ? "󰤨" : s > 0.5 ? "󰤥" : s > 0.25 ? "󰤢" : "󰤟"
            color: Theme.mauve
            font { family: Theme.font; pixelSize: 15 }
        }
        Text {
            Layout.fillWidth: true
            text: root.net ? root.net.name : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.font; pixelSize: 12 }
        }
        Text {
            text: root.note ? root.note : !root.net ? "" : root.net.stateChanging ? "conectando…" : root.net.known ? "guardada" : ""
            color: root.note ? Theme.red : Theme.subtext0
            font { family: Theme.font; pixelSize: 11 }
        }
        Text {
            visible: !root.open
            text: "\u{f033e}"
            color: Theme.overlay1
            font { family: Theme.font; pixelSize: 13 }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
