import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

/**
 * Music client picker for SUPER+M, styled with Ukishima's dark cream theme:
 * warm near-black surfaces, cream ink, hairline cream borders and mono keys.
 *
 * Exit codes consumed by ~/.local/bin/music-picker.sh:
 *   0 = Spotify, 1 = Spotifast, 2 = cancel.
 */
ShellRoot {
    id: root

    property int selectedIndex: 0
    property int hoveredIndex: -1
    property bool opened: false
    property bool backdropEnabled: false

    //* Ukishima dark-cream theme tokens.
    readonly property color cCream: "#ececec"
    readonly property color cBright: "#ffffff"
    readonly property color cSubtle: "#a8a8a8"
    readonly property color cDim: "#8c8c8c"
    readonly property color cFaint: "#6a6a6a"
    readonly property color cIconDim: "#bdbdbd"
    readonly property color cCardTop: "#171717"
    readonly property color cCardBot: "#0c0c0c"
    readonly property color cTile: "#141414"
    readonly property color cBorder: "#2b2b2b"
    readonly property color cHair: Qt.alpha(cCream, 0.13)
    readonly property color cHairSoft: Qt.alpha(cCream, 0.08)
    readonly property color cFrameBg: Qt.alpha(cCream, 0.055)
    readonly property color cFrameBorder: Qt.alpha(cCream, 0.10)
    readonly property color cSelectedBg: Qt.alpha(cCream, 0.09)
    readonly property color cHoverBg: Qt.alpha(cCream, 0.045)

    readonly property string uiFont: "Adwaita Sans"
    readonly property string monoFont: "JetBrains Mono"
    readonly property string jpFont: "Noto Sans CJK JP"

    readonly property var choices: [
        { name: "Spotify", icon: "spotify", hint: "Official client" },
        { name: "Spotifast", icon: "spotifast", hint: "Lightweight wrapper" }
    ]

    function iconSource(name, fallbacks) {
        var names = [name].concat(fallbacks || []);
        for (var i = 0; i < names.length; i++) {
            var p = Quickshell.iconPath(names[i]);
            if (p && p.length > 0)
                return p;
        }
        return "";
    }

    function choose(idx) {
        Qt.exit(idx === 0 ? 0 : 1);
    }

    function moveSelection(delta) {
        root.selectedIndex = Math.max(0, Math.min(root.choices.length - 1, root.selectedIndex + delta));
    }

    PanelWindow {
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ukishima-music-picker"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, root.opened ? 0.55 : 0)
            Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.backdropEnabled
            onClicked: Qt.exit(2)
        }

        Timer {
            interval: 250
            running: true
            onTriggered: root.backdropEnabled = true
        }

        Item {
            id: card

            anchors.centerIn: parent
            width: Math.min(448, parent.width - 48)
            height: shell.implicitHeight + 48
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.94
            transformOrigin: Item.Center
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            Rectangle {
                id: cardBg
                anchors.fill: parent
                radius: 24
                border.width: 1
                border.color: root.cHairSoft
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.cCardTop }
                    GradientStop { position: 1.0; color: root.cCardBot }
                }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.58)
                    shadowBlur: 0.9
                    shadowVerticalOffset: 10
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 1
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    height: 1
                    radius: 1
                    color: root.cHairSoft
                }
            }

            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape) {
                    Qt.exit(2);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) {
                    root.moveSelection(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) {
                    root.moveSelection(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_1) {
                    root.selectedIndex = 0;
                    root.choose(0);
                    event.accepted = true;
                } else if (event.key === Qt.Key_2) {
                    root.selectedIndex = 1;
                    root.choose(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.choose(root.selectedIndex);
                    event.accepted = true;
                }
            }
            focus: true
            Component.onCompleted: {
                forceActiveFocus();
                root.opened = true;
            }

            ColumnLayout {
                id: shell

                anchors.fill: parent
                anchors.margins: 24
                spacing: 0

                //* Ukishima-style surface header.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 24
                    spacing: 9

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "音"
                        color: root.cCream
                        font.family: root.jpFont
                        font.weight: Font.Medium
                        font.pixelSize: 18
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        text: "MUSIC PICKER"
                        color: root.cSubtle
                        font.family: root.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.6
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        width: 26
                        height: 26
                        radius: 13
                        color: closeArea.containsMouse ? root.cFrameBg : "transparent"
                        border.width: 1
                        border.color: closeArea.containsMouse ? root.cFrameBorder : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeArea.containsMouse ? root.cCream : root.cDim
                            font.family: root.uiFont
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            Accessible.role: Accessible.Button
                            Accessible.name: "Close music picker"
                            onClicked: Qt.exit(2)
                        }
                    }
                }

                Item { Layout.preferredHeight: 14 }

                Text {
                    Layout.fillWidth: true
                    text: "Choose a music player"
                    color: root.cCream
                    font.family: root.uiFont
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }

                Item { Layout.preferredHeight: 5 }

                Text {
                    Layout.fillWidth: true
                    text: "Pick the client that opens in your music workspace."
                    color: root.cSubtle
                    font.family: root.uiFont
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }

                Item { Layout.preferredHeight: 18 }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: root.choices

                        delegate: Rectangle {
                            id: choiceRow
                            required property var modelData
                            required property int index

                            readonly property bool selected: root.selectedIndex === index
                            readonly property bool hovered: root.hoveredIndex === index
                            readonly property string iconFallback: index === 0 ? "spotify-client" : "audio-x-generic"
                            readonly property string iconPath: root.iconSource(modelData.icon,
                                index === 0 ? ["spotify-client"] : ["spotifast", "audio-x-generic"])
                            readonly property color rowBg: selected ? root.cSelectedBg
                                : (hovered ? root.cHoverBg : "transparent")
                            readonly property color rowBorder: selected ? Qt.alpha(root.cCream, 0.42)
                                : (hovered ? Qt.alpha(root.cCream, 0.16) : root.cFrameBorder)

                            Layout.fillWidth: true
                            Layout.preferredHeight: 76
                            radius: 16
                            color: rowBg
                            border.width: 1
                            border.color: rowBorder
                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Rectangle {
                                visible: choiceRow.selected
                                anchors.left: parent.left
                                anchors.leftMargin: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: parent.height - 26
                                radius: 2
                                color: root.cCream
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 20
                                anchors.rightMargin: 16
                                anchors.topMargin: 12
                                anchors.bottomMargin: 12
                                spacing: 14

                                Rectangle {
                                    Layout.preferredWidth: 46
                                    Layout.preferredHeight: 46
                                    radius: 13
                                    color: choiceRow.selected ? Qt.alpha(root.cCream, 0.11) : root.cFrameBg
                                    border.width: 1
                                    border.color: choiceRow.selected ? Qt.alpha(root.cCream, 0.22) : root.cHairSoft
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Image {
                                        id: appIcon
                                        anchors.centerIn: parent
                                        width: 28
                                        height: 28
                                        source: choiceRow.iconPath
                                        sourceSize.width: 56
                                        sourceSize.height: 56
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                        visible: status === Image.Ready
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: appIcon.status !== Image.Ready
                                        text: String(choiceRow.modelData.name || "?").slice(0, 1)
                                        color: root.cCream
                                        font.family: root.uiFont
                                        font.pixelSize: 17
                                        font.weight: Font.DemiBold
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(choiceRow.modelData.name || "")
                                        color: root.cCream
                                        font.family: root.uiFont
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(choiceRow.modelData.hint || "")
                                        color: choiceRow.selected ? root.cSubtle : root.cDim
                                        font.family: root.uiFont
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 25
                                    Layout.preferredHeight: 22
                                    radius: 7
                                    color: choiceRow.selected ? Qt.alpha(root.cCream, 0.14) : root.cFrameBg
                                    border.width: 1
                                    border.color: choiceRow.selected ? Qt.alpha(root.cCream, 0.36) : root.cFrameBorder
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: (choiceRow.index + 1)
                                        color: choiceRow.selected ? root.cCream : root.cSubtle
                                        font.family: root.monoFont
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: {
                                    if (containsMouse)
                                        root.hoveredIndex = choiceRow.index;
                                    else if (root.hoveredIndex === choiceRow.index)
                                        root.hoveredIndex = -1;
                                }
                                onClicked: {
                                    root.selectedIndex = choiceRow.index;
                                    root.choose(choiceRow.index);
                                }
                            }
                        }
                    }
                }

                Item { Layout.preferredHeight: 18 }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: root.cHairSoft
                }

                Item { Layout.preferredHeight: 14 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Row {
                        spacing: 5

                        Rectangle {
                            width: keyNav.implicitWidth + 12
                            height: 20
                            radius: 6
                            color: root.cFrameBg
                            border.width: 1
                            border.color: root.cFrameBorder
                            Text {
                                id: keyNav
                                anchors.centerIn: parent
                                text: "↑↓"
                                color: root.cSubtle
                                font.family: root.monoFont
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Navigate"
                            color: root.cFaint
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                    }

                    Row {
                        spacing: 5

                        Rectangle {
                            width: keyPick.implicitWidth + 12
                            height: 20
                            radius: 6
                            color: root.cFrameBg
                            border.width: 1
                            border.color: root.cFrameBorder
                            Text {
                                id: keyPick
                                anchors.centerIn: parent
                                text: "↵"
                                color: root.cSubtle
                                font.family: root.monoFont
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Launch"
                            color: root.cFaint
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                    }

                    Row {
                        spacing: 5

                        Rectangle {
                            width: keyEsc.implicitWidth + 12
                            height: 20
                            radius: 6
                            color: root.cFrameBg
                            border.width: 1
                            border.color: root.cFrameBorder
                            Text {
                                id: keyEsc
                                anchors.centerIn: parent
                                text: "esc"
                                color: root.cSubtle
                                font.family: root.monoFont
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Cancel"
                            color: root.cFaint
                            font.family: root.uiFont
                            font.pixelSize: 10
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "1 – 2 quick pick"
                        color: root.cFaint
                        font.family: root.uiFont
                        font.pixelSize: 10
                    }
                }
            }
        }
    }
}
