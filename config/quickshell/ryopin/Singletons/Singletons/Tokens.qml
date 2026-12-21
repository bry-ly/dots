pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // Dark static palette, matching the matugen-menu / music-picker menus.
    readonly property color sun: "#b7c4ff"
    readonly property color paper: "#171717"
    readonly property color paperLift: "#242424"
    readonly property color lineSoft: "#3a3a3a"
    readonly property color ink: "#ececec"
    readonly property color inkDim: "#8c8c8c"
    readonly property color inkFaint: "#6a6a6a"
    readonly property color tint5: Qt.rgba(1, 1, 1, 0.05)
    readonly property color tint10: Qt.rgba(1, 1, 1, 0.10)
    readonly property color tint16: Qt.rgba(1, 1, 1, 0.16)
    readonly property color alert: "#ffb4ab"

    readonly property string ui: "Noto Sans"
    readonly property string mono: "Cascadia Code NF"
    readonly property string jp: "Noto Sans"

    readonly property int radius: 16
    readonly property int snap: 8
    readonly property int move: 200
}
