// Botón de un workspace: número y un icono por app abierta (sin repetir, máx.
// `maxIcons` y "+N" para el resto); el número pequeño sobre un icono son sus
// ventanas. `group` es una entrada de `groups` de wm-state.json.

import QtQuick

Rectangle {
    id: root

    property var group: null
    property int maxIcons: 3
    signal activated()

    readonly property bool focused: !!group && group.focused
    readonly property bool urgent: !!group && group.urgent
    readonly property var apps: group && group.apps ? group.apps : []

    width: Math.max(focused ? 34 : 24, row.implicitWidth + 14)
    height: 26
    radius: 8
    color: focused ? Theme.mauve : urgent ? Theme.red
         : ma.containsMouse ? Theme.surface1 : Theme.surface0
    Behavior on width { NumberAnimation { duration: 120 } }
    Behavior on color { ColorAnimation { duration: 120 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.group ? root.group.name : ""
            color: root.focused || root.urgent ? Theme.crust : Theme.subtext0
            font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
        }
        Repeater {
            model: root.apps.slice(0, root.maxIcons)
            Item {
                id: cell
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                width: icon.size + (count.visible ? 5 : 0)
                height: icon.size
                AppIcon {
                    id: icon
                    anchors.verticalCenter: parent.verticalCenter
                    size: root.focused ? 17 : 15
                    tint: root.focused || root.urgent ? Theme.crust : Theme.mauve
                    source: Apps.icon(cell.modelData.app)
                    opacity: root.focused || root.urgent || ma.containsMouse ? 1 : 0.7
                }
                Text {
                    id: count
                    visible: cell.modelData.count > 1
                    anchors { right: parent.right; top: parent.top; topMargin: -4 }
                    text: cell.modelData.count
                    color: root.focused || root.urgent ? Theme.crust : Theme.text
                    font { family: Theme.font; pixelSize: 9; weight: Font.Bold }
                }
            }
        }
        Text {
            visible: root.apps.length > root.maxIcons
            anchors.verticalCenter: parent.verticalCenter
            text: "+" + (root.apps.length - root.maxIcons)
            color: root.focused || root.urgent ? Theme.crust : Theme.subtext0
            font { family: Theme.font; pixelSize: 10; weight: Font.Bold }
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
