// Fila de TrayMenu: una entrada del menú, un separador o (sin `entry`) un texto.

import Quickshell
import Quickshell.Widgets
import QtQuick

Item {
    id: root

    property var entry: null
    property string label: entry ? entry.text : ""
    readonly property bool separator: !!entry && entry.isSeparator
    readonly property bool usable: !entry || entry.enabled
    readonly property bool checked: !!entry && entry.buttonType !== QsMenuButtonType.None && entry.checkState === Qt.Checked
    signal activated()

    height: separator ? 9 : 30

    Rectangle {
        visible: root.separator
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
        height: 1
        color: Theme.surface1
    }
    Rectangle {
        visible: !root.separator
        anchors.fill: parent
        radius: 8
        color: ma.containsMouse && root.usable ? Theme.surface1 : "transparent"
        Row {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 8
            IconImage {
                visible: source != ""
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 16
                source: root.entry ? root.entry.icon : ""
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width - 60)
                elide: Text.ElideRight
                text: root.label
                textFormat: Text.PlainText
                color: root.usable ? Theme.text : Theme.overlay0
                font { family: Theme.font; pixelSize: 12 }
            }
        }
        Text {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: root.entry && root.entry.hasChildren ? "\u{f0142}" : root.checked ? "\u{f012c}" : ""
            color: Theme.mauve
            font { family: Theme.font; pixelSize: 14 }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            enabled: root.usable && !root.separator
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activated()
        }
    }
}
