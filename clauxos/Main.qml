import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    title: "ClauxOS 0.3"
    visibility: Window.FullScreen
    width: 1280
    height: 720
    color: "#141720"

    property bool romanian: claux.locale === "ro"
    property int tile: 0
    property bool renderingSuspended: false


    function playSelectedGame() {
        const profile = claux.game_profile(games.currentText)
        if (profile.mode === undefined)
            gameProfileDialog.edit(games.currentText, true)
        else
            claux.launch_game(games.currentText)
    }

    function move(step) {
        tile = (tile + step + cards.count) % cards.count
        cards.itemAt(tile).forceActiveFocus()
    }

    Connections {
        target: claux
        function onReport_ready(message) {
            report.text = message
            reportDialog.open()
        }
        function onSuspend_rendering(suspend) {
            window.renderingSuspended = suspend
            if (suspend)
                window.hide()
            else
                window.showFullScreen()
        }
        function onInput_action(action) {
            if (action === "social") {
                if (socialDialog.opened) socialDialog.close()
                else {
                    window.showFullScreen()
                    socialDialog.open()
                }
                return
            }
            if (socialDialog.opened) {
                if (action === "back") socialDialog.close()
                if (action === "next") socialApps.incrementCurrentIndex()
                if (action === "previous") socialApps.decrementCurrentIndex()
                if (action === "select") claux.open(socialApps.currentText)
                return
            }
            if (gameProfileDialog.opened) {
                if (action === "back") gameProfileDialog.close()
                if (action === "next") gameMode.incrementCurrentIndex()
                if (action === "previous") gameMode.decrementCurrentIndex()
                if (action === "select") gameProfileDialog.accept()
                return
            }
            if (playStationDialog.opened) {
                if (action === "back") playStationDialog.close()
                if (action === "next") playStationOptions.incrementCurrentIndex()
                if (action === "previous") playStationOptions.decrementCurrentIndex()
                if (action === "select") claux.open(playStationOptions.currentValue)
                return
            }
            if (addGameDialog.opened) {
                if (action === "back") addGameDialog.close()
                return
            }
            if (libraryDialog.opened) {
                if (action === "back") libraryDialog.close()
                if (action === "next") games.incrementCurrentIndex()
                if (action === "previous") games.decrementCurrentIndex()
                if (action === "select" && games.currentIndex >= 0)
                    window.playSelectedGame()
                return
            }
            if (modeDialog.opened) {
                if (action === "back") modeDialog.close()
                if (action === "next") modes.incrementCurrentIndex()
                if (action === "previous") modes.decrementCurrentIndex()
                if (action === "select") {
                    claux.set_mode(modes.currentText)
                    modeDialog.close()
                }
                return
            }
            if (biosDialog.opened || biosConfirmDialog.opened) {
                if (action === "back") {
                    if (biosConfirmDialog.opened) biosConfirmDialog.close()
                    else biosDialog.close()
                }
                if (action === "select" && biosConfirmDialog.opened)
                    biosConfirmDialog.accept()
                return
            }
            if (reportDialog.opened || accountDialog.opened) {
                if (action === "back") {
                    reportDialog.close()
                    accountDialog.close()
                }
                return
            }
            if (action === "next") window.move(1)
            if (action === "previous") window.move(-1)
            if (action === "select") cards.itemAt(tile).trigger()
            if (action === "back") window.showMinimized()
        }
    }

    Shortcut {
        sequence: "F2"
        onActivated: socialDialog.opened ? socialDialog.close() : socialDialog.open()
    }

    Dialog {
        id: socialDialog
        anchors.centerIn: parent
        title: "Social"
        standardButtons: Dialog.Close
        onClosed: if (window.renderingSuspended) window.hide()
        ColumnLayout {
            ComboBox {
                id: socialApps
                model: ["Discord", "Facebook", "X"]
                Layout.preferredWidth: 350
            }
            Button {
                text: window.romanian ? "Deschide" : "Open"
                onClicked: claux.open(socialApps.currentText)
            }
        }
    }

    Dialog {
        id: playStationDialog
        anchors.centerIn: parent
        title: "PlayStation"
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox {
                id: playStationOptions
                Layout.preferredWidth: 430
                textRole: "label"
                valueRole: "key"
                model: [
                    {key: "RetroArch", label: "RetroArch (PS1)"},
                    {key: "PCSX-R", label: "PCSX-R (PS1)"},
                    {key: "DuckStation", label: "DuckStation (PS1)"},
                    {key: "PCSX2", label: "PCSX2 (PS2)"},
                    {key: "RPCS3", label: "RPCS3 (PS3)"},
                    {key: "PPSSPP", label: "PPSSPP (PSP)"},
                    {key: "Vita3K", label: "Vita3K (PS Vita)"},
                    {key: "PS Plus", label: "PlayStation Plus Cloud Streaming"},
                    {key: "PS Remote Play", label: "PlayStation Remote Play"},
                    {key: "PS Account", label: window.romanian ? "Cont și asistență PlayStation" : "PlayStation account and support"}
                ]
            }
            Label {
                Layout.preferredWidth: 430
                wrapMode: Text.Wrap
                visible: playStationOptions.currentValue === "PS Plus" || playStationOptions.currentValue === "PS Remote Play"
                text: playStationOptions.currentValue === "PS Plus"
                    ? (window.romanian ? "Serviciu Premium în regiunile acceptate. Client oficial PC pentru Windows. Rulare pe ClauxOS nevalidată."
                                       : "Premium in supported regions. Official Windows PC client. ClauxOS streaming unverified.")
                    : (window.romanian ? "Redare de pe consola PS4 sau PS5 proprie. Client oficial Windows și macOS. Rulare pe ClauxOS nevalidată."
                                       : "Stream from your own PS4 or PS5. Official Windows and macOS client. ClauxOS streaming unverified.")
            }
            Button {
                text: window.romanian ? "Deschide" : "Open"
                onClicked: claux.open(playStationOptions.currentValue)
            }
        }
    }

    Dialog {
        id: libraryDialog
        anchors.centerIn: parent
        title: window.romanian ? "Bibliotecă locală" : "Local library"
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox { id: games; model: claux.games; Layout.preferredWidth: 350 }
            Button {
                text: window.romanian ? "Pornește jocul" : "Play"
                enabled: games.currentIndex >= 0
                onClicked: window.playSelectedGame()
            }
            Button {
                text: window.romanian ? "Profilul jocului" : "Game profile"
                enabled: games.currentIndex >= 0
                onClicked: gameProfileDialog.edit(games.currentText, false)
            }
            Button {
                text: window.romanian ? "Adaugă un joc" : "Add a game"
                onClicked: addGameDialog.open()
            }
        }
    }

    Dialog {
        id: gameProfileDialog
        anchors.centerIn: parent
        property string gameTitle
        property bool startAfter
        title: window.romanian ? "Profil pentru " + gameTitle : "Profile for " + gameTitle
        standardButtons: Dialog.Ok | Dialog.Cancel

        function edit(title, start) {
            gameTitle = title
            startAfter = start
            const profile = claux.game_profile(title)
            gameMode.currentIndex = Math.max(0, gameMode.model.indexOf(profile.mode))
            gameFps.currentIndex = Math.max(0, gameFps.values.indexOf(profile.fps))
            gameGraphics.currentIndex = Math.max(0, gameGraphics.values.indexOf(profile.graphics))
            gameAnr.currentIndex = Math.max(0, gameAnr.values.indexOf(profile.anr))
            open()
        }

        onAccepted: {
            claux.set_game_profile(gameTitle, gameMode.currentText, gameFps.values[gameFps.currentIndex])
            claux.set_game_graphics(gameTitle, gameGraphics.values[gameGraphics.currentIndex],
                                    gameAnr.values[gameAnr.currentIndex])
            if (startAfter) claux.launch_game(gameTitle)
        }
        ColumnLayout {
            Label { text: window.romanian ? "Mod de performanță" : "Performance mode" }
            ComboBox { id: gameMode; model: ["Auto", "Eco", "Balanced", "Performance", "Maximum FPS"] }
            Label { text: window.romanian ? "Limită FPS" : "FPS limit" }
            ComboBox {
                id: gameFps
                property var values: [-1].concat(Array.from(claux.frame_caps))
                model: values.map(function(value) {
                    if (value === -1) return window.romanian ? "Setarea jocului" : "Game default"
                    if (value === 0) return window.romanian ? "Nelimitat" : "Unlimited"
                    return value + " FPS"
                })
            }
            Label { text: window.romanian ? "Scalare grafică" : "Graphics scaling" }
            ComboBox {
                id: gameGraphics
                property var values: ["default", "gamescope-fsr1", "game-fsr", "game-xess"]
                model: [window.romanian ? "Setarea jocului" : "Game default", "Gamescope FSR 1",
                        window.romanian ? "FSR din joc" : "In-game FSR",
                        window.romanian ? "XeSS din joc" : "In-game XeSS"]
            }
            Label { text: "Apex ANR FG (beta)" }
            ComboBox {
                id: gameAnr
                property var values: ["off", "dxgi", "winmm"]
                model: [window.romanian ? "Dezactivat" : "Off", "Proton / dxgi", "Proton / winmm"]
            }
            Label {
                text: window.romanian ? "ANR SR și RR nu sunt disponibile." : "ANR SR and RR are unavailable."
            }
            Button {
                text: window.romanian ? "Ghid oficial ANR" : "Official ANR setup"
                onClicked: claux.open("ANR Setup")
            }
        }
    }

    Dialog {
        id: addGameDialog
        anchors.centerIn: parent
        title: window.romanian ? "Adaugă un joc" : "Add a game"
        standardButtons: Dialog.Cancel
        ColumnLayout {
            TextField {
                id: gameTitle
                placeholderText: window.romanian ? "Titlu" : "Title"
                Layout.preferredWidth: 400
            }
            ComboBox { id: runner; model: ["native", "steam", "umu"] }
            TextField {
                id: gameTarget
                placeholderText: runner.currentText === "steam" ? "Steam AppID" :
                    (window.romanian ? "Calea executabilului" : "Executable path")
                Layout.fillWidth: true
            }
            ComboBox {
                id: gameStore
                model: ["", "egs", "gog", "amazon", "battlenet", "humble", "itchio", "ubisoft"]
                visible: runner.currentText === "umu"
            }
            Button {
                text: window.romanian ? "Salvează" : "Save"
                enabled: gameTitle.text.trim() !== "" && gameTarget.text.trim() !== ""
                onClicked: {
                    if (claux.add_game(gameTitle.text, runner.currentText, gameTarget.text, gameStore.currentText)) {
                        gameTitle.clear()
                        gameTarget.clear()
                        addGameDialog.close()
                    }
                }
            }
        }
    }

    Dialog {
        id: biosDialog
        anchors.centerIn: parent
        title: "BIOS Manager"
        standardButtons: Dialog.Close
        ColumnLayout {
            TextField {
                id: biosPath
                Layout.preferredWidth: 480
                placeholderText: window.romanian ? "Calea fișierului BIOS" : "BIOS file path"
            }
            TextField {
                id: biosManifest
                Layout.fillWidth: true
                placeholderText: window.romanian ? "Calea manifestului SHA-256 JSON" : "SHA-256 JSON manifest path"
            }
            Button {
                text: window.romanian ? "Identifică" : "Identify"
                enabled: biosPath.text.trim() !== "" && biosManifest.text.trim() !== ""
                onClicked: {
                    const digest = claux.inspect_bios(biosPath.text.trim(), biosManifest.text.trim())
                    if (digest !== "") {
                        biosConfirmLabel.text = digest
                        biosConfirmDialog.open()
                    }
                }
            }
        }
    }

    Dialog {
        id: biosConfirmDialog
        anchors.centerIn: parent
        title: window.romanian ? "Confirmi importul BIOS?" : "Import this BIOS?"
        standardButtons: Dialog.Ok | Dialog.Cancel
        Label {
            id: biosConfirmLabel
            Layout.preferredWidth: 480
            textFormat: Text.PlainText
        }
        onAccepted: claux.confirm_bios()
    }

    Dialog {
        id: reportDialog
        anchors.centerIn: parent
        title: window.romanian ? "Diagnostic" : "Diagnostics"
        standardButtons: Dialog.Close
        Label { id: report; textFormat: Text.PlainText; width: 480; wrapMode: Text.Wrap }
    }

    Dialog {
        id: accountDialog
        anchors.centerIn: parent
        title: window.romanian ? "Conturi locale" : "Local profiles"
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox { id: profiles; model: claux.accounts; Layout.fillWidth: true }
            Button {
                text: window.romanian ? "Schimbă profilul" : "Switch To"
                onClicked: claux.switch_to(profiles.currentText)
            }
            Button {
                text: window.romanian ? "Elimină profilul" : "Remove Account"
                enabled: profiles.currentText !== claux.account
                onClicked: confirmRemoval.open()
            }
            TextField {
                id: newName
                placeholderText: window.romanian ? "Nume profil" : "Profile name"
                maximumLength: 48
            }
            Button {
                text: window.romanian ? "Creează profil" : "Create profile"
                onClicked: { claux.add_account(newName.text); newName.clear() }
            }
        }
        Dialog {
            id: confirmRemoval
            title: window.romanian ? "Elimini profilul selectat?" : "Remove the selected profile?"
            standardButtons: Dialog.Ok | Dialog.Cancel
            onAccepted: claux.remove_account(profiles.currentText)
        }
    }

    ColumnLayout {
        id: home
        anchors.fill: parent
        anchors.margins: Math.min(36, window.width / 25)
        spacing: 20

        Label {
            text: "ClauxOS 0.3"
            color: "#f8f2f1"
            font.pixelSize: 44
        }
        Label {
            text: (claux.model || ((window.romanian ? "PC · nivel estimat " : "PC · inferred tier ") + claux.tier_name))
                + "  /  " + claux.account + "  /  " + claux.mode
            color: "#f6c1ac"
            font.pixelSize: 20
        }

        GridLayout {
            id: tileGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 4
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                id: cards
                model: ["Library", "PlayStation", "Steam", "Heroic", "Lutris", "RetroArch", "Dolphin", "DOSBox", "Social",
                        "Bluetooth", "BIOS Manager", "Installer", "Diagnostics", "Profiles", "Language", "Power", "Desktop"]
                Button {
                    required property int index
                    required property string modelData
                    text: !window.romanian ? modelData : ({
                        Library: "Bibliotecă", Installer: "Instalator", Diagnostics: "Diagnostic", Profiles: "Profiluri",
                        Language: "Limbă", Power: "Energie", Desktop: "Suprafață de lucru"
                    }[modelData] || modelData)
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: (home.width - 3 * tileGrid.columnSpacing) / 4
                    focus: index === 0
                    font.pixelSize: 19
                    background: Rectangle {
                        radius: 8
                        color: parent.activeFocus ? "#f6c1ac" : "#292e3b"
                    }
                    contentItem: Label {
                        text: parent.text
                        color: parent.activeFocus ? "#141720" : "#f8f2f1"
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        font: parent.font
                    }
                    onActiveFocusChanged: if (activeFocus) window.tile = index
                    Keys.onLeftPressed: window.move(-1)
                    Keys.onRightPressed: window.move(1)
                    Keys.onUpPressed: window.move(-4)
                    Keys.onDownPressed: window.move(4)
                    Keys.onReturnPressed: trigger()
                    onClicked: trigger()

                    function trigger() {
                        switch (modelData) {
                        case "Library": libraryDialog.open(); break
                        case "PlayStation": playStationDialog.open(); break
                        case "BIOS Manager": biosDialog.open(); break
                        case "Social": socialDialog.open(); break
                        case "Diagnostics": claux.report(); break
                        case "Profiles": accountDialog.open(); break
                        case "Language": claux.set_locale(window.romanian ? "en" : "ro"); break
                        case "Power": modeDialog.open(); break
                        case "Desktop": window.showMinimized(); break
                        default: claux.open(modelData)
                        }
                    }
                }
            }
        }
    }
    Dialog {
        id: modeDialog
        title: window.romanian ? "Mod de performanță" : "Performance mode"
        anchors.centerIn: parent
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox {
                id: modes
                model: ["Auto", "Eco", "Balanced", "Performance", "Maximum FPS"]
                currentIndex: model.indexOf(claux.mode)
            }
            Button {
                text: window.romanian ? "Aplică" : "Apply"
                onClicked: { claux.set_mode(modes.currentText); modeDialog.close() }
            }
        }
    }
}
