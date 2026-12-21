import QtQuick
import QtQuick.Controls

Item {
    id: splash
    objectName: "startupSplash"
    required property bool ready
    required property bool failed
    property bool nightMode: false
    property real phase: 0
    property bool skipped: false
    property bool leaving: false
    property real reveal: 0
    signal finished()
    signal quitRequested()

    function settle() {
        if (failed || leaving || !ready || (!skipped && phase < 1))
            return
        leaving = true
        if (skipped) finished()
        else dissolve.start()
    }
    function skip() {
        if (leaving || failed) return
        skipped = true
        serving.stop()
        phase = 1
        settle()
    }
    function after(t, span) {
        const f = Math.max(0, Math.min(1, (phase - t) / span))
        return 1 - Math.pow(1 - f, 3)
    }

    onReadyChanged: settle()
    Component.onCompleted: {
        forceActiveFocus()
        serving.start()
    }
    NumberAnimation {
        id: serving
        target: splash; property: "phase"
        from: 0; to: 1; duration: 1230
        onFinished: splash.settle()
    }
    NumberAnimation {
        id: dissolve
        target: splash; property: "reveal"
        from: 0; to: 1
        duration: 210
        easing.type: Easing.InOutCubic
        onFinished: splash.finished()
    }

    Item {
        anchors.fill: parent
        opacity: 1 - splash.reveal
        Rectangle { anchors.fill: parent; color: splash.nightMode ? "#1c203c" : "#b9ad90" }
        Item {
            id: scene
            anchors.centerIn: parent
            width: 1240; height: 780
            // One design space for the projected room, furniture and the animated sprites.
            scale: Math.max(parent.width / width, parent.height / height)
            Image { anchors.fill: parent; source: splash.nightMode ? "StartupGardenNight.webp" : "StartupGardenDay.webp" }
            Rectangle {
                width: scene.width; height: 282; x: 0; y: 0
                opacity: splash.nightMode ? .62 : .53
                gradient: Gradient {
                    GradientStop { position: 0; color: splash.nightMode ? "#161934" : "#fff3cc" }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 94; text: splash.nightMode ? qsTr("◆   НОЧЬ В САДУ  /  ЗАЗЕРКАЛЬЕ   ◆")
                    : qsTr("◆   УТРО В САДУ  /  ЗАЗЕРКАЛЬЕ   ◆")
                color: splash.nightMode ? "#e1c4f1" : "#66334a"; font.pixelSize: 13; font.letterSpacing: 2.45
                opacity: .63 + .37 * splash.after(0, .24)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 124; text: "TeapotGrid"
                color: splash.nightMode ? "#f6eaff" : "#402334"; font.family: Qt.platform.os === "windows" ? "Georgia" : "DejaVu Serif"
                font.pixelSize: 64; font.bold: true
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 210; width: 213; height: 1
                color: splash.nightMode ? "#b2a1dc" : "#8e5f65"; opacity: .7
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 201; text: "◆"; font.pixelSize: 15; color: splash.nightMode ? "#cdc1ef" : "#935b6a"
                style: Text.Outline; styleColor: splash.nightMode ? "#321f57" : "#f9e4c2"
            }

            component Place: Image {
                property real arrival: 0
                property real fromX: 0
                property real fromY: 0
                property real fromAngle: 0
                property real restingAngle: 0
                property real fromScale: 1
                property real targetX
                property real targetY
                x: targetX + fromX * (1-arrival)
                y: targetY + fromY * (1-arrival)
                rotation: restingAngle + fromAngle * (1-arrival)
                scale: fromScale + (1-fromScale) * arrival
                opacity: arrival
                fillMode: Image.PreserveAspectFit
            }
            Repeater {
                model: [
                    {x: 181, y: 223, side: -1, size: 44, suit: "Spade", angle: -36, depth: .87},
                    {x: 344, y: 282, side: 1, size: 29, suit: "Diamond", angle: 18, depth: .55},
                    {x: 725, y: 294, side: -1, size: 21, suit: "", angle: -19, depth: .39},
                    {x: 1044, y: 195, side: 1, size: 54, suit: "", angle: 33, depth: .92},
                    {x: 908, y: 265, side: -1, size: 30, suit: "Spade", angle: -47, depth: .66}
                ]
                delegate: Image {
                    required property var modelData
                    source: "StartupCard" + modelData.suit + ".svg"
                    width: modelData.size
                    height: width * 1.25
                    x: modelData.x + modelData.side * (splash.phase - .5) * 55 * modelData.depth
                    y: modelData.y + splash.phase * 30 * modelData.depth
                    rotation: modelData.angle + modelData.side * (splash.phase - .5) * 26
                    opacity: modelData.depth * splash.after(0, .34)
                }
            }
            Image { anchors.fill: parent; source: splash.nightMode ? "StartupTableNight.svg" : "StartupTable.svg" }
            Item {
                // Both the runner and the exposed wood use the exact same projection.
                width: scene.width * (.14 + .86 * splash.after(0, .34))
                height: scene.height
                opacity: splash.after(0, .16)
                clip: true
                Image { width: scene.width; height: scene.height; source: splash.nightMode ? "StartupLinenNight.svg" : "StartupLinen.svg" }
            }
            Place {
                source: splash.nightMode ? "PorcelainNight.svg" : "Porcelain.svg"; width: 213; height: 126
                targetX: 351; targetY: 313; fromY: -32; fromX: -22; fromAngle: -4
                arrival: splash.after(.22, .37)
            }
            Place {
                source: splash.nightMode ? "StartupCakeNight.svg" : "StartupCake.svg"; width: 158; height: 98
                targetX: 732; targetY: 383; fromX: 33; fromY: -31; fromAngle: 5; restingAngle: 4
                arrival: splash.after(.48, .32)
            }
            Place {
                source: splash.nightMode ? "StartupSaucerNight.svg" : "StartupSaucer.svg"; width: 200; height: 70
                targetX: 467; targetY: 419; fromY: -30; fromX: -18; restingAngle: 5
                arrival: splash.after(.32, .29)
            }
            Place {
                source: splash.nightMode ? "StartupCupNight.svg" : "StartupCup.svg"; width: 174; height: 109
                targetX: 484; targetY: 362; fromY: -42; fromX: 23; fromAngle: 6; restingAngle: 5
                arrival: splash.after(.45, .34)
            }
            Place {
                source: splash.nightMode ? "StartupSpoonNight.svg" : "StartupSpoon.svg"; width: 101; height: 30
                targetX: 602; targetY: 484; fromX: 34; fromAngle: 11; restingAngle: 9
                arrival: splash.after(.64, .29)
            }
            Repeater {
                model: [
                    [147, 369, 9, -31], [219, 459, 7, 26], [943, 450, 8, 41],
                    [1025, 561, 12, 49], [311, 612, 10, -15], [824, 560, 7, 57],
                    [77, 530, 15, 73], [1139, 392, 11, -34]
                ]
                delegate: Rectangle {
                    required property var modelData
                    x: modelData[0] + splash.phase * 21
                    y: modelData[1] + splash.phase * 30
                    width: modelData[2]; height: width * .50
                    radius: width * .25
                    color: "#b55272"
                    rotation: modelData[3] + splash.phase * 48
                    opacity: .73 * splash.after(.14, .43)
                }
            }
        }

        StartupLoadingDial {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.rightMargin: Math.max(28, parent.width * .037)
            anchors.bottomMargin: Math.max(24, parent.height * .038)
            width: Math.min(328, parent.width * .35)
            nightMode: splash.nightMode
            phase: splash.phase
            ready: splash.ready
            failed: splash.failed
        }

        TapHandler { onTapped: splash.skip() }
        StartupSkipButton {
            objectName: "skipStartupButton"
            anchors.bottom: parent.bottom; anchors.left: parent.left
            anchors.bottomMargin: Math.max(25, parent.height * .043)
            anchors.leftMargin: Math.max(28, parent.width * .038)
            nightMode: splash.nightMode
            closingInstead: splash.failed
            enabled: !splash.leaving
            onClicked: splash.failed ? splash.quitRequested() : splash.skip()
        }
    }
}
