import QtQuick
import QtQuick.Controls
import "NightPalette.js" as Night

// The editor has two surfaces: paper sidebars and a plum toolbar.
Button {
    id: b
    enum Kind { Paper, Minor, Header, Mode, Toggle, Primary, Import }
    property int kind: StudioButton.Paper
    property bool selected: false
    property bool lightStage: false
    readonly property bool toolbar: kind === StudioButton.Header || kind === StudioButton.Mode || kind === StudioButton.Toggle
    readonly property bool lightTab: selected && kind === StudioButton.Mode
    readonly property bool filled: selected && !toolbar || kind === StudioButton.Primary
    readonly property bool minor: kind === StudioButton.Minor

    implicitHeight: 35
    implicitWidth: Math.max(34, label.implicitWidth + (minor ? 10 : 24) + leftPadding + rightPadding)
    padding: 0
    leftPadding: kind === StudioButton.Toggle ? 16 : 0
    hoverEnabled: true
    background: Rectangle {
        radius: 6
        color: {
            if (b.lightStage && b.toolbar) {
                if (!b.enabled) return "#f0e2e0"
                if (b.down) return "#e7b6c4"
                if (b.hovered) return "#fff8f1"
                if (b.selected) return "#f2cbd5"
                return b.kind === StudioButton.Mode ? "#fff6ee" : "#f8ebe8"
            }
            if (!b.enabled) return b.toolbar ? Night.color((typeof win !== "undefined" && win.night === true), "#3c303b", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#f3eae5", "surface")
            if (b.kind === StudioButton.Primary) return b.down ? Night.color((typeof win !== "undefined" && win.night === true), "#951538", "surface") : b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#d12552", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#c41d4d", "surface")
            if (b.lightTab) return b.down ? Night.color((typeof win !== "undefined" && win.night === true), "#f4bdc8", "surface") : b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#fff6ed", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#ffdee1", "surface")
            if (b.toolbar) return b.down ? Night.color((typeof win !== "undefined" && win.night === true), "#775268", "surface") : b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#603e52", "surface") :
                                  b.selected ? Night.color((typeof win !== "undefined" && win.night === true), "#563344", "surface") : b.kind === StudioButton.Mode ? Night.color((typeof win !== "undefined" && win.night === true), "#42323f", "surface") : "transparent"
            if (b.selected && typeof win !== "undefined" && win.night === true) return b.down ? "#463b57" : b.hovered ? "#655278" : "#574767"
            if (b.selected) return b.down ? Night.color((typeof win !== "undefined" && win.night === true), "#54132a", "surface") : b.hovered ? Night.color((typeof win !== "undefined" && win.night === true), "#a1274a", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#81213f", "surface")
            if (b.down) return Night.color((typeof win !== "undefined" && win.night === true), "#efc2cc", "surface")
            if (b.hovered) return Night.color((typeof win !== "undefined" && win.night === true), "#ffdee2", "surface")
            if (b.kind === StudioButton.Import) return Night.color((typeof win !== "undefined" && win.night === true), "#fbe0df", "surface")
            return b.minor ? Night.color((typeof win !== "undefined" && win.night === true), "#f7e8e4", "surface") : Night.color((typeof win !== "undefined" && win.night === true), "#fffcf6", "surface")
        }
        border.color: {
            if (b.lightStage && b.toolbar)
                return !b.enabled ? "transparent" : b.hovered || b.selected ? "#ad6b81" : "#dcbec2"
            if (!b.enabled || b.filled || b.lightTab) return "transparent"
            if (b.toolbar) return b.hovered || b.selected ? Night.color((typeof win !== "undefined" && win.night === true), "#e5b8ae", "edge") : b.kind === StudioButton.Mode ? "transparent" : Night.color((typeof win !== "undefined" && win.night === true), "#866575", "edge")
            if (b.hovered) return Night.color((typeof win !== "undefined" && win.night === true), "#b75a70", "edge")
            return b.minor ? "transparent" : b.kind === StudioButton.Import ? Night.color((typeof win !== "undefined" && win.night === true), "#cf8b94", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#e4c7c2", "edge")
        }
        Rectangle {
            visible: b.visualFocus
            anchors.fill: parent
            anchors.margins: 2
            radius: 4
            color: "transparent"
            border.width: 2
            border.color: !b.lightStage && (b.filled || (b.toolbar && !b.lightTab)) ? Night.color((typeof win !== "undefined" && win.night === true), "#ffdb97", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#a31545", "edge")
        }
        Rectangle {
            visible: b.kind === StudioButton.Toggle
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: b.lightStage && b.selected && b.enabled ? "#9e3c5a" : b.selected && b.enabled ? Night.color((typeof win !== "undefined" && win.night === true), "#ffd397", "surface") : "transparent"
            border.color: b.lightStage ? (b.selected && b.enabled ? "#9e3c5a" : "#b98e99") : !b.enabled ? Night.color((typeof win !== "undefined" && win.night === true), "#87717d", "edge") : b.selected ? Night.color((typeof win !== "undefined" && win.night === true), "#ffd397", "edge") : Night.color((typeof win !== "undefined" && win.night === true), "#c3a3af", "edge")
        }
    }
    contentItem: Text {
        id: label
        text: b.text
        textFormat: Text.PlainText
        font.pixelSize: b.minor ? 12 : b.kind === StudioButton.Header && b.text.length === 1 ? 17 : 13
        font.weight: b.kind === StudioButton.Primary || b.kind === StudioButton.Mode ? Font.Bold : Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: b.lightStage && b.toolbar ? (b.enabled ? "#653148" : "#94757e") : !b.enabled ? (b.toolbar ? Night.color((typeof win !== "undefined" && win.night === true), "#ae9aa6", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#947e80", "ink")) :
               b.filled || (b.toolbar && !b.lightTab) ? Night.color((typeof win !== "undefined" && win.night === true), "#fff9ef", "ink") :
               b.lightTab || b.kind === StudioButton.Import ? Night.color((typeof win !== "undefined" && win.night === true), "#761435", "ink") : Night.color((typeof win !== "undefined" && win.night === true), "#512539", "ink")
        elide: Text.ElideRight
    }
}
