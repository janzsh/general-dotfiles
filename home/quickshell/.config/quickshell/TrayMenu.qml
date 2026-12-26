// Menú de un icono de la bandeja, con el estilo de la barra. Los submenús se
// abren en el mismo panel, con una fila para volver.

import Quickshell
import Quickshell.Widgets
import QtQuick

PopupWindow {
    id: root

    property Item owner: null
    property var trail: []           // menús abiertos: [raíz, submenú, ...]

    function toggle(item, handle) {
        if (visible && owner === item) { visible = false; return }
        visible = false
        owner = item
        trail = [handle]
        visible = true
    }

    visible: false
    anchor.item: owner
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    implicitWidth: 260
    implicitHeight: 620              // fija, como en HoverPopup
    color: "transparent"
    mask: Region { item: panel }

    QsMenuOpener { id: opener; menu: root.visible && root.trail.length ? root.trail[root.trail.length - 1] : null }

    // Se cierra al rato de sacar el cursor.
    Timer {
        interval: 1000
        running: root.visible && !hover.hovered
        onTriggered: root.visible = false
    }

    Rectangle {
        id: panel
        y: 10
        width: parent.width
        height: Math.min(list.contentHeight + 16, root.implicitHeight - 10)
        radius: 14
        color: Qt.alpha(Theme.base, 0.96)
        border.width: 1
        border.color: Qt.alpha(Theme.surface2, 0.6)
        HoverHandler { id: hover }

        ListView {
            id: list
            anchors { fill: parent; margins: 8 }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            header: root.trail.length > 1 ? back : null
            model: opener.children
            delegate: TrayMenuRow {
                required property var modelData
                width: ListView.view.width
                entry: modelData
                onActivated: {
                    if (modelData.hasChildren) root.trail = root.trail.concat([modelData])
                    else { modelData.triggered(); root.visible = false }
                }
            }
        }
        Component {
            id: back
            TrayMenuRow {
                width: list.width
                label: "\u{f0141}  Volver"
                onActivated: root.trail = root.trail.slice(0, -1)
            }
        }
    }
}
