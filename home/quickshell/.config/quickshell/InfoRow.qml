// Fila "dato: valor" de los paneles.

import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string k
    property string v
    Text { text: root.k; color: Theme.subtext0; font { family: Theme.font; pixelSize: 12 } }
    Item { Layout.fillWidth: true }
    Text { text: root.v; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
}
