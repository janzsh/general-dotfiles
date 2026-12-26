// Servicio de notificaciones del escritorio: avisos emergentes arriba a la
// derecha y el historial que muestra NotificationsWidget (la campana).
// "No molestar" calla los emergentes, salvo los críticos; todo queda igual en
// el historial.
//   qs ipc call notifications toggle | dnd | clear

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    readonly property int maxPopups: 4
    readonly property int maxHistory: 50

    property alias dnd: saved.dnd
    property var popups: []          // las que se están mostrando, la más nueva primero
    property var times: ({})         // id -> hora de llegada
    property int unread: 0
    property bool panelOpen: false   // con el historial a la vista no hacen falta emergentes
    onPanelOpenChanged: if (panelOpen) { popups = []; unread = 0 }
    signal toggleRequested()

    // Historial, la más nueva primero.
    readonly property var history: server.trackedNotifications.values.slice().reverse()
    onHistoryChanged: unread = Math.min(unread, history.length)   // las ya cerradas no cuentan

    function clear() { for (const n of server.trackedNotifications.values.slice()) n.dismiss() }
    function hide(n) { popups = popups.filter(p => p && p !== n) }
    // Clic en el aviso: su acción principal, si la tiene.
    function open(n) {
        const a = n.actions.find(x => x.identifier === "default")
        hide(n)
        if (a) a.invoke()
    }
    function timeout(n) {
        if (n.urgency === NotificationUrgency.Critical) return 0     // hasta cerrarla
        const s = n.expireTimeout
        return s > 0 ? Math.max(3000, Math.min(15000, s)) : 6000
    }

    PersistentProperties {
        id: saved
        reloadableId: "notifications"
        property bool dnd: false
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            if (n.lastGeneration) return        // ya estaba antes de recargar la barra
            root.times = Object.assign({}, root.times, { [n.id]: new Date() })
            if (!root.panelOpen) root.unread++
            n.closed.connect(() => root.hide(n))
            if (!root.panelOpen && (!root.dnd || n.urgency === NotificationUrgency.Critical))
                root.popups = [n].concat(root.popups.filter(p => p)).slice(0, root.maxPopups)
            const all = server.trackedNotifications.values
            if (all.length > root.maxHistory) all[0].dismiss()
        }
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleRequested() }
        function dnd(): void { root.dnd = !root.dnd }
        function clear(): void { root.clear() }
    }

    PanelWindow {
        visible: root.popups.length > 0
        color: "transparent"
        anchors { top: true; right: true }
        margins { top: 8; right: 8 }
        implicitWidth: 380
        implicitHeight: Math.max(1, column.implicitHeight)
        exclusiveZone: 0                // debajo de la barra, sin reservar espacio
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-notifications"

        Column {
            id: column
            width: parent.width
            spacing: 8
            Repeater {
                // ScriptModel compara: las que siguen no se recrean ni reinician su tiempo.
                model: ScriptModel { values: root.popups }
                NotificationCard {
                    id: card
                    required property var modelData
                    width: column.width
                    n: modelData
                    floating: true
                    onOpened: root.open(modelData)
                    onClosed: modelData.dismiss()

                    // Con el cursor encima no se va.
                    Timer {
                        interval: card.modelData ? root.timeout(card.modelData) : 6000
                        running: interval > 0 && !card.hovered
                        onTriggered: {
                            const n = card.modelData
                            root.hide(n)
                            if (n && n.transient) n.expire()
                        }
                    }
                }
            }
        }
    }
}
