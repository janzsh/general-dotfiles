// Lista de programas del panel de CPU/RAM/GPU: [{name, v}], con el valor
// formateado por `fmt`. La usa CpuRamWidget.

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: usageList
    property string title
    property var items: null         // null = aún midiendo
    property var fmt: v => v
    property string empty: "Nada destacable"
    Layout.fillWidth: true
    spacing: 6
    Rectangle { Layout.fillWidth: true; Layout.topMargin: 2; Layout.bottomMargin: 2; height: 1; color: Theme.surface1 }
    Text { text: usageList.title; color: Theme.subtext0; font { family: Theme.font; pixelSize: 11 } }
    Text {
        visible: !usageList.items || usageList.items.length === 0
        text: usageList.items ? usageList.empty : "Midiendo…"
        color: Theme.overlay1
        font { family: Theme.font; pixelSize: 12 }
    }
    Repeater {
        model: usageList.items || []
        RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Text {
                text: modelData.name
                color: Theme.text
                elide: Text.ElideRight
                Layout.fillWidth: true
                font { family: Theme.font; pixelSize: 12 }
            }
            Text { text: usageList.fmt(modelData.v); color: Theme.mauve; font { family: Theme.font; pixelSize: 12 } }
        }
    }
}
