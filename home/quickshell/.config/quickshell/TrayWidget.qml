// Bandeja del sistema: iconos de las apps que se quedan en segundo plano. Clic
// abre la app, clic derecho su menú, clic central su acción secundaria.

import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick

Item {
    id: root

    readonly property int count: SystemTray.items.values.length
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 36

    TrayMenu { id: menu }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: SystemTray.items
            Rectangle {
                id: cell
                required property var modelData
                width: 28; height: 28; radius: 9
                color: ma.containsMouse || (menu.visible && menu.owner === cell) ? Theme.surface0 : "transparent"
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: Theme.iconSize
                    source: cell.modelData.icon
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: ev => {
                        const it = cell.modelData
                        if (ev.button === Qt.MiddleButton) it.secondaryActivate()
                        else if (it.hasMenu && (ev.button === Qt.RightButton || it.onlyMenu)) menu.toggle(cell, it.menu)
                        else it.activate()
                    }
                    onWheel: ev => cell.modelData.scroll(ev.angleDelta.y, false)
                }
            }
        }
    }
}
