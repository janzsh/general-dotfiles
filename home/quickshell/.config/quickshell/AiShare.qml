// Reparto del consumo de IA (por proyecto o por modelo): una barra por entrada
// de `items` [{name, v, color?}], de mayor a menor, y el resto en "Otros".

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property string title
    property var items: []
    property color accent: Theme.peach
    property var fmt: v => v
    property int maxRows: 5

    readonly property real total: items.reduce((a, i) => a + i.v, 0)
    readonly property var rows: {
        const all = items.slice().sort((a, b) => b.v - a.v)
        if (all.length <= maxRows) return all
        const rest = all.slice(maxRows - 1)
        return all.slice(0, maxRows - 1).concat([{ name: "Otros (" + rest.length + ")", v: rest.reduce((a, i) => a + i.v, 0) }])
    }

    implicitHeight: 224
    radius: 12
    color: Theme.mantle
    border.width: 1
    border.color: Theme.surface0

    ColumnLayout {
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 10
        Text {
            text: root.title
            color: Theme.text
            font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
        }
        Text {
            visible: root.rows.length === 0
            text: "Sin actividad esta semana"
            color: Theme.overlay1
            font { family: Theme.font; pixelSize: 12 }
        }
        Repeater {
            model: root.rows
            ColumnLayout {
                id: row
                required property var modelData
                readonly property real part: root.total > 0 ? modelData.v / root.total : 0
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        elide: Text.ElideRight
                        color: Theme.subtext1
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    Text {
                        text: root.fmt(row.modelData.v)
                        color: Theme.overlay1
                        font { family: Theme.font; pixelSize: 11 }
                    }
                    Text {
                        Layout.preferredWidth: 38
                        horizontalAlignment: Text.AlignRight
                        text: row.part > 0 && row.part < 0.01 ? "<1%" : Math.round(row.part * 100) + "%"
                        color: row.modelData.color || root.accent
                        font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Theme.surface0
                    Rectangle {
                        width: parent.width * row.part
                        height: parent.height
                        radius: 2
                        color: row.modelData.color || root.accent
                    }
                }
            }
        }
    }
}
