pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import shell.services
import stage as Stage

// Bază comună ultra-rapidă GPU pentru cele 4 bare native Quickshell RO
Item {
    id: root
    property var modelData: null
    property string styleId: "noctalia-ro"
    property string styleLabel: "Stil Ryoku"
    property int barHeight: 40
    property int topMargin: 8
    property int sideMargin: 14
    property int cornerRadius: 18
    property bool fullWidth: false
    property bool showTelemetry: false
    property bool showIslandExpand: false
    property bool showCommandDeck: false
    property bool sharpBorder: false

    width: 0
    height: 0

    property bool drawerOpen: false

    // Culori dinamice cu contrast ridicat garantat (Material din Scheme.roles + fallback luminos)
    readonly property var r: Scheme && Scheme.roles ? Scheme.roles : ({})
    readonly property color bgSurface: r.surfaceContainer ? Qt.color(String(r.surfaceContainer)) : Qt.color("#111827")
    readonly property color bgBase: Qt.rgba(bgSurface.r, bgSurface.g, bgSurface.b, root.sharpBorder ? 0.94 : 0.84)
    readonly property color bgCard: r.surfaceContainerHigh ? Qt.rgba(Qt.color(String(r.surfaceContainerHigh)).r, Qt.color(String(r.surfaceContainerHigh)).g, Qt.color(String(r.surfaceContainerHigh)).b, 0.96) : Qt.rgba(0.09, 0.12, 0.19, 0.96)
    readonly property color accent: r.primary ? Qt.color(String(r.primary)) : Qt.color("#60a5fa")
    readonly property color accentText: r.onPrimary ? Qt.color(String(r.onPrimary)) : Qt.color("#08101c")
    readonly property color textMain: r.onSurface ? Qt.color(String(r.onSurface)) : Qt.color("#f1f5f9")
    readonly property color textMuted: r.onSurfaceVariant ? Qt.color(String(r.onSurfaceVariant)) : Qt.color("#94a3b8")
    readonly property color borderCol: root.sharpBorder
        ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.72)
        : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)

    TelemetryModel {
        id: tel
        intervalMs: root.showTelemetry || root.showCommandDeck ? 2000 : 3000
    }

    PanelWindow {
        id: win
        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: root.barHeight + root.topMargin + (root.fullWidth ? 0 : 4)

        readonly property string screenName: win.screen ? String(win.screen.name) : ""
        function publishInset() {
            if (win.screenName !== "")
                Stage.GlobalStates.setBarInset(win.screenName, root.styleId, "top", win.exclusiveZone);
        }
        onExclusiveZoneChanged: win.publishInset()
        Component.onCompleted: win.publishInset()
        Component.onDestruction: {
            if (win.screenName !== "")
                Stage.GlobalStates.setBarInset(win.screenName, root.styleId, "", 0);
        }

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.drawerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "ryoku-bar"

        anchors { top: true; left: true; right: true }
        implicitHeight: root.drawerOpen ? Math.max(480, win.screen ? win.screen.height * 0.55 : 480) : (root.barHeight + root.topMargin + 8)

        mask: Region {
            x: root.drawerOpen ? 0 : Math.round(barRect.x)
            y: root.drawerOpen ? 0 : Math.round(barRect.y)
            width: root.drawerOpen ? win.width : Math.round(barRect.width)
            height: root.drawerOpen ? win.height : Math.round(barRect.height)
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.drawerOpen
            onPressed: root.drawerOpen = false
        }

        Rectangle {
            id: barRect
            y: root.topMargin
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.fullWidth
                ? Math.max(700, parent.width - (root.sideMargin * 2))
                : Math.min(parent.width - (root.sideMargin * 2),
                    Math.max(root.showIslandExpand ? 680 : 760, contentRow.implicitWidth + 36))
            height: root.barHeight
            radius: root.sharpBorder ? 0 : root.cornerRadius
            color: root.bgBase
            border.width: 1
            border.color: root.borderCol

            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // Luciu subtil de sticlă lichidă GPU pentru Dynamic Island & Noctalia
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: !root.sharpBorder
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.14) }
                    GradientStop { position: 0.38; color: Qt.rgba(1, 1, 1, 0.02) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.10) }
                }
            }

            // Riglă tehnică pentru Cyber/Litic Pro
            Canvas {
                anchors.fill: parent
                visible: root.sharpBorder
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.strokeStyle = Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35);
                    ctx.lineWidth = 1;
                    for (let x = 12; x < width; x += 24) {
                        ctx.beginPath();
                        ctx.moveTo(x, height - (x % 96 === 12 ? 7 : 3));
                        ctx.lineTo(x, height);
                        ctx.stroke();
                    }
                }
            }

            RowLayout {
                id: contentRow
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                // Stânga: buton Ryoku Hub + Workspace-uri 1..6
                RowLayout {
                    spacing: 5
                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 26
                        radius: root.sharpBorder ? 0 : 8
                        color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.24)
                        border.width: 1; border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.65)
                        Text {
                            anchors.centerIn: parent
                            text: "力"
                            color: root.accent
                            font.pixelSize: 13; font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tel.runCmd("ryoku-shell hub open")
                        }
                    }

                    Repeater {
                        model: 6
                        delegate: Rectangle {
                            id: wsChip
                            required property int index
                            readonly property int ws: wsChip.index + 1
                            readonly property bool isCur: tel.activeWorkspace === wsChip.ws
                            readonly property bool hasWin: !!tel.occupiedWorkspaces[wsChip.ws]
                            Layout.preferredWidth: wsChip.isCur ? 28 : 22
                            Layout.preferredHeight: 22
                            radius: root.sharpBorder ? 0 : 11
                            color: wsChip.isCur ? root.accent : (wsChip.hasWin ? Qt.rgba(root.textMain.r, root.textMain.g, root.textMain.b, 0.16) : "transparent")
                            border.width: root.sharpBorder && wsChip.isCur ? 1 : 0
                            border.color: root.accent
                            Behavior on Layout.preferredWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: String(wsChip.ws)
                                color: wsChip.isCur ? root.accentText : (wsChip.hasWin ? root.textMain : root.textMuted)
                                font.pixelSize: 11; font.bold: wsChip.isCur
                                font.family: root.sharpBorder ? "JetBrains Mono" : ""
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tel.switchWorkspace(wsChip.ws)
                            }
                        }
                    }
                }

                // Titlu fereastră activă (Hyperion Command Bar)
                Text {
                    visible: root.showCommandDeck
                    Layout.fillWidth: true
                    Layout.maximumWidth: 340
                    elide: Text.ElideRight
                    text: "▸ " + tel.activeWindowTitle
                    color: root.textMain
                    font.pixelSize: 12; font.bold: true
                }

                // Telemetrie hardware LIVE (Cyber/Litic & Hyperion)
                RowLayout {
                    visible: root.showTelemetry || root.showCommandDeck
                    spacing: 12
                    Text {
                        text: "CPU " + tel.cpuTempC + "°C" + (tel.fanRpm > 0 ? " · " + tel.fanRpm + " RPM" : "")
                        color: tel.cpuTempC >= 80 ? "#ff6b6b" : root.accent
                        font.pixelSize: 11; font.bold: true
                        font.family: "JetBrains Mono"
                    }
                    Text {
                        text: "RX580 " + tel.gpuTempC + "°C · " + tel.gpuBusyPct + "% · VRAM " + Math.round(tel.vramUsedMb / 1024 * 10) / 10 + "/" + Math.round(tel.vramTotalMb / 1024) + "G"
                        color: root.textMain
                        font.pixelSize: 11; font.bold: true
                        font.family: "JetBrains Mono"
                    }
                    Text {
                        visible: root.showCommandDeck
                        text: "SSD " + tel.ssdInfo
                        color: root.textMuted
                        font.pixelSize: 11
                        font.family: "JetBrains Mono"
                    }
                }

                Item { Layout.fillWidth: !root.showCommandDeck }

                // Centru: Media + Dynamic Island / Ceas
                Rectangle {
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: centerRow.implicitWidth + 22
                    radius: root.sharpBorder ? 0 : 14
                    color: Qt.rgba(root.textMain.r, root.textMain.g, root.textMain.b, 0.10)

                    RowLayout {
                        id: centerRow
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            visible: !!Media.player && !!Media.player.trackTitle && String(Media.player.trackTitle).length > 0
                            text: "♪ " + (Media.player && Media.player.trackTitle ? String(Media.player.trackTitle).slice(0, 26) : "")
                            color: root.accent
                            font.pixelSize: 11; font.bold: true
                        }
                        Text {
                            text: tel.dateText + " · " + tel.clockText
                            color: root.textMain
                            font.pixelSize: 12; font.bold: true
                            font.family: root.sharpBorder ? "JetBrains Mono" : ""
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.drawerOpen = !root.drawerOpen
                    }
                }

                Item { Layout.fillWidth: !root.showCommandDeck }

                // Dreapta: Acțiuni rapide + Gaming FPS Maxim + OmaImage + Panou
                RowLayout {
                    spacing: 6

                    Rectangle {
                        visible: root.showCommandDeck
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: gmTxt.implicitWidth + 16
                        radius: root.sharpBorder ? 0 : 10
                        color: tel.gameModeActive ? "#22c55e" : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.20)
                        Text {
                            id: gmTxt
                            anchors.centerIn: parent
                            text: tel.gameModeActive ? "⚡ FPS MAXIM ACTIV" : "⚡ Gaming FPS Maxim"
                            color: tel.gameModeActive ? "#08120a" : root.textMain
                            font.pixelSize: 11; font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                tel.runCmd("~/.local/bin/ryoku-gaming --boost");
                                tel.gameModeActive = !tel.gameModeActive;
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: omaTxt.implicitWidth + 14
                        radius: root.sharpBorder ? 0 : 10
                        color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                        Text {
                            id: omaTxt
                            anchors.centerIn: parent
                            text: "✦ OmaImage"
                            color: root.accent
                            font.pixelSize: 11; font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tel.runCmd("~/.local/bin/omaimage")
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: panouTxt.implicitWidth + 14
                        radius: root.sharpBorder ? 0 : 10
                        color: root.drawerOpen ? root.accent : Qt.rgba(root.textMain.r, root.textMain.g, root.textMain.b, 0.14)
                        Text {
                            id: panouTxt
                            anchors.centerIn: parent
                            text: root.drawerOpen ? "✕ Închide" : "☰ Panou"
                            color: root.drawerOpen ? root.accentText : root.textMain
                            font.pixelSize: 11; font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.drawerOpen = !root.drawerOpen
                        }
                    }
                }
            }
        }

        // Panou extensibil interactiv (Dynamic Island / Noctalia Quick Panel / Hyperion Drawer)
        Rectangle {
            visible: root.drawerOpen
            x: root.showIslandExpand ? Math.round((parent.width - width) / 2) : Math.max(16, parent.width - width - root.sideMargin)
            y: root.topMargin + root.barHeight + 8
            width: root.showIslandExpand ? 520 : 420
            height: drawerCol.implicitHeight + 28
            radius: root.sharpBorder ? 0 : 18
            color: root.bgCard
            border.width: 1
            border.color: root.borderCol

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: drawerCol
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.styleLabel
                        color: root.accent
                        font.pixelSize: 14; font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "CPU " + tel.cpuTempC + "°C · GPU " + tel.gpuTempC + "°C · SSD " + tel.ssdInfo
                        color: root.textMuted
                        font.pixelSize: 11
                        font.family: "JetBrains Mono"
                    }
                }

                // Butoane rapide în Română
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: [
                            { t: "🎨 OmaImage Studio RO", c: "~/.local/bin/omaimage" },
                            { t: "🧭 Centru Unelte FZF", c: "kitty --title 'Ryoku Unelte FZF' -e ~/.local/bin/ryoku-unelte" },
                            { t: "📁 Ryoku Fișiere (Nativ)", c: "kitty --title 'Ryoku Fișiere' -e ~/.local/bin/ryoku-files" },
                            { t: "📺 Proiectare TV Sony", c: "kitty --title 'TV Sony Cast' -e ~/.local/bin/ryoku-tv-cast" },
                            { t: "⚡ Partajare QuickShare", c: "kitty --title 'Ryoku QuickShare' -e ~/.local/bin/ryoku-quickshare" },
                            { t: "📷 Camere DDM's", c: "~/.local/bin/ryoku-camere-ai --ui 2>/dev/null || ~/.local/bin/ryoku-camere" },
                            { t: "⌨ Ryoku Kit (Taste)", c: "ryoku-shell hub open keys" },
                            { t: "⚙ Ryoku Setări", c: "ryoku-shell hub open" }
                        ]
                        delegate: Rectangle {
                            id: tileBtn
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            radius: root.sharpBorder ? 0 : 10
                            color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.16)
                            border.width: 1; border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                            Text {
                                anchors.centerIn: parent
                                text: tileBtn.modelData.t
                                color: root.textMain
                                font.pixelSize: 12; font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.drawerOpen = false;
                                    tel.runCmd(tileBtn.modelData.c);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
