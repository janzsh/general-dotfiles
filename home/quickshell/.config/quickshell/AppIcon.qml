// Icono de una app, con un símbolo de respaldo si no hay ninguno.

import Quickshell.Widgets
import QtQuick

Item {
    id: root

    property string source: ""
    property int size: Theme.iconSize
    property string fallback: "\u{f08c6}"
    property color tint: Theme.mauve

    implicitWidth: size
    implicitHeight: size

    IconImage {
        visible: root.source !== ""
        anchors.fill: parent
        source: root.source
    }
    Text {
        visible: root.source === ""
        anchors.centerIn: parent
        text: root.fallback
        color: root.tint
        font { family: Theme.font; pixelSize: Math.round(root.size * 0.85) }
    }
}
