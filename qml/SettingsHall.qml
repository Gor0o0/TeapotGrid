import QtQuick
import "NightPalette.js" as Night

Item {
    id: hall
    required property int activeSection
    required property bool motionAllowed
    clip: true
    Image {
        objectName: "settingsHallBackground"
        anchors.fill: parent
        source: hall.visible ? ((typeof win !== "undefined" && win.night === true) ? "LookingGlassHallNight.svg" : "LookingGlassHall.svg") : ""
        fillMode: Image.Stretch
        opacity: win.night ? .43 : .21
    }
    // Dissolve the left side into the paper backing without masking the door.
    Rectangle {
        objectName: "settingsHallFade"
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.00; color: Night.color((typeof win !== "undefined" && win.night === true), "#f0fff9f1", "surface") }
            GradientStop { position: 0.13; color: Night.color((typeof win !== "undefined" && win.night === true), "#ccfff9f1", "surface") }
            GradientStop { position: 0.29; color: Night.color((typeof win !== "undefined" && win.night === true), "#82fff9f1", "surface") }
            GradientStop { position: 0.44; color: Night.color((typeof win !== "undefined" && win.night === true), "#29fff9f1", "surface") }
            GradientStop { position: 0.58; color: Night.color((typeof win !== "undefined" && win.night === true), "#00fff9f1", "surface") }
            GradientStop { position: 1.00; color: Night.color((typeof win !== "undefined" && win.night === true), "#00fff9f1", "surface") }
        }
    }
    SettingsSetPiece {
        objectName: "settingsHallDoor"
        opacity: win.night ? .60 : .33
        concept: 1
        roomMode: true
        hoveredSection: hall.activeSection
        motionAllowed: hall.motionAllowed && hall.visible
        cacheBytes: 0
        cacheLabel: ""
        width: Math.min(hall.width*.43, hall.height*.69, 445)
        x: hall.width*.759-width/2
        y: hall.height*.817-height*.823
    }
}
