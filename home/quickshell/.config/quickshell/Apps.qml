// Icono y nombre de una app a partir de la clase de su ventana.
pragma Singleton

import Quickshell
import QtQuick

Singleton {
    function entry(app) { return app ? DesktopEntries.heuristicLookup(app) : null }
    function icon(app) {
        // Con `true` devuelve "" si no existe, en vez de una imagen rota.
        const e = entry(app)
        return (e && e.icon ? Quickshell.iconPath(e.icon, true) : "")
            || (app ? Quickshell.iconPath(String(app).toLowerCase(), true) : "")
    }
    function label(app) {
        const e = entry(app)
        return e && e.name ? e.name : app
    }
}
