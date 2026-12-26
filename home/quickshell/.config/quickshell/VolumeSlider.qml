// Barra de volumen arrastrable (0..1). La usan los dispositivos y las apps.

import QtQuick

Item {
    id: root

    property real value: 0
    property color accent: Theme.mauve
    readonly property real shown: Math.max(0, Math.min(1, value))
    signal moved(real v)

    implicitHeight: 20

    Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 6; radius: 3
        color: Theme.surface1
        Rectangle {
            width: parent.width * root.shown
            height: parent.height; radius: 3
            color: root.accent
        }
    }
    Rectangle {
        x: root.shown * (parent.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14; radius: 7
        color: Theme.text
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.moved(mouse.x / width)
        onPositionChanged: mouse => { if (pressed) root.moved(mouse.x / width) }
    }
}
