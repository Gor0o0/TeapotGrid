import QtQuick
import QtQuick.Controls

// The editor has two surfaces: paper sidebars and a plum toolbar.
Button {
    id: b
    enum Kind { Paper, Minor, Header, Mode, Toggle, Primary, Import }
    property int kind: StudioButton.Paper
    property bool selected: false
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
            if (!b.enabled) return b.toolbar ? "#3c303b" : "#f3eae5"
            if (b.kind === StudioButton.Primary) return b.down ? "#951538" : b.hovered ? "#d12552" : "#c41d4d"
            if (b.lightTab) return b.down ? "#f4bdc8" : b.hovered ? "#fff6ed" : "#ffdee1"
            if (b.toolbar) return b.down ? "#775268" : b.hovered ? "#603e52" :
                                  b.selected ? "#563344" : b.kind === StudioButton.Mode ? "#42323f" : "transparent"
            if (b.selected) return b.down ? "#54132a" : b.hovered ? "#a1274a" : "#81213f"
            if (b.down) return "#efc2cc"
            if (b.hovered) return "#ffdee2"
            if (b.kind === StudioButton.Import) return "#fbe0df"
            return b.minor ? "#f7e8e4" : "#fffcf6"
        }
        border.color: {
            if (!b.enabled || b.filled || b.lightTab) return "transparent"
            if (b.toolbar) return b.hovered || b.selected ? "#e5b8ae" : b.kind === StudioButton.Mode ? "transparent" : "#866575"
            if (b.hovered) return "#b75a70"
            return b.minor ? "transparent" : b.kind === StudioButton.Import ? "#cf8b94" : "#e4c7c2"
        }
        Rectangle {
            visible: b.visualFocus
            anchors.fill: parent
            anchors.margins: 2
            radius: 4
            color: "transparent"
            border.width: 2
            border.color: b.filled || (b.toolbar && !b.lightTab) ? "#ffdb97" : "#a31545"
        }
        Rectangle {
            visible: b.kind === StudioButton.Toggle
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: b.selected && b.enabled ? "#ffd397" : "transparent"
            border.color: !b.enabled ? "#87717d" : b.selected ? "#ffd397" : "#c3a3af"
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
        color: !b.enabled ? (b.toolbar ? "#ae9aa6" : "#947e80") :
               b.filled || (b.toolbar && !b.lightTab) ? "#fff9ef" :
               b.lightTab || b.kind === StudioButton.Import ? "#761435" : "#512539"
        elide: Text.ElideRight
    }
}
