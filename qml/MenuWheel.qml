import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

Item {
    id: control
    property int turn: 1
    property int active: ((turn % 5) + 5) % 5
    property bool animate: true
    property bool keyMode: false
    property bool near: false
    property real railWidth: 140
    readonly property real overlayWidth: Math.max(railWidth, Math.min(width, width * .96))
    property bool extended: keyMode || near
    // One reversible track for the main wheel and both corner assemblies.
    // The button sweep is complete at 285 ms, then the corner discs enter.
    readonly property real lead: 285
    readonly property real endTime: 480
    property real travel: 0
    readonly property real reach: 1 - Math.pow(1 - Math.min(1, travel / lead), 3)
    readonly property real cornerPhase: Math.max(0, (travel - lead) / (endTime - lead))
    readonly property real cornerReach: 1 - Math.pow(1 - cornerPhase, 2)
    // The track remains bounded for hover, the wall and the corner wheels.
    // Only the painted carriage travels beyond the two stops. Store the
    // position at a reversal so switching direction never resets the pose.
    property var stroke: ({start: 0, from: 0, to: 0})
    readonly property real carriage: {
        if (!animate)
            return reach
        const t = Math.min(1, travel / lead)
        const distance = stroke.to - stroke.start
        if (Math.abs(distance) < .00001 || t === stroke.to)
            return stroke.to
        const p = Math.max(0, Math.min(1, (t - stroke.start) / distance))
        // Round the onset of retraction without a second oscillation.
        const u = (stroke.to === 0 ? p * (.35 + .65 * p) : p) - 1
        const k = stroke.to === 1 ? 1.30 : 1.15
        const eased = 1 + (k + 1) * u * u * u + k * u * u
        return stroke.from + (stroke.to - stroke.from) * eased
    }
    function driveTo(target) {
        if (track.running && track.to === target && animate)
            return
        track.stop()
        const destination = target > 0 ? 1 : 0
        if (stroke.to !== destination)
            stroke = {start: Math.min(destination === 0 ? .84 : 1, travel / lead),
                      from: carriage, to: destination}
        if (!animate || target === travel) {
            travel = target
            return
        }
        track.from = travel
        track.to = target
        track.duration = Math.max(1, Math.round(Math.abs(target - travel) * (target < travel ? .80 : 1)))
        track.start()
    }
    NumberAnimation {
        id: track
        target: control
        property: "travel"
        easing.type: Easing.Linear
    }
    onKeyModeChanged: if (keyMode && extended) driveTo(endTime)
    property real phase: turn
    // Purely visual rotation: selection and scroll state are kept in turn.
    property real arrivalAngle: 0

    onExtendedChanged: {
        driveTo(extended ? endTime : 0)
        unwind.stop();
        arrival.stop();
        if (!animate) {
            arrivalAngle = 0;
        } else if (extended) {
            // Start the large sweep only from a properly stowed wheel.
            // A quick re-entry preserves its current angle instead of jumping.
            if (travel === 0)
                arrivalAngle = -92;
            arrival.start();
        } else {
            unwind.start();
        }
    }
    onAnimateChanged: if (!animate) {
        driveTo(extended ? endTime : 0)
        unwind.stop();
        arrival.stop();
        arrivalAngle = 0;
    }
    SequentialAnimation {
        id: arrival
        NumberAnimation {
            target: control
            property: "arrivalAngle"
            to: 8
            duration: 288
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: control
            property: "arrivalAngle"
            to: 0
            duration: 145
            easing.type: Easing.OutQuad
        }
    }
    NumberAnimation {
        id: unwind
        target: control
        property: "arrivalAngle"
        to: 0
        duration: 165
        easing.type: Easing.OutCubic
    }
    property var names: [qsTr("Создать"), qsTr("Библиотека"), qsTr("Настройки"), qsTr("Автор"), qsTr("Выход")]
    property var signs: ["+", "♥︎", "⚙︎", "♠︎", "↗︎"]
    property int roll: 0
    signal chosen(int n)
    signal reached(bool value)
    function wrap(n) {
        return ((n + 2.5) % 5 + 5) % 5 - 2.5;
    }
    function go(n, keyboard) {
        keyMode = keyboard;
        turn += n;
    }
    function confirm() {
        chosen(active);
    }
    function isButton(item) {
        for (let i = 0; i < 5; i++)
            if (buttons.itemAt(i) === item || item === handle)
                return true;
        return false;
    }
    function clickAt(n, keyboard) {
        keyMode = !!keyboard;
        if (n !== 4)
            turn += wrap(n - active);
        chosen(n);
    }
    Behavior on phase {
        enabled: control.animate
        NumberAnimation {
            duration: 330
            easing.type: Easing.OutCubic
        }
    }
    Timer {
        id: retract
        interval: 320
        onTriggered: if (!proximity.containsMouse)
            control.near = false
    }
    MouseArea {
        id: proximity
        objectName: "wheelProximity"
        x: 0
        y: control.height * .145
        width: control.extended ? control.overlayWidth : control.railWidth
        height: control.height * .70
        z: 7
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onContainsMouseChanged: {
            if (containsMouse) {
                retract.stop();
                control.near = true;
                control.driveTo(control.endTime)
            } else {
                // A brief pass over the handle must not reveal the little wheels
                // after the pointer has already left. Keep the existing grace period.
                if (control.extended && !control.keyMode && control.animate && control.travel < control.lead)
                    control.driveTo(control.lead)
                retract.restart();
            }
        }
        onWheel: w => {
            let delta = w.angleDelta.y || w.angleDelta.x || w.pixelDelta.y;
            control.roll += delta;
            if (Math.abs(control.roll) >= 80) {
                control.go(control.roll > 0 ? -1 : 1, false);
                control.roll = 0;
            }
            w.accepted = true;
        }
    }
    Item {
        id: stage
        width: 466
        height: 760
        y: (control.height - height) / 2
        scale: Math.min(control.width / width, control.height / height)
        x: (control.width - width) / 2 + (-282 + control.carriage * 247) * scale
        Image {
            x: -23
            y: 44
            width: 180
            height: 165
            source: ((typeof win !== "undefined" && win.night === true) ? "CardsNight.svg" : "Cards.svg")
            rotation: -9 + reach * 4
        }
        Item {
            id: rim
            objectName: "enamelRim"
            x: -213 + control.carriage * 56
            y: 92
            width: 540
            height: 540
            Image {
                anchors.fill: parent
                source: ((typeof win !== "undefined" && win.night === true) ? "DialNight.svg" : "Dial.svg")
                sourceSize.width: 600
                rotation: -(phase - 1) * 25 + reach * 6 + control.arrivalAngle
            }
            MouseArea {
                anchors.fill: parent
                enabled: control.reach > .12
                acceptedButtons: Qt.AllButtons
                containmentMask: QtObject {
                    function contains(point: point): bool {
                        const dx = point.x - rim.width / 2;
                        const dy = point.y - rim.height / 2;
                        return dx * dx + dy * dy <= Math.pow(rim.width / 2, 2);
                    }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 80
                height: 80
                radius: 40
                color: Night.color((typeof win !== "undefined" && win.night === true), "#801835", "surface")
                border.color: Night.color((typeof win !== "undefined" && win.night === true), "#f6ce90", "edge")
                border.width: 3
                Rectangle {
                    anchors.centerIn: parent
                    width: 68
                    height: 68
                    radius: 34
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#401d2f", "surface")
                    border.color: Night.color((typeof win !== "undefined" && win.night === true), "#efa99e", "edge")
                    border.width: 1
                }
                Note {
                    anchors.centerIn: parent
                    text: "♛"
                    color: Night.color((typeof win !== "undefined" && win.night === true), "#ffe6ac", "ink")
                    font.pixelSize: 40
                    font.family: Qt.platform.os === "windows" ? "Segoe UI Symbol" : "DejaVu Sans"
                }
            }
        }
        Image {
            x: 42 + reach * 8
            y: 514
            width: 345
            height: 213
            source: (win.night ? "PorcelainMenuNight.svg" : "Porcelain.svg")
            fillMode: Image.PreserveAspectFit
            rotation: 3 - reach * 5
        }
        Repeater {
            id: buttons
            model: 5
            delegate: AbstractButton {
                id: btn
                objectName: ["newProject", "toLibrary", "toSettings", "toAuthor", "toExit"][index]
                property real step: control.wrap(index - control.phase + .017 * control.arrivalAngle * control.reach)
                property real angle: step * Math.PI * 25 / 180
                property real weight: Math.max(0, 1 - Math.abs(step))
                property bool current: control.active === index
                property real lift: hovered ? 1 : 0
                Behavior on lift {
                    enabled: control.animate
                    NumberAnimation {
                        duration: 155
                        easing.type: Easing.OutQuad
                    }
                }
                property real squeeze: down ? .96 : 1
                Behavior on squeeze {
                    enabled: control.animate
                    NumberAnimation {
                        duration: 90
                        easing.type: Easing.OutCubic
                    }
                }
                width: 202 + 58 * weight
                height: 48 + 14 * weight
                // The visible tips belong to these very buttons. Compute their
                // rest positions in scene pixels to keep the handle unobstructed.
                readonly property real outerTip: Math.min(71 * stage.scale, control.railWidth - 72)
                readonly property real tip: outerTip - Math.abs(step) * Math.min(17 * stage.scale, (outerTip - 27) / 2)
                readonly property real stowed: stage.width / 2 + 282 + (tip - control.width / 2) / stage.scale - width
                readonly property real deployed: 124 + 170 * Math.cos(angle) + weight * 24 - width / 2
                x: stowed + control.carriage * (deployed - stowed) + lift * 5 * Math.max(0, Math.min(1, control.carriage))
                y: 362 + 209 * Math.sin(angle) - height / 2
                rotation: -2.8 * weight + step * 1.5 - 1.6 * lift
                scale: (1 + lift * .035) * squeeze
                z: weight * 2 + 1
                // Keep the outer labels opaque during the small arrival bounce.
                // Preserve the regular wrap fade when scrolling through sections.
                readonly property real fadeRate: control.phase === control.turn ? 2.85 : 2
                opacity: (.93 + .07 * reach) * Math.min(1, Math.max(0, (2.5 - Math.abs(step)) * fadeRate))
                enabled: reach > .16 || activeFocus
                hoverEnabled: true
                activeFocusOnTab: true
                onActiveFocusChanged: if (activeFocus && focusReason !== Qt.MouseFocusReason)
                    control.keyMode = true
                Keys.onReturnPressed: event => {
                    event.accepted = true;
                    if (!event.isAutoRepeat) control.clickAt(index, true);
                }
                Keys.onEnterPressed: event => {
                    event.accepted = true;
                    if (!event.isAutoRepeat) control.clickAt(index, true);
                }
                onClicked: control.clickAt(index, visualFocus)
                text: control.names[index]
                Accessible.name: text
                background: Item {
                    Rectangle {
                        y: 4
                        width: parent.width
                        height: parent.height
                        color: Night.color((typeof win !== "undefined" && win.night === true), "#792037", "surface")
                        radius: height / 2
                        opacity: .58
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#382030", "surface") : btn.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#ffe5dd", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fff7e9", "surface")
                        radius: height / 2
                        border.width: 2
                        border.color: btn.activeFocus && btn.focusReason !== Qt.MouseFocusReason ? Night.color((typeof win !== "undefined" && win.night === true), "#e9954a", "edge") : btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#ffe1ab", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#67233c", "edge")
                        Behavior on color {
                            enabled: control.animate && !win.themeChanging
                            ColorAnimation {
                                duration: 160
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 5
                            color: "transparent"
                            border.width: 1
                            border.color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#dba572", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#e4ae94", "edge")
                            radius: height / 2
                        }
                    }
                    Rectangle {
                        width: parent.height - 15
                        height: width
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        radius: width / 2
                        color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#c91e4b", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f6d9cf", "surface")
                        Note {
                            anchors.centerIn: parent
                            text: control.signs[index]
                            font.family: Qt.platform.os === "windows" ? "Segoe UI Symbol" : "DejaVu Sans"
                            font.pixelSize: btn.current ? 22 : 19
                            color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#fff1dc", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#8b2140", "ink")
                        }
                    }
                    Rectangle {
                        width: 7
                        height: 7
                        anchors.right: parent.right
                        anchors.rightMargin: 19
                        anchors.verticalCenter: parent.verticalCenter
                        rotation: 45
                        color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#f7c792", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#c48172", "surface")
                    }
                }
                contentItem: Note {
                    // Reveal lettering only once it fits inside the window.
                    objectName: "caption_" + btn.objectName
                    opacity: Math.min(1, Math.max(0, (control.carriage - .55) * 5))
                    text: btn.text
                    leftPadding: 15
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 16 + 4 * btn.weight
                    font.bold: true
                    color: btn.current ? Night.color((typeof win !== "undefined" && win.night === true), "#fffaf0", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#461f31", "ink")
                    Behavior on color {
                        enabled: control.animate && !win.themeChanging
                        ColorAnimation {
                            duration: 140
                        }
                    }
                }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }
    AbstractButton {
        id: handle
        objectName: "wheelHandle"
        x: Math.max(7, control.railWidth - width - 18)
        anchors.verticalCenter: parent.verticalCenter
        width: 46
        height: 46
        z: 8
        enabled: control.reach < .55 || activeFocus
        opacity: Math.max(0, 1 - control.reach * 1.8)
        text: "›"
        activeFocusOnTab: true
        Accessible.name: qsTr("Открыть меню")
        onActiveFocusChanged: if (activeFocus && focusReason !== Qt.MouseFocusReason)
            control.keyMode = true
        onClicked: {
            if (visualFocus)
                control.keyMode = true;
            else
                control.near = true;
        }
        background: Rectangle {
            radius: width / 2
            color: Night.color((typeof win !== "undefined" && win.night === true), "#5b1d37", "surface")
            border.width: 2
            border.color: Night.color((typeof win !== "undefined" && win.night === true), "#f6ca92", "edge")
        }
        contentItem: Note {
            text: handle.text
            color: Night.color((typeof win !== "undefined" && win.night === true), "#fff1dc", "ink")
            font.pixelSize: 34
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
        }
    }

}



