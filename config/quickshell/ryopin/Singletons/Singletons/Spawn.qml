pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var env: ({})

    function run() {
        if (arguments.length > 0 && arguments[0])
            Quickshell.execDetached(arguments[0]);
    }

    function runApp() {
        if (arguments.length > 0 && arguments[0])
            Quickshell.execDetached(arguments[0]);
    }
}
