// Título de columna del panel de CPU/RAM/GPU: nombre y porcentaje a la
// izquierda, dato a la derecha.

import QtQuick
import QtQuick.Layouts

RowLayout {
    property string title
    property real value: 0
    property string note
    property color accent: Theme.mauve
    Layout.fillWidth: true
    Text {
        text: parent.title + "  " + Math.round(parent.value) + "%"
        color: parent.accent
        font { family: Theme.font; pixelSize: 20; weight: Font.Bold }
    }
    Item { Layout.fillWidth: true }
    Text { text: parent.note; color: Theme.subtext0; font { family: Theme.font; pixelSize: 12 } }
}
