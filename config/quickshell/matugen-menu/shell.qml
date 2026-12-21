import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

/**
 * Matugen integrations sheet (SUPER+ALT+T).
 * Follows Atoll's native SettingsSurface / SettingsRow / SearchField / LinkToggle
 * grammar on the dark-cream surface with live Matugen accent tokens.
 */
ShellRoot {
    id: root

    // Data & view state
    property var entries: []
    property var displayRows: []   // flat list of { kind: "section"|"item", ... }
    property var itemEntries: []   // flat list of visible item objects
    property int selectedIndex: 0
    property string activeCategory: "All"
    property string searchText: ""

    property bool opened: false
    property bool closing: false
    property bool backdropEnabled: false
    property bool busy: false
    property var pendingNames: ({})
    property string statusText: ""
    property string statusKind: "idle" // "idle" | "busy" | "ok" | "error"

    property int totalCount: 0
    property int onCount: 0

    // Atoll dark-cream base surface (matches Atoll Theme.qml dark + SettingsSurface)
    readonly property color cCream: "#ececec"
    readonly property color cSubtle: "#a8a8a8"
    readonly property color cDim: "#8c8c8c"
    readonly property color cFaint: "#6a6a6a"
    readonly property color cCardTop: "#171717"
    readonly property color cCardBot: "#0c0c0c"
    readonly property color cTileBg: "#141414"
    readonly property color cBorder: "#2b2b2b"
    readonly property color cHair: Qt.alpha(cCream, 0.13)
    readonly property color cHairSoft: Qt.alpha(cCream, 0.08)
    readonly property color cFrameBg: Qt.alpha(cCream, 0.055)
    readonly property color cDanger: "#ffb4ab"

    // Live Matugen accent (watched from ~/.cache/matugen/shell-palette.json)
    property color cPrimary: "#e0563b"
    property color cSecondary: "#a89bb8"
    property color cTertiary: "#b895a8"

    function relLum(c) {
        var col = Qt.color(c);
        function lin(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
        return 0.2126 * lin(col.r) + 0.7152 * lin(col.g) + 0.0722 * lin(col.b);
    }

    // Matches Atoll Theme.qml: verm = darker(primary, 1.18), contrast-safe knob ink
    readonly property color cAccent: Qt.darker(cPrimary, 1.15)
    readonly property color cAccentLit: cPrimary
    readonly property color cAccentInk: relLum(cAccent) > 0.30 ? "#141210" : "#ececec"

    Behavior on cPrimary { ColorAnimation { duration: 220 } }
    Behavior on cSecondary { ColorAnimation { duration: 220 } }
    Behavior on cTertiary { ColorAnimation { duration: 220 } }

    readonly property string uiFont: "Adwaita Sans"
    readonly property string monoFont: "JetBrains Mono"

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (homeDir + "/.config")
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (homeDir + "/.cache")
    readonly property string confFilePath: configHome + "/matugen/apps-enabled.conf"
    readonly property string paletteFilePath: cacheHome + "/matugen/shell-palette.json"
    readonly property string toggleBin: homeDir + "/.local/bin/matugen-apps-toggle"
    readonly property string refreshBin: homeDir + "/.local/bin/matugen-refresh.sh"

    readonly property var categoryOrder: ["Terminals", "Editors", "Apps", "Desktop", "System", "Other"]
    property var availableCategories: ["All"]

    readonly property var integrationMeta: ({
        "foot":        { label: "Foot",          desc: "Wayland terminal color palette",     cat: "Terminals" },
        "ghostty":     { label: "Ghostty",       desc: "Included matugen-colors scheme",     cat: "Terminals" },
        "obsidian":    { label: "Obsidian",      desc: "Generated vault CSS snippet",        cat: "Editors" },
        "vscode-raw":  { label: "VSCodium Raw",  desc: "16-color palette for extension",     cat: "Editors" },
        "vscode-json": { label: "VSCodium JSON", desc: "Structured palette + cursor JSON",   cat: "Editors" },
        "zed":         { label: "Zed",           desc: "Generated editor theme JSON",        cat: "Editors" },
        "equibop":     { label: "Equibop",       desc: "Discord client theme CSS",           cat: "Apps" },
        "telegram":    { label: "Telegram",      desc: "Desktop tdesktop-theme file",        cat: "Apps" },
        "gtk3":        { label: "GTK 3",         desc: "Legacy @define-color stylesheet",    cat: "Desktop" },
        "gtk4":        { label: "GTK 4",         desc: "Libadwaita :root custom properties", cat: "Desktop" },
        "hypr":        { label: "Hyprland",      desc: "Active and inactive border colors",  cat: "Desktop" },
        "hyprtoolkit": { label: "Hyprtoolkit",   desc: "Native Hyprland dialog palette",     cat: "Desktop" },
        "iisddmtheme": { label: "SDDM Login",    desc: "Login screen Colors.qml",            cat: "Desktop" },
        "kde":         { label: "KDE",           desc: "KColorScheme kdeglobals merge",      cat: "Desktop" },
        "papirus":     { label: "Papirus",       desc: "Closest folder icon accent tint",    cat: "Desktop" },
        "qt6ct":       { label: "Qt6ct",         desc: "Qt6 live-reloading color scheme",    cat: "Desktop" },
        "sharepicker": { label: "Share Picker",  desc: "Portal screen-share chooser CSS",    cat: "Desktop" },
        "btop":        { label: "btop",          desc: "System monitor theme (SIGUSR2)",     cat: "System" },
        "cava":        { label: "Cava",          desc: "Audio visualizer theme (SIGUSR1)",   cat: "System" },
        "fish":        { label: "Fish",          desc: "Shell syntax and prompt colors",     cat: "System" },
        "fuzzel":      { label: "Fuzzel",        desc: "App launcher palette and config",    cat: "System" }
    })

    // True when every visible item is already on (drives the quiet view-wide on/off link)
    readonly property bool visibleAllOn: {
        if (root.itemEntries.length === 0) return false;
        for (var i = 0; i < root.itemEntries.length; i++) {
            if (!root.itemEntries[i].on) return false;
        }
        return true;
    }

    function metaFor(name) {
        var m = integrationMeta[(name || "").toLowerCase()];
        return m ? m : { label: name, desc: "Matugen template", cat: "Other" };
    }

    function loadPalette() {
        var raw = "";
        try { raw = paletteView.text(); } catch (e) { return; }
        if (!raw || !raw.trim()) return;
        try {
            var p = JSON.parse(raw);
            if (p.primary) root.cPrimary = p.primary;
            if (p.secondary) root.cSecondary = p.secondary;
            if (p.tertiary) root.cTertiary = p.tertiary;
        } catch (e) {
            // Keep previous accent on transient write
        }
    }

    function parseEntries(raw) {
        var lines = (raw || "").split("\n");
        var out = [];
        var seenCats = {};
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (!line || line.charAt(0) === "#" || line.indexOf("=") < 0) continue;
            var eq = line.indexOf("=");
            var name = line.slice(0, eq).trim();
            if (!name) continue;
            var val = line.slice(eq + 1).split("#")[0].trim().toLowerCase();
            var on = !(val === "off" || val === "false" || val === "no" || val === "0");
            var meta = metaFor(name);
            seenCats[meta.cat] = true;
            out.push({
                name: name,
                label: meta.label,
                desc: meta.desc,
                cat: meta.cat,
                on: on
            });
        }

        var cats = ["All"];
        for (var c = 0; c < root.categoryOrder.length; c++) {
            if (seenCats[root.categoryOrder[c]]) cats.push(root.categoryOrder[c]);
        }
        root.availableCategories = cats;
        if (cats.indexOf(root.activeCategory) < 0) root.activeCategory = "All";

        root.entries = out;
        root.rebuildView();
    }

    function loadEntries() {
        var raw = "";
        try { raw = confView.text(); } catch (e) { raw = ""; }
        parseEntries(raw);
    }

    function rebuildView() {
        var q = root.searchText.trim().toLowerCase();
        var total = root.entries.length;
        var onC = 0;
        var groups = {};

        for (var i = 0; i < total; i++) {
            var e = root.entries[i];
            if (e.on) onC++;
            if (root.activeCategory !== "All" && e.cat !== root.activeCategory) continue;
            if (q.length > 0) {
                var hay = (e.name + " " + e.label + " " + e.desc + " " + e.cat).toLowerCase();
                if (hay.indexOf(q) < 0) continue;
            }
            if (!groups[e.cat]) groups[e.cat] = [];
            groups[e.cat].push(e);
        }

        var catNames = Object.keys(groups).sort(function(a, b) {
            var ia = root.categoryOrder.indexOf(a);
            var ib = root.categoryOrder.indexOf(b);
            if (ia < 0) ia = 99;
            if (ib < 0) ib = 99;
            return ia !== ib ? ia - ib : a.localeCompare(b);
        });

        var showSectionHeaders = (root.activeCategory === "All" && q.length === 0);
        var rowsOut = [];
        var itemsOut = [];

        for (var g = 0; g < catNames.length; g++) {
            var cname = catNames[g];
            var items = groups[cname];
            if (showSectionHeaders) {
                rowsOut.push({
                    kind: "section",
                    title: cname,
                    first: g === 0
                });
            }
            for (var j = 0; j < items.length; j++) {
                var item = items[j];
                var itemIdx = itemsOut.length;
                var rowObj = {
                    kind: "item",
                    name: item.name,
                    label: item.label,
                    desc: item.desc,
                    cat: item.cat,
                    on: item.on,
                    itemIndex: itemIdx,
                    lastInGroup: (j === items.length - 1)
                };
                rowsOut.push(rowObj);
                itemsOut.push(rowObj);
            }
        }

        root.totalCount = total;
        root.onCount = onC;
        root.displayRows = rowsOut;
        root.itemEntries = itemsOut;

        if (itemsOut.length === 0) root.selectedIndex = -1;
        else if (root.selectedIndex < 0) root.selectedIndex = 0;
        else if (root.selectedIndex >= itemsOut.length) root.selectedIndex = itemsOut.length - 1;
    }

    function setStatus(text, kind, autoClear) {
        root.statusText = text;
        root.statusKind = kind;
        statusTimer.stop();
        if (autoClear) statusTimer.restart();
    }

    function runToggle(args, affectedNames, msg) {
        if (root.busy || affectedNames.length === 0) return;
        var map = {};
        for (var i = 0; i < affectedNames.length; i++) map[affectedNames[i]] = true;
        root.pendingNames = map;
        root.busy = true;
        setStatus(msg, "busy", false);
        toggleProc.affectedCount = affectedNames.length;
        toggleProc.command = [root.toggleBin].concat(args);
        toggleProc.running = true;
    }

    function toggleByName(name) {
        if (root.busy) return;
        for (var i = 0; i < root.entries.length; i++) {
            var e = root.entries[i];
            if (e.name === name) {
                runToggle([e.name], [e.name], (e.on ? "Disabling " : "Enabling ") + e.label + "…");
                return;
            }
        }
    }

    function toggleVisible(wantOn) {
        if (root.busy) return;
        var names = [];
        for (var i = 0; i < root.itemEntries.length; i++) {
            var e = root.itemEntries[i];
            if (e.on !== wantOn) names.push(e.name);
        }
        if (names.length === 0) return;
        var scope = root.activeCategory === "All" ? "visible" : root.activeCategory;
        runToggle([wantOn ? "--on" : "--off"].concat(names), names,
            (wantOn ? "Enabling " : "Disabling ") + names.length + " in " + scope + "…");
    }

    function triggerRefresh() {
        if (root.busy) return;
        root.busy = true;
        root.pendingNames = {};
        setStatus("Refreshing palette…", "busy", false);
        refreshProc.command = [root.refreshBin];
        refreshProc.running = true;
    }

    function moveSelection(delta) {
        var n = root.itemEntries.length;
        if (n === 0) return;
        if (root.selectedIndex < 0) {
            root.selectedIndex = delta >= 0 ? 0 : n - 1;
            return;
        }
        root.selectedIndex = Math.max(0, Math.min(n - 1, root.selectedIndex + delta));
    }

    function cycleCategory(step) {
        var cats = root.availableCategories;
        if (cats.length <= 1) return;
        var idx = cats.indexOf(root.activeCategory);
        idx = (idx + step + cats.length) % cats.length;
        root.activeCategory = cats[idx];
        root.selectedIndex = 0;
    }

    function closeMenu() {
        if (root.closing) return;
        root.closing = true;
        root.opened = false;
        closeTimer.start();
    }

    onSearchTextChanged: {
        root.selectedIndex = 0;
        rebuildView();
    }
    onActiveCategoryChanged: rebuildView()

    FileView {
        id: confView
        path: root.confFilePath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.loadEntries()
    }

    FileView {
        id: paletteView
        path: root.paletteFilePath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.loadPalette()
    }

    Process {
        id: toggleProc
        property int affectedCount: 0
        onExited: (code) => {
            root.busy = false;
            root.pendingNames = {};
            confView.reload();
            paletteView.reload();
            if (code !== 0) {
                root.setStatus("Failed (exit " + code + ")", "error", false);
            } else {
                root.setStatus(affectedCount === 1 ? "Applied 1 change" : ("Applied " + affectedCount + " changes"), "ok", true);
            }
        }
    }

    Process {
        id: refreshProc
        onExited: (code) => {
            root.busy = false;
            paletteView.reload();
            if (code !== 0) root.setStatus("Refresh failed (exit " + code + ")", "error", false);
            else root.setStatus("Palette refreshed", "ok", true);
        }
    }

    Timer {
        id: statusTimer
        interval: 2200
        onTriggered: {
            if (root.statusKind !== "busy") {
                root.statusText = "";
                root.statusKind = "idle";
            }
        }
    }

    Timer {
        id: backdropTimer
        interval: 180
        running: true
        onTriggered: root.backdropEnabled = true
    }

    Timer {
        id: closeTimer
        interval: 150
        onTriggered: Qt.exit(0)
    }

    Component.onCompleted: {
        loadPalette();
        loadEntries();
    }

    PanelWindow {
        id: win
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "ukishima-matugen-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // Dim scrim
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, root.opened ? 0.50 : 0)
            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        // Click outside to dismiss
        MouseArea {
            anchors.fill: parent
            enabled: root.backdropEnabled
            onClicked: root.closeMenu()
        }

        // Atoll-proportioned single-column sheet
        Item {
            id: sheet
            anchors.centerIn: parent
            width: Math.min(432, parent.width - 48)
            readonly property int maxSheetH: Math.min(600, parent.height - 80)
            readonly property int chromeH: headerRow.implicitHeight + 12
                + searchRow.implicitHeight + 10
                + 1 + 10
                + catRow.implicitHeight + 8
                + 1 + 10
                + footerRow.implicitHeight + 34
            height: Math.min(maxSheetH, Math.max(240, chromeH + Math.max(96, rowsCol.implicitHeight)))
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.96
            transformOrigin: Item.Center

            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            Rectangle {
                anchors.fill: parent
                radius: 22
                border.width: 1
                border.color: root.cHairSoft
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.cCardTop }
                    GradientStop { position: 1.0; color: root.cCardBot }
                }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.56)
                    shadowBlur: 0.9
                    shadowVerticalOffset: 10
                }

                // Subtle top specular hairline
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

            MouseArea { anchors.fill: parent }

            focus: true
            Component.onCompleted: {
                forceActiveFocus();
                root.opened = true;
            }

            function ensureSelectedVisible() {
                if (root.selectedIndex < 0) return;
                for (var i = 0; i < rowRepeater.count; i++) {
                    var child = rowRepeater.itemAt(i);
                    if (child && child.isItem && child.itemIndex === root.selectedIndex) {
                        var yTop = child.y;
                        var yBot = yTop + child.height;
                        if (yTop < bodyFlick.contentY) {
                            bodyFlick.contentY = Math.max(0, yTop - 6);
                        } else if (yBot > bodyFlick.contentY + bodyFlick.height) {
                            bodyFlick.contentY = Math.min(
                                Math.max(0, bodyFlick.contentHeight - bodyFlick.height),
                                yBot - bodyFlick.height + 6
                            );
                        }
                        break;
                    }
                }
            }

            Connections {
                target: root
                function onSelectedIndexChanged() { sheet.ensureSelectedVisible(); }
            }

            Keys.onPressed: (event) => {
                var inSearch = searchField.activeFocus;
                if (event.key === Qt.Key_Escape) {
                    if (root.searchText.length > 0) {
                        searchField.text = "";
                        sheet.forceActiveFocus();
                    } else {
                        root.closeMenu();
                    }
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Tab) {
                    root.cycleCategory(1);
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Backtab) {
                    root.cycleCategory(-1);
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Slash || ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F)) {
                    searchField.forceActiveFocus();
                    searchField.selectAll();
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Down) {
                    root.moveSelection(1);
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Up) {
                    root.moveSelection(-1);
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.selectedIndex >= 0 && root.selectedIndex < root.itemEntries.length) {
                        root.toggleByName(root.itemEntries[root.selectedIndex].name);
                        event.accepted = true;
                    }
                    return;
                }
                if (inSearch) return;

                if (event.key === Qt.Key_J) {
                    root.moveSelection(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_K) {
                    root.moveSelection(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Space) {
                    if (root.selectedIndex >= 0 && root.selectedIndex < root.itemEntries.length) {
                        root.toggleByName(root.itemEntries[root.selectedIndex].name);
                        event.accepted = true;
                    }
                } else if (event.key === Qt.Key_R) {
                    root.triggerRefresh();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 18
                anchors.bottomMargin: 14
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                spacing: 0

                // SettingsHeader-style minimal top bar
                RowLayout {
                    id: headerRow
                    Layout.fillWidth: true
                    implicitHeight: 22
                    spacing: 10

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "MATUGEN"
                        color: root.cSubtle
                        font.family: root.uiFont
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.6
                    }

                    // Subtle 3-dot live palette swatch (click to refresh)
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: swatchRow.implicitWidth + 8
                        implicitHeight: 18

                        Row {
                            id: swatchRow
                            anchors.centerIn: parent
                            spacing: 4
                            opacity: root.busy ? 0.45 : (swatchArea.containsMouse ? 1.0 : 0.82)
                            Behavior on opacity { NumberAnimation { duration: 120 } }

                            Rectangle { width: 6; height: 6; radius: 3; color: root.cPrimary }
                            Rectangle { width: 6; height: 6; radius: 3; color: root.cSecondary }
                            Rectangle { width: 6; height: 6; radius: 3; color: root.cTertiary }
                        }

                        MouseArea {
                            id: swatchArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !root.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.triggerRefresh()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.onCount + "/" + root.totalCount
                        color: root.cFaint
                        font.family: root.monoFont
                        font.pixelSize: 10
                    }

                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 20
                        implicitHeight: 20

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeArea.containsMouse ? root.cCream : root.cDim
                            font.family: root.uiFont
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.closeMenu()
                        }
                    }
                }

                Item { Layout.preferredHeight: 12 }

                // Borderless Atoll SearchField (no box chrome)
                RowLayout {
                    id: searchRow
                    Layout.fillWidth: true
                    implicitHeight: 24
                    spacing: 8

                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Filter integrations…"
                        color: root.cCream
                        placeholderTextColor: root.cFaint
                        selectedTextColor: root.cAccentInk
                        selectionColor: root.cAccent
                        font.family: root.uiFont
                        font.pixelSize: 13
                        background: null
                        padding: 0
                        verticalAlignment: TextInput.AlignVCenter
                        onTextChanged: root.searchText = text

                        cursorDelegate: Item {
                            width: 2
                            height: parent.height
                            property bool blinkOn: true
                            Timer {
                                interval: 530
                                repeat: true
                                running: searchField.activeFocus
                                onTriggered: parent.blinkOn = !parent.blinkOn
                            }
                            Rectangle {
                                anchors.fill: parent
                                color: root.cAccentLit
                                opacity: parent.blinkOn ? 1 : 0
                            }
                        }
                    }

                    Text {
                        visible: root.searchText.length > 0
                        text: "clear"
                        color: clearArea.containsMouse ? root.cCream : root.cFaint
                        font.family: root.monoFont
                        font.pixelSize: 10
                        MouseArea {
                            id: clearArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchField.text = "";
                                sheet.forceActiveFocus();
                            }
                        }
                    }
                }

                Item { Layout.preferredHeight: 10 }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: root.cHairSoft
                }

                Item { Layout.preferredHeight: 10 }

                // SettingsSeg-style quiet category row + view-scoped batch link
                RowLayout {
                    id: catRow
                    Layout.fillWidth: true
                    implicitHeight: 22
                    spacing: 4

                    Row {
                        spacing: 2
                        Repeater {
                            model: root.availableCategories
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool current: root.activeCategory === modelData
                                width: catLbl.implicitWidth + 10
                                height: 22
                                radius: 7
                                color: current
                                    ? Qt.alpha(root.cAccent, 0.22)
                                    : (catArea.containsMouse ? root.cFrameBg : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    id: catLbl
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: current ? root.cCream : (catArea.containsMouse ? root.cSubtle : root.cDim)
                                    font.family: root.uiFont
                                    font.pixelSize: 10
                                    font.weight: current ? Font.DemiBold : Font.Normal
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }

                                MouseArea {
                                    id: catArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activeCategory = modelData;
                                        root.selectedIndex = 0;
                                        bodyFlick.contentY = 0;
                                        sheet.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        visible: root.itemEntries.length > 1
                        text: root.visibleAllOn ? "all off" : "all on"
                        color: root.busy ? Qt.alpha(root.cFaint, 0.45) : (batchArea.containsMouse ? root.cCream : root.cFaint)
                        font.family: root.monoFont
                        font.pixelSize: 10
                        MouseArea {
                            id: batchArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            enabled: !root.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleVisible(!root.visibleAllOn)
                        }
                    }
                }

                Item { Layout.preferredHeight: 8 }

                // Scrollable Atoll SettingsRow body
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Flickable {
                        id: bodyFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: rowsCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.VerticalFlick

                        Column {
                            id: rowsCol
                            width: bodyFlick.width
                            bottomPadding: 4
                            spacing: 0

                            Repeater {
                                id: rowRepeater
                                model: root.displayRows
                                delegate: Item {
                                    id: rowWrap
                                    required property var modelData
                                    readonly property bool isItem: modelData.kind === "item"
                                    readonly property int itemIndex: isItem ? modelData.itemIndex : -1
                                    readonly property bool isOn: isItem ? modelData.on : false
                                    readonly property bool isFocused: isItem && root.selectedIndex === itemIndex
                                    readonly property bool isHovered: isItem && rowHover.hovered
                                    readonly property bool isPending: isItem && !!root.pendingNames[modelData.name]
                                    readonly property bool showCaption: isItem && (isFocused || isHovered)

                                    width: rowsCol.width
                                    height: isItem
                                        ? 38
                                        : (secLabel.implicitHeight + (modelData.first ? 10 : 18))

                                    // Section caption (exact SettingsSection.qml rhythm)
                                    Text {
                                        id: secLabel
                                        visible: !rowWrap.isItem
                                        anchors.left: parent.left
                                        anchors.leftMargin: 6
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: 4
                                        text: !rowWrap.isItem ? rowWrap.modelData.title : ""
                                        color: root.cFaint
                                        font.family: root.uiFont
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.3
                                        font.capitalization: Font.AllUppercase
                                    }

                                    // SettingsRow surface
                                    Item {
                                        visible: rowWrap.isItem
                                        anchors.fill: parent
                                        opacity: rowWrap.isPending ? 0.55 : 1
                                        Behavior on opacity { NumberAnimation { duration: 120 } }

                                        HoverHandler {
                                            id: rowHover
                                            enabled: rowWrap.isItem
                                            onHoveredChanged: {
                                                if (hovered && rowWrap.isItem)
                                                    root.selectedIndex = rowWrap.itemIndex;
                                            }
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            anchors.topMargin: 2
                                            anchors.bottomMargin: 2
                                            radius: 9
                                            color: (rowWrap.isHovered || rowWrap.isFocused) ? root.cFrameBg : "transparent"
                                            Behavior on color { ColorAnimation { duration: 110 } }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 44
                                            spacing: 10

                                            Text {
                                                text: rowWrap.isItem ? rowWrap.modelData.label : ""
                                                color: rowWrap.isOn ? root.cCream : root.cDim
                                                font.family: root.uiFont
                                                font.pixelSize: 13
                                                font.weight: Font.DemiBold
                                                Behavior on color { ColorAnimation { duration: 120 } }
                                            }

                                            // Quiet inline caption revealed on focus/hover without shifting row heights
                                            Text {
                                                Layout.fillWidth: true
                                                text: rowWrap.isItem ? rowWrap.modelData.desc : ""
                                                color: root.cFaint
                                                font.family: root.uiFont
                                                font.pixelSize: 11
                                                horizontalAlignment: Text.AlignRight
                                                elide: Text.ElideRight
                                                opacity: rowWrap.showCaption ? 1 : 0
                                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                            }
                                        }

                                        // Genuine Atoll LinkToggle geometry (28x16, 10x10 knob)
                                        Rectangle {
                                            id: togglePill
                                            anchors.right: parent.right
                                            anchors.rightMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 28
                                            height: 16
                                            radius: 8
                                            color: rowWrap.isOn ? root.cAccent : root.cTileBg
                                            border.width: rowWrap.isOn ? 0 : 1
                                            border.color: root.cBorder
                                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 10
                                                height: 10
                                                radius: 5
                                                color: rowWrap.isOn ? root.cAccentInk : root.cDim
                                                x: rowWrap.isOn ? (parent.width - width - 3) : 3
                                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                Behavior on color { ColorAnimation { duration: 140 } }
                                            }
                                        }

                                        // Hairline row separator (hidden on last row of a group)
                                        Rectangle {
                                            visible: rowWrap.isItem && !rowWrap.modelData.lastInGroup
                                            anchors.bottom: parent.bottom
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            height: 1
                                            color: root.cHairSoft
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: rowWrap.isItem && !root.busy
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.selectedIndex = rowWrap.itemIndex;
                                                root.toggleByName(rowWrap.modelData.name);
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                visible: root.itemEntries.length === 0
                                width: rowsCol.width
                                height: 84
                                Text {
                                    anchors.centerIn: parent
                                    text: root.entries.length === 0 ? "No integrations configured" : "No matches"
                                    color: root.cFaint
                                    font.family: root.uiFont
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }

                Item { Layout.preferredHeight: 10 }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: root.cHairSoft
                }

                Item { Layout.preferredHeight: 10 }

                // Whisper-quiet footer (no boxed keycap clutter)
                RowLayout {
                    id: footerRow
                    Layout.fillWidth: true
                    implicitHeight: 16
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: root.statusText.length > 0
                            ? root.statusText
                            : "↑↓ move · enter toggle · tab category · r refresh"
                        color: root.statusText.length > 0
                            ? (root.statusKind === "error" ? root.cDanger : root.cSubtle)
                            : root.cFaint
                        font.family: root.monoFont
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: root.statusText.length === 0
                        text: "esc"
                        color: root.cFaint
                        font.family: root.monoFont
                        font.pixelSize: 10
                    }
                }
            }
        }
    }
}
