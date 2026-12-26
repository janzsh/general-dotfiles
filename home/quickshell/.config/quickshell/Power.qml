// ¿Hay cargador? `Power.plugged` lee el adaptador en /sys.
//
// No se usa UPower.onBattery: en este equipo el kernel alterna entre
// "Discharging" y "Not charging" cada 1-2 s estando desenchufado, y si UPower
// mira en mal momento da por hecho que hay corriente. El adaptador sí es fiable.
pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root

    readonly property var adapter: UPower.devices.values.find(d => d.type === UPowerDeviceType.LinePower) ?? null
    property string online: ""
    readonly property bool plugged: online !== "" ? online === "1" : !UPower.onBattery

    FileView {
        id: file
        path: root.adapter ? "/sys/class/power_supply/" + root.adapter.nativePath + "/online" : ""
        onLoaded: root.online = text().trim()
    }

    // /sys no avisa de cambios: se relee cuando UPower notifica algo (enchufar o
    // desenchufar cambia el estado) y, por si acaso, cada 10 s.
    Connections {
        target: UPower.displayDevice
        function onStateChanged() { file.reload() }
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() { file.reload() }
    }
    Timer { interval: 10000; running: true; repeat: true; onTriggered: file.reload() }
}
