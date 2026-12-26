// Título de la ventana activa: icono de la app y texto recortado a `maxWidth`.
// `win` es la ventana enfocada de `windows` en wm-state.json (o null).

import QtQuick

Item {
    id: root

    property var win: null
    property int maxWidth: 260

    // Sin el nombre del navegador al final (ya está el icono) ni los símbolos
    // animados que ponen algunos programas de terminal al principio.
    readonly property string title: win
        ? win.title.replace(/^[\u2800-\u28ff\u2722-\u273f·*\s]+/, "")
                   .replace(/\s+[—–-]\s+(Zen Browser|LibreWolf|Mozilla Firefox|Firefox|Chromium|Google Chrome|Brave)$/, "")
                   .trim() || Apps.label(win.app)
        : ""

    implicitWidth: Math.min(maxWidth, row.implicitWidth + 24)
    implicitHeight: 36

    Row {
        id: row
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 8
        AppIcon {
            anchors.verticalCenter: parent.verticalCenter
            source: root.win ? Apps.icon(root.win.app) : ""
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxWidth - 24 - Theme.iconSize - row.spacing)
            text: root.title
            textFormat: Text.PlainText
            maximumLineCount: 1
            elide: Text.ElideRight
            color: Theme.subtext1
            font { family: Theme.font; pixelSize: 12 }
        }
    }
}
