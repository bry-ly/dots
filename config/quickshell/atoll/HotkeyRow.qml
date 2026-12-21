import QtQuick
import QtQuick.Layouts
import "Singletons"

// Read-only shortcut hint; Hyprland owns keybinds in ~/.config/hypr/modules/keybinds.lua.
Item {
    id: hk

    property string defaultChord: "Super + Print"
    property string hotkey: defaultChord

    signal rebound()
    signal closeRequested()

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Shortcut")
            color: Theme.inkDim
            font.family: Theme.ui
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        Rectangle {
            Layout.preferredHeight: 26
            Layout.preferredWidth: chordLabel.implicitWidth + 18
            radius: 6
            color: Theme.hover
            border.color: Theme.hair
            border.width: 1

            Text {
                id: chordLabel
                anchors.centerIn: parent
                text: hk.hotkey
                color: Theme.ink
                font.family: Theme.mono
                font.pixelSize: 12
            }
        }
    }
}
