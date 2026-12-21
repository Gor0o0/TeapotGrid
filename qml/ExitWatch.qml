import QtQuick

Item {
    id: watch

    required property bool motionAllowed
    property bool nightMode: false
    required property bool running
    readonly property bool winding: gesture.running
    property int beat: 0
    property int previousStyle: -1
    property int gestureStyle: -1
    property real sweep: 0
    property real lean: 0
    property real crownPress: 0
    property real flash: 0
    property real swing: 0
    property int spinDuration: 335
    signal finished()

    width: 165
    height: 185
    Accessible.ignored: true

    function wind(forward) {
        if (!motionAllowed) {
            finished();
            return;
        }
        const options = [0, 1, 2].filter(style => style !== previousStyle);
        gestureStyle = options[Math.floor(Math.random() * options.length)];
        previousStyle = gestureStyle;
        const sign = forward ? 1 : -1;
        sweep = 0;
        swing = sign * [205, 260, 320][gestureStyle];
        spinDuration = [315, 335, 355][gestureStyle];
        gesture.start();
    }

    function reset() {
        gesture.stop();
        crownPress = 0;
        flash = 0;
        lean = 0;
        sweep = 0;
    }

    Timer {
        interval: 1000
        repeat: true
        running: watch.running && watch.motionAllowed && !watch.winding
        onTriggered: watch.beat = (watch.beat + 1) % 60
    }

    SequentialAnimation {
        id: gesture
        ParallelAnimation {
            NumberAnimation { target: watch; property: "crownPress"; to: 2.8; duration: 52; easing.type: Easing.OutQuad }
            NumberAnimation { target: watch; property: "flash"; to: 1; duration: 52 }
        }
        ParallelAnimation {
            NumberAnimation {
                target: watch; property: "sweep"
                from: 0; to: watch.swing; duration: watch.spinDuration
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: watch; property: "crownPress"; to: 0; duration: 105
                easing.type: Easing.OutQuad
            }
            SequentialAnimation {
                NumberAnimation { target: watch; property: "lean"; to: watch.gestureStyle === 1 ? watch.swing / 52 : 0; duration: 145; easing.type: Easing.InOutSine }
                NumberAnimation { target: watch; property: "lean"; to: 0; duration: 165; easing.type: Easing.InOutSine }
            }
            NumberAnimation { target: watch; property: "flash"; to: 0; duration: 265; easing.type: Easing.OutQuad }
        }
        PauseAnimation { duration: 125 }
        onFinished: watch.finished()
    }

    Image {
        objectName: "watchChain"
        anchors.fill: parent
        source: watch.nightMode ? "ExitChainNight.svg" : "ExitChain.svg"
    }
    Item {
        x: 40
        y: 29
        width: 145
        height: 156
        transformOrigin: Item.Top
        rotation: 9 + watch.lean
        Image {
            objectName: "watchBody"
            anchors.fill: parent
            source: watch.nightMode ? "ExitWatchBodyNight.svg" : "ExitWatchBody.svg"
        }
        Rectangle {
            x: 53; y: 8 + watch.crownPress; width: 14; height: 11; radius: 3
            border.color: (watch.nightMode ? "#4b3b58" : "#46293b")
            border.width: 1.4
            color: watch.flash > .3 ? (watch.nightMode ? "#c9b8cf" : "#fff0c7") : (watch.nightMode ? "#a88fa7" : "#edb980")
            Repeater {
                model: 4
                Rectangle { required property int index; x: 2.4 + index * 2.7; y: 1.5; width: 1.2; height: 7; radius: .55; color: (watch.nightMode ? "#735e78" : "#ad775a") }
            }
        }
        Item {
            x: 25; y: 33; width: 70; height: 70
            Item {
                anchors.fill: parent; rotation: -55
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 19; width: 2.25; height: 19; radius: 1.1; color: (watch.nightMode ? "#4e3b62" : "#5b2542") }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 20; width: 5.8; height: 5.8; radius: 1; rotation: 45; color: (watch.nightMode ? "#4e3b62" : "#5b2542") }
            }
            Item {
                anchors.fill: parent; rotation: 59
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 11; width: 1.8; height: 28; radius: .9; color: (watch.nightMode ? "#4e3b62" : "#5b2542") }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 14; width: 4.3; height: 4.3; radius: .7; rotation: 45; color: (watch.nightMode ? "#4e3b62" : "#5b2542") }
            }
            Item {
                anchors.fill: parent
                rotation: watch.beat * 6 + watch.sweep
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 1.55; height: 36; radius: .7; color: (watch.nightMode ? "#875171" : "#c72658") }
            }
            Rectangle {
                anchors.centerIn: parent; width: 6; height: 6; radius: 3
                color: (watch.nightMode ? "#a88fa7" : "#edb980"); border.color: (watch.nightMode ? "#4b3b58" : "#46293b")
            }
        }
        Image { anchors.fill: parent; source: watch.nightMode ? "ExitWatchGlassNight.svg" : "ExitWatchGlass.svg" }
        Rectangle {
            x: 19; y: 27; width: 82; height: 82; radius: 41
            color: "transparent"; border.color: (watch.nightMode ? "#c0adca" : "#fff3b1"); border.width: 2
            opacity: watch.flash * .75
        }
    }
}
