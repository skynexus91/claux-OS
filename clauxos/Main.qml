import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    title: "ClauxOS 0.3"
    visibility: Window.FullScreen
    width: 1280
    height: 720
    color: "#0f131a"
    palette.window: "#191f29"
    palette.windowText: "#f6f1ec"
    palette.base: "#232b36"
    palette.text: "#f6f1ec"
    palette.button: "#252d39"
    palette.buttonText: "#f6f1ec"
    palette.highlight: "#efb59b"
    palette.highlightedText: "#201916"

    property bool romanian: claux.locale === "ro"
    property bool renderingSuspended: false
    property int focusIndex: 6
    readonly property real scaleUnit: Math.max(0.69, Math.min(1.6, width / 1280))
    readonly property color ink: "#f6f1ec"
    readonly property color muted: "#adb4c1"
    readonly property color accent: "#efb59b"
    readonly property var history: claux.recent_games
    readonly property string leadGame: history[0] || claux.games[0] || ""
    readonly property var recent: history.slice(1, 4)

    function translate(ro, en) { return romanian ? ro : en }
    function px(size) { return Math.round(size * scaleUnit) }

    function playGame(title) {
        if (!title) return
        const profile = claux.game_profile(title)
        if (profile.mode === undefined)
            gameProfileDialog.edit(title, true)
        else
            claux.launch_game(title)
    }

    function destination(key) {
        switch (key) {
        case "home": homePrimary.forceActiveFocus(); break
        case "library": libraryDialog.open(); break
        case "stores": storeDialog.open(); break
        case "social": socialDialog.open(); break
        case "settings": settingsDialog.open(); break
        }
    }

    function setting(key) {
        switch (key) {
        case "profiles": accountDialog.open(); break
        case "power": modeDialog.open(); break
        case "diagnostics": claux.report(); break
        case "locale": claux.set_locale(romanian ? "en" : "ro"); break
        case "bios": biosDialog.open(); break
        default: claux.open(key)
        }
    }

    function homeButton(index) {
        if (index < 5) return nav.itemAt(index)
        if (index === 5) return desktopButton
        if (index === 6) return homePrimary
        if (index === 7) return homeSecondary
        return recentButtons.itemAt(index - 8)
    }

    function moveHome(action) {
        let target = focusIndex
        const count = 8 + recent.length
        switch (action) {
        case "left": case "previous": target = (target + count - 1) % count; break
        case "right": case "next": target = (target + 1) % count; break
        case "up": target = target >= 8 ? 6 : target >= 6 ? 1 : target; break
        case "down": target = target < 6 ? 6 : target < 8 && recent.length ? 8 : target; break
        }
        const item = homeButton(target)
        if (item) item.forceActiveFocus()
    }

    component ConsoleButton: Button {
        id: control
        property bool emphasized: false
        property int routeIndex: -1
        leftPadding: window.px(18)
        rightPadding: window.px(18)
        implicitHeight: window.px(47)
        font.pixelSize: window.px(16)
        font.weight: Font.DemiBold
        focusPolicy: Qt.StrongFocus
        onActiveFocusChanged: if (activeFocus && routeIndex >= 0) window.focusIndex = routeIndex
        background: Rectangle {
            radius: window.px(8)
            color: control.activeFocus ? window.accent : control.emphasized ? "#493630" :
                   control.hovered ? "#37414e" : "#232b36"
            border.width: control.activeFocus ? 2 : 1
            border.color: control.activeFocus ? "#ffe3ce" : control.emphasized ? "#a5725e" : "#4a5363"
        }
        contentItem: Label {
            text: control.text
            color: control.activeFocus ? "#271c19" : window.ink
            font: control.font
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
        Keys.onLeftPressed: if (routeIndex >= 0) window.moveHome("left")
        Keys.onRightPressed: if (routeIndex >= 0) window.moveHome("right")
        Keys.onUpPressed: if (routeIndex >= 0) window.moveHome("up")
        Keys.onDownPressed: if (routeIndex >= 0) window.moveHome("down")
        Keys.onReturnPressed: clicked()
    }

    component ConsoleDialog: Dialog {
        modal: true
        focus: true
        palette: window.palette
        implicitWidth: Math.min(window.width - 32, Math.max(530, window.px(515)))
        padding: window.px(18)
        background: Rectangle {
            color: "#1d2531"
            border.color: "#586274"
            radius: window.px(11)
        }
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
            const previous = action === "left" || action === "up" || action === "previous"
            const next = action === "right" || action === "down" || action === "next"
            if (storeDialog.opened || settingsDialog.opened) {
                const dialog = storeDialog.opened ? storeDialog : settingsDialog
                const list = storeDialog.opened ? storeApps : settingsList
                if (action === "back") dialog.close()
                if (previous) list.decrementCurrentIndex()
                if (next) list.incrementCurrentIndex()
                if (action === "select") {
                    if (storeDialog.opened) window.openStore()
                    else {
                        const key = settingsList.currentValue
                        dialog.close()
                        window.setting(key)
                    }
                }
                return
            }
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
                if (next) socialApps.incrementCurrentIndex()
                if (previous) socialApps.decrementCurrentIndex()
                if (action === "select") claux.open(socialApps.currentText)
                return
            }
            if (gameProfileDialog.opened) {
                if (action === "back") gameProfileDialog.close()
                if (next) gameMode.incrementCurrentIndex()
                if (previous) gameMode.decrementCurrentIndex()
                if (action === "select") gameProfileDialog.accept()
                return
            }
            if (playStationDialog.opened) {
                if (action === "back") playStationDialog.close()
                if (next) playStationOptions.incrementCurrentIndex()
                if (previous) playStationOptions.decrementCurrentIndex()
                if (action === "select") claux.open(playStationOptions.currentValue)
                return
            }
            if (addGameDialog.opened) {
                if (action === "back") addGameDialog.close()
                return
            }
            if (libraryDialog.opened) {
                if (action === "back") libraryDialog.close()
                if (next) games.incrementCurrentIndex()
                if (previous) games.decrementCurrentIndex()
                if (action === "add") addGameDialog.open()
                if (action === "options" && games.currentIndex >= 0)
                    gameProfileDialog.edit(games.currentText, false)
                if (action === "select" && games.currentIndex >= 0)
                    window.playGame(games.currentText)
                return
            }
            if (modeDialog.opened) {
                if (action === "back") modeDialog.close()
                if (next) modes.incrementCurrentIndex()
                if (previous) modes.decrementCurrentIndex()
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
            if (next || previous) window.moveHome(action)
            if (action === "select") window.homeButton(window.focusIndex).clicked()
            if (action === "back") homePrimary.forceActiveFocus()
        }
    }

    function openStore() {
        if (storeApps.currentText === "PlayStation") {
            storeDialog.close()
            playStationDialog.open()
        } else {
            claux.open(storeApps.currentText)
        }
    }

    Shortcut { sequence: "F3"; onActivated: window.showMinimized() }

    ConsoleDialog {
        id: storeDialog
        objectName: "storeDialog"
        anchors.centerIn: parent
        title: window.translate("Magazine și emulatoare", "Stores and emulators")
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox {
                id: storeApps
                model: ["Steam", "Heroic", "Lutris", "PlayStation", "RetroArch", "Dolphin", "DOSBox"]
                Layout.preferredWidth: window.px(360)
            }
            Button { text: window.translate("Deschide", "Open"); onClicked: window.openStore() }
        }
    }

    ConsoleDialog {
        id: settingsDialog
        objectName: "settingsDialog"
        anchors.centerIn: parent
        title: window.translate("Setări", "Settings")
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox {
                id: settingsList
                Layout.preferredWidth: window.px(360)
                textRole: "label"
                valueRole: "key"
                model: [
                    {key: "profiles", label: window.translate("Profiluri", "Profiles")},
                    {key: "power", label: window.translate("Performanță", "Performance")},
                    {key: "diagnostics", label: window.translate("Diagnostic", "Diagnostics")},
                    {key: "locale", label: window.translate("Schimbă în engleză", "Switch to Romanian")},
                    {key: "Bluetooth", label: "Bluetooth"},
                    {key: "bios", label: "BIOS Manager"},
                    {key: "Installer", label: window.translate("Instalator", "Installer")}
                ]
            }
            Button {
                text: window.translate("Deschide", "Open")
                onClicked: {
                    const key = settingsList.currentValue
                    settingsDialog.close()
                    window.setting(key)
                }
            }
        }
    }

    Shortcut {
        sequence: "F2"
        onActivated: socialDialog.opened ? socialDialog.close() : socialDialog.open()
    }

    ConsoleDialog {
        id: socialDialog
        objectName: "socialDialog"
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

    ConsoleDialog {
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

    ConsoleDialog {
        id: libraryDialog
        objectName: "libraryDialog"
        anchors.centerIn: parent
        title: window.romanian ? "Bibliotecă locală" : "Local library"
        standardButtons: Dialog.Close
        ColumnLayout {
            ComboBox { id: games; model: claux.games; Layout.preferredWidth: window.px(360) }
            Label { text: window.translate("A Joacă   X Adaugă   Y Profil", "A Play   X Add   Y Profile") }
            Button {
                text: window.romanian ? "Pornește jocul" : "Play"
                enabled: games.currentIndex >= 0
                onClicked: window.playGame(games.currentText)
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

    ConsoleDialog {
        id: gameProfileDialog
        objectName: "gameProfileDialog"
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
            profileArt.clear()
            open()
        }

        onAccepted: {
            claux.set_game_profile(gameTitle, gameMode.currentText, gameFps.values[gameFps.currentIndex])
            claux.set_game_graphics(gameTitle, gameGraphics.values[gameGraphics.currentIndex],
                                    gameAnr.values[gameAnr.currentIndex])
            if (profileArt.text.trim()) claux.set_game_art(gameTitle, profileArt.text)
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
            TextField {
                id: profileArt
                placeholderText: window.translate("Schimbă ilustrația locală", "Change local artwork")
                Layout.preferredWidth: window.px(290)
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

    ConsoleDialog {
        id: addGameDialog
        objectName: "addGameDialog"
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
            TextField {
                id: gameArt
                placeholderText: window.translate("Cale către o imagine locală (opțional)", "Local artwork path (optional)")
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
                        claux.set_game_art(gameTitle.text.trim(), gameArt.text)
                        gameTitle.clear()
                        gameTarget.clear()
                        gameArt.clear()
                        addGameDialog.close()
                    }
                }
            }
        }
    }

    ConsoleDialog {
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

    ConsoleDialog {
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

    ConsoleDialog {
        id: reportDialog
        anchors.centerIn: parent
        title: window.romanian ? "Diagnostic" : "Diagnostics"
        standardButtons: Dialog.Close
        Label { id: report; textFormat: Text.PlainText; width: 480; wrapMode: Text.Wrap }
    }

    ConsoleDialog {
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
        ConsoleDialog {
            id: confirmRemoval
            title: window.romanian ? "Elimini profilul selectat?" : "Remove the selected profile?"
            standardButtons: Dialog.Ok | Dialog.Cancel
            onAccepted: claux.remove_account(profiles.currentText)
        }
    }

    ColumnLayout {
        id: home
        anchors.fill: parent
        anchors.leftMargin: window.px(56)
        anchors.rightMargin: window.px(56)
        anchors.topMargin: window.px(36)
        anchors.bottomMargin: window.px(26)
        spacing: window.px(22)

        RowLayout {
            Layout.fillWidth: true
            spacing: window.px(9)

            Label {
                text: "CLAUX"
                color: window.ink
                font.pixelSize: window.px(24)
                font.weight: Font.Bold
                font.letterSpacing: window.px(3)
                Layout.rightMargin: window.px(17)
                Layout.alignment: Qt.AlignVCenter
            }

            Repeater {
                id: nav
                model: [
                    {key: "home", label: window.translate("Acasă", "Home")},
                    {key: "library", label: window.translate("Bibliotecă", "Library")},
                    {key: "stores", label: window.translate("Magazine", "Stores")},
                    {key: "social", label: "Social"},
                    {key: "settings", label: window.translate("Setări", "Settings")}
                ]
                ConsoleButton {
                    required property int index
                    required property var modelData
                    routeIndex: index
                    text: modelData.label
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: window.destination(modelData.key)
                }
            }

            Item { Layout.fillWidth: true }
            ConsoleButton {
                id: desktopButton
                text: "Desktop"
                routeIndex: 5
                Layout.alignment: Qt.AlignVCenter
                onClicked: window.showMinimized()
            }
        }

        Rectangle {
            id: feature
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: window.px(210)
            radius: window.px(16)
            clip: true
            border.color: "#354457"
            color: "#151d29"

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#141b26" }
                    GradientStop { position: 0.62; color: "#263447" }
                    GradientStop { position: 1; color: "#111720" }
                }
            }

            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    visible: heroArt.status !== Image.Ready
                    width: feature.height * (1.3 + index * 0.23)
                    height: width
                    radius: width / 3.8
                    color: "transparent"
                    border.width: 1
                    border.color: index === 0 ? "#ac7f70" : "#526078"
                    opacity: 0.38 - index * 0.06
                    x: feature.width * 0.69 - index * width * 0.07
                    y: (feature.height - height) / 2
                    rotation: -33
                }
            }

            Image {
                id: heroArt
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * 0.72
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: claux.games.indexOf(window.leadGame) >= 0 ? claux.artwork(window.leadGame) : ""
                visible: status === Image.Ready
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#101720" }
                    GradientStop { position: 0.44; color: "#f0141c27" }
                    GradientStop { position: 0.82; color: "#00151d27" }
                }
            }

            ColumnLayout {
                anchors.left: parent.left
                anchors.leftMargin: window.px(42)
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * 0.61
                spacing: window.px(15)

                Label {
                    visible: window.history.length > 0
                    text: window.translate("Ultimul joc lansat", "Last played")
                    font.pixelSize: window.px(16)
                    font.weight: Font.DemiBold
                    color: window.accent
                }

                Label {
                    Layout.fillWidth: true
                    text: window.leadGame || window.translate("Adaugă primul joc", "Add your first game")
                    font.pixelSize: window.px(63)
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    lineHeight: 0.96
                    color: window.ink
                }

                Label {
                    visible: !window.leadGame
                    Layout.fillWidth: true
                    text: window.translate("Alege un joc instalat, un AppID Steam sau un executabil Windows pentru Proton.",
                                           "Choose an installed game, a Steam AppID, or a Windows executable for Proton.")
                    font.pixelSize: window.px(18)
                    wrapMode: Text.Wrap
                    color: window.muted
                }

                RowLayout {
                    Layout.topMargin: window.px(10)
                    spacing: window.px(12)
                    ConsoleButton {
                        id: homePrimary
                        routeIndex: 6
                        focus: true
                        emphasized: true
                        text: window.history.length ? window.translate("Continuă jocul", "Continue playing") :
                              window.leadGame ? window.translate("Joacă", "Play") :
                              window.translate("Adaugă joc", "Add game")
                        onClicked: window.leadGame ? window.playGame(window.leadGame) : addGameDialog.open()
                    }
                    ConsoleButton {
                        id: homeSecondary
                        routeIndex: 7
                        text: window.leadGame ? window.translate("Vezi biblioteca", "Open library") :
                              window.translate("Vezi magazinele", "Browse stores")
                        onClicked: window.destination(window.leadGame ? "library" : "stores")
                    }
                }
            }
        }

        ColumnLayout {
            visible: window.recent.length > 0
            Layout.fillWidth: true
            spacing: window.px(8)
            Label {
                text: window.translate("Jocuri recente", "Recently played")
                color: window.ink
                font.pixelSize: window.px(20)
                font.weight: Font.DemiBold
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: window.px(10)
                Repeater {
                    id: recentButtons
                    model: window.recent
                    ConsoleButton {
                        required property int index
                        required property string modelData
                        routeIndex: 8 + index
                        text: modelData
                        Layout.fillWidth: true
                        onClicked: window.playGame(modelData)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: window.px(15)
            Label {
                text: window.translate("D-pad  Navigare     A  Deschide     B  Înapoi",
                                       "D-pad  Navigate     A  Select     B  Back")
                color: window.muted
                font.pixelSize: Math.max(12, window.px(14))
            }
            Item { Layout.fillWidth: true }
            Label {
                text: claux.account + "  ·  " + (claux.model || window.translate("PC", "PC")) +
                      "  ·  " + claux.mode + "  ·  0.3"
                color: window.muted
                font.pixelSize: Math.max(12, window.px(14))
                elide: Text.ElideRight
            }
        }
    }

    ConsoleDialog {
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
