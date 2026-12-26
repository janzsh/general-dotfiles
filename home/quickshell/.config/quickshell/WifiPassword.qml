// Ventana para escribir la contraseña de una red Wi-Fi. Va a pantalla completa
// porque los paneles de la barra no reciben teclado. Enter conecta, Esc cancela.

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Scope {
    id: root

    property var net: null
    property string error: ""
    property bool reveal: false
    signal accepted(var net, string password)

    function ask(network, message) {
        error = message || ""
        reveal = false
        input.text = ""
        net = network
    }
    function submit() {
        if (input.text.length < 8) { error = "Debe tener al menos 8 caracteres"; return }
        const n = net, p = input.text
        close()
        accepted(n, p)
    }
    function close() { net = null; input.text = "" }

    PanelWindow {
        visible: root.net !== null
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-wifi"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) input.forceActiveFocus()

        Rectangle {
            anchors.fill: parent
            color: Theme.crust; opacity: 0.55
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 400
            height: col.implicitHeight + 48
            radius: 18
            color: Theme.base
            border.width: 1
            border.color: Theme.surface1
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 24 }
                spacing: 14
                Text {
                    Layout.fillWidth: true
                    text: root.net ? root.net.name : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 17; weight: Font.Bold }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: 11
                    color: Theme.mantle
                    border.width: 1
                    border.color: input.activeFocus ? Theme.mauve : Theme.surface1
                    TextInput {
                        id: input
                        anchors { left: parent.left; right: eye.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 8 }
                        clip: true
                        echoMode: root.reveal ? TextInput.Normal : TextInput.Password
                        color: Theme.text
                        selectionColor: Theme.surface2
                        font { family: Theme.font; pixelSize: 14 }
                        onTextEdited: root.error = ""
                        onAccepted: root.submit()
                        Keys.onEscapePressed: root.close()
                    }
                    Text {
                        visible: input.text === ""
                        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        text: "Contraseña"
                        color: Theme.overlay0
                        font { family: Theme.font; pixelSize: 14 }
                    }
                    IconButton {
                        id: eye
                        anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                        size: 28; iconSize: 15
                        icon: root.reveal ? "\u{f0209}" : "\u{f0208}"
                        onClicked: { root.reveal = !root.reveal; input.forceActiveFocus() }
                    }
                }
                Text {
                    visible: root.error !== ""
                    text: root.error
                    color: Theme.red
                    font { family: Theme.font; pixelSize: 11 }
                }
                Text {
                    text: "Enter para conectar · Esc para cancelar"
                    color: Theme.overlay1
                    font { family: Theme.font; pixelSize: 11 }
                }
            }
        }
    }
}
