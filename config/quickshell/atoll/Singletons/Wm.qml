pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var caps: ({ windowGeometry: false })
    readonly property var outputs: []
    readonly property var windows: []
}
