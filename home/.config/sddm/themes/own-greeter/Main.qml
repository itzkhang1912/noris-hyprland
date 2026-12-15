//
// khang-greeter - a clean, modern SDDM theme
// Qt6 / QtQuick, Catppuccin Mocha palette
//

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

Rectangle {
    id: root

    // ---- Palette (Catppuccin Mocha) ----
    readonly property color base:     "#1e1e2e"
    readonly property color mantle:   "#181825"
    readonly property color crust:    "#11111b"
    readonly property color text:     "#cdd6f4"
    readonly property color subtext:  "#a6adc8"
    readonly property color overlay:  "#6c7086"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color blue:     "#89b4fa"
    readonly property color red:      "#f38ba8"
    readonly property color green:    "#a6e3a1"
    readonly property color yellow:   "#f9e2af"

    readonly property string mono:   "JetBrainsMono Nerd Font"
    readonly property string script: scriptFont.name

    readonly property bool blurOn: config.blur === undefined ? true : ("" + config.blur === "true")
    readonly property real dim:    config.dim ? parseFloat(config.dim) : 0.55

    property date now: new Date()
    property bool busy: false
    property int attempts: 0
    property bool loginError: false
    property bool fadeOut: false
    property real shakeOffset: 0
    property int selectedSession: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string fallbackUser: ""

    // In test mode (or on first boot) lastUser can be empty; grab the first user instead.
    Repeater {
        model: userModel
        delegate: Item {
            visible: false
            Component.onCompleted: {
                if (index === 0 && root.fallbackUser === "")
                    root.fallbackUser = model.name
            }
        }
    }

    function pad(n) {
        return n < 10 ? "0" + n : "" + n
    }

    function greeting() {
        var h = now.getHours()
        if (h < 12) return qsTr("Good morning")
        if (h < 18) return qsTr("Good afternoon")
        if (h < 22) return qsTr("Good evening")
        return qsTr("Good night")
    }

    function prettyUser(u) {
        if (!u) return ""
        return u.charAt(0).toUpperCase() + u.slice(1)
    }

    function greetingLine() {
        var u = currentUser()
        return greeting() + (u ? ", " + prettyUser(u) : "") + "."
    }

    function currentUser() {
        return userModel.lastUser ? userModel.lastUser : fallbackUser
    }

    function currentSession() {
        return selectedSession
    }

    function doLogin() {
        if (password.text.length === 0) {
            password.forceActiveFocus()
            return
        }
        busy = true
        errorText.text = ""
        sddm.login(currentUser(), password.text, currentSession())
    }

    FontLoader {
        id: scriptFont
        source: "fonts/DancingScript.ttf"
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // Safety net: never leave the spinner running forever (test mode has no login reply).
    Timer {
        interval: 10000
        running: root.busy
        repeat: false
        onTriggered: root.busy = false
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: root; property: "shakeOffset"; to: -10; duration: 55 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 10;  duration: 55 }
        NumberAnimation { target: root; property: "shakeOffset"; to: -7;  duration: 55 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 7;   duration: 55 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 0;   duration: 55 }
    }

    // ---- Background ----
    Image {
        id: bg
        anchors.fill: parent
        source: config.background ? config.background : "background.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: !root.blurOn
    }

    FastBlur {
        anchors.fill: parent
        source: bg
        radius: 48
        cached: true
        visible: root.blurOn
    }

    Rectangle {
        anchors.fill: parent
        color: root.crust
        opacity: root.dim
    }

    // subtle top-to-bottom vignette for legibility
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.18) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
        }
    }

    // click empty space to refocus the password field
    MouseArea {
        anchors.fill: parent
        onClicked: password.forceActiveFocus()
    }

    // ---- Top-right quick controls ----
    Row {
        id: topControls
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Math.round(root.height * 0.03)
        anchors.rightMargin: Math.round(root.width * 0.025)
        spacing: 10
        opacity: root.fadeOut ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 350 } }

        // Keyboard layout
        Rectangle {
            height: 34
            width: kbRow.implicitWidth + 28
            radius: height / 2
            color: Qt.rgba(30 / 255, 30 / 255, 46 / 255, 0.72)
            border.width: 1
            border.color: root.surface1

            Row {
                id: kbRow
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: keyboard.layouts && keyboard.layouts.length > 0
                          ? keyboard.layouts[keyboard.currentLayout].toUpperCase()
                          : "US"
                    font.family: root.mono
                    font.pixelSize: 13
                    color: root.text
                }
            }

            MouseArea {
                id: kbArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: keyboard.layouts && keyboard.layouts.length > 1
                             ? Qt.PointingHandCursor
                             : Qt.ArrowCursor
                onClicked: {
                    if (!keyboard.layouts || keyboard.layouts.length < 2)
                        return
                    keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
                }

                ToolTip.visible: kbArea.containsMouse
                ToolTip.text: keyboard.layouts && keyboard.layouts.length > 1
                              ? qsTr("Click to switch keyboard layout")
                              : qsTr("Only one keyboard layout configured")
            }
        }

        // Caps lock indicator
        Rectangle {
            visible: keyboard.capsLock
            height: 34
            width: capsText.implicitWidth + 24
            radius: height / 2
            color: Qt.rgba(249 / 255, 226 / 255, 175 / 255, 0.16)
            border.width: 1
            border.color: root.yellow

            Text {
                id: capsText
                anchors.centerIn: parent
                text: "CAPS"
                font.family: root.mono
                font.pixelSize: 12
                font.bold: true
                color: root.yellow
            }
        }

        // add more top-right controls here (numlock, battery, accessibility...)
    }

    // ---- Center cluster ----
    Column {
        id: centerColumn
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -Math.round(root.height * 0.03)
        spacing: Math.round(root.height * 0.008)
        opacity: root.fadeOut ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 350 } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.greetingLine()
            color: root.text
            font.family: root.script
            font.pixelSize: Math.round(root.height * 0.045)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.pad(root.now.getHours()) + ":" + root.pad(root.now.getMinutes())
            color: root.text
            font.family: root.script
            font.pixelSize: Math.round(root.height * 0.11)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d MMMM yyyy") + "."
            color: root.subtext
            font.family: root.script
            font.pixelSize: Math.round(root.height * 0.03)
        }

        Item {
            width: 1
            height: Math.round(root.height * 0.035)
        }

        // Password field
        Rectangle {
            id: passBox
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: root.shakeOffset
            width: Math.min(Math.round(root.width * 0.46), 620)
            height: Math.round(root.height * 0.07)
            radius: height / 2
            color: Qt.rgba(30 / 255, 30 / 255, 46 / 255, 0.82)
            border.width: 1
            border.color: root.loginError
                          ? root.red
                          : (password.activeFocus ? root.blue : root.surface1)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(passBox.height * 0.38)
                anchors.rightMargin: 8
                spacing: 10

                Glyph {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Math.round(passBox.height * 0.32)
                    Layout.preferredHeight: Math.round(passBox.height * 0.32)
                    kind: "user"
                    color: root.loginError
                           ? root.red
                           : (password.activeFocus ? root.blue : root.overlay)
                }

                TextInput {
                    id: password
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    color: root.text
                    font.family: root.mono
                    font.pixelSize: Math.round(passBox.height * 0.34)
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    selectionColor: root.blue
                    selectedTextColor: root.base
                    focus: true
                    clip: true
                    onAccepted: root.doLogin()
                    onTextChanged: {
                        errorText.text = ""
                        if (password.text.length > 0)
                            root.loginError = false
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Password")
                        color: root.overlay
                        font: password.font
                        visible: password.text.length === 0
                    }
                }

                Rectangle {
                    Layout.preferredWidth: Math.round(passBox.height * 0.55)
                    Layout.preferredHeight: Math.round(passBox.height * 0.55)
                    Layout.alignment: Qt.AlignVCenter
                    radius: height / 2
                    color: eyeArea.containsMouse ? Qt.rgba(137 / 255, 180 / 255, 250 / 255, 0.14) : "transparent"

                    Glyph {
                        anchors.centerIn: parent
                        width: Math.round(parent.height * 0.62)
                        height: width
                        kind: password.echoMode === TextInput.Password ? "eye" : "eyeOff"
                        color: password.echoMode === TextInput.Password
                               ? (eyeArea.containsMouse ? root.text : root.overlay)
                               : root.blue
                    }

                    MouseArea {
                        id: eyeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            password.echoMode = password.echoMode === TextInput.Password
                                               ? TextInput.Normal
                                               : TextInput.Password
                            password.forceActiveFocus()
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: Math.round(passBox.height * 0.62)
                    Layout.preferredHeight: Math.round(passBox.height * 0.62)
                    Layout.alignment: Qt.AlignVCenter
                    radius: height / 2
                    color: submitArea.containsMouse ? root.blue : "transparent"

                    Spinner {
                        anchors.centerIn: parent
                        width: Math.round(parent.height * 0.55)
                        height: width
                        visible: root.busy
                        running: root.busy
                        color: submitArea.containsMouse ? root.base : root.blue
                    }

                    Glyph {
                        anchors.centerIn: parent
                        width: Math.round(parent.height * 0.46)
                        height: width
                        visible: !root.busy
                        kind: "arrow"
                        color: submitArea.containsMouse ? root.base : root.subtext
                    }

                    MouseArea {
                        id: submitArea
                        anchors.fill: parent
                        enabled: !root.busy
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.doLogin()
                    }
                }
            }
        }

        Text {
            id: errorText
            anchors.horizontalCenter: parent.horizontalCenter
            text: ""
            color: root.red
            font.family: root.mono
            font.pixelSize: Math.round(root.height * 0.018)
        }

        Item {
            width: 1
            height: Math.round(root.height * 0.008)
        }

        // Session pills
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Repeater {
                model: sessionModel
                delegate: Rectangle {
                    height: 30
                    width: sessText.implicitWidth + 26
                    radius: height / 2
                    color: root.selectedSession === index
                           ? Qt.rgba(137 / 255, 180 / 255, 250 / 255, 0.16)
                           : Qt.rgba(30 / 255, 30 / 255, 46 / 255, 0.55)
                    border.width: 1
                    border.color: root.selectedSession === index ? root.blue : root.surface1

                    Text {
                        id: sessText
                        anchors.centerIn: parent
                        text: model.name
                        color: root.selectedSession === index ? root.blue : root.subtext
                        font.family: root.mono
                        font.pixelSize: 12
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedSession = index
                    }
                }
            }
        }

        Item {
            width: 1
            height: Math.round(root.height * 0.01)
        }

        // Power buttons
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(root.width * 0.014)

            Repeater {
                model: [
                    { icon: "power",  action: "power",   enabled: sddm.canPowerOff },
                    { icon: "reboot", action: "reboot",  enabled: sddm.canReboot },
                    { icon: "sleep",  action: "suspend", enabled: sddm.canSuspend },
                    { icon: "hibernate", action: "hibernate", enabled: sddm.canHibernate }
                ]

                delegate: Rectangle {
                    width: Math.round(root.height * 0.055)
                    height: width
                    radius: width / 2
                    color: powerArea.containsMouse && modelData.enabled
                           ? Qt.rgba(137 / 255, 180 / 255, 250 / 255, 0.18)
                           : Qt.rgba(30 / 255, 30 / 255, 46 / 255, 0.72)
                    border.width: 1
                    border.color: modelData.enabled
                                  ? (powerArea.containsMouse ? root.blue : root.surface1)
                                  : root.surface0

                    Glyph {
                        anchors.centerIn: parent
                        width: Math.round(parent.height * 0.42)
                        height: width
                        kind: modelData.icon
                        color: modelData.enabled
                               ? (powerArea.containsMouse ? root.blue : root.text)
                               : root.overlay
                    }

                    MouseArea {
                        id: powerArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!modelData.enabled) return
                            if (modelData.action === "power") sddm.powerOff()
                            else if (modelData.action === "reboot") sddm.reboot()
                            else if (modelData.action === "suspend") sddm.suspend()
                            else if (modelData.action === "hibernate") sddm.hibernate()
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.busy = false
            password.text = ""
            root.loginError = true
            root.attempts++
            errorText.text = qsTr("Incorrect password (%1), try again").arg(root.attempts)
            shakeAnim.restart()
            password.forceActiveFocus()
        }

        function onLoginSucceeded() {
            root.busy = false
            root.loginError = false
            root.attempts = 0
            errorText.text = ""
            root.fadeOut = true
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
