// Acción del menú de energía: se llena con su color al seleccionarla y, si está
// en cuenta atrás, se vacía de arriba abajo según `rest` (1..0).

import Quickshell.Widgets
import QtQuick

Column {
    id: root

    property var action: null
    property bool current: false
    property real rest: 1
    property int order: 0            // para la entrada escalonada
    property bool shown: false
    signal hovered()
    signal activated()

    spacing: 14

    opacity: shown ? 1 : 0
    transform: Translate {
        y: root.shown ? 0 : 24
        Behavior on y { SequentialAnimation { PauseAnimation { duration: root.shown ? root.order * 35 : 0 } NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }
    }
    Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.shown ? root.order * 35 : 0 } NumberAnimation { duration: 180 } } }

    ClippingRectangle {
        id: tile
        width: 116; height: 116
        radius: root.current ? 58 : 34          // de cuadrado suave a círculo
        color: Qt.alpha(Theme.surface0, 0.75)
        border.width: root.current ? 0 : 1      // con borde, el relleno deja muescas
        border.color: Qt.alpha(Theme.surface2, 0.5)
        scale: area.pressed ? 0.94 : root.current ? 1.06 : 1
        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * root.rest
            color: root.action ? root.action.color : "transparent"
            opacity: root.current ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
        Text {
            anchors.centerIn: parent
            text: root.action ? root.action.icon : ""
            color: root.current && root.rest > 0.5 ? Theme.crust : root.action ? root.action.color : Theme.text
            font { family: Theme.font; pixelSize: 42 }
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: if (!root.current) root.hovered()
            onClicked: root.activated()
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.action ? root.action.label : ""
        color: root.current ? Theme.text : Theme.subtext0
        font { family: Theme.font; pixelSize: 13; weight: root.current ? Font.Bold : Font.Normal }
    }
}
