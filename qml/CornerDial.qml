import QtQuick

// An enamel wheel with a fixed axle and a gold index on the rotating rim.
// No pointer handlers, tab stops or independent animation.
Image {
    id: disc
    source: "Dial.svg"
    sourceSize: Qt.size(196, 196)
    height: width
    smooth: true
    Accessible.ignored: true

    Rectangle {
        anchors.centerIn: parent
        width: disc.width * .30
        height: width
        radius: width / 2
        color: "#451b31"
        border.width: 1.5
        border.color: "#f9cf91"
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * .44
            height: width
            radius: width / 2
            color: "#ffdf9d"
            border.color: "#af673f"
        }
    }
    Rectangle {
        x: (disc.width - width) / 2
        y: disc.height * .13
        width: disc.width * .095
        height: width
        rotation: 45
        color: "#ffebb1"
        border.color: "#812e41"
        border.width: 1
    }
    Rectangle {
        x: (disc.width - width) / 2
        y: disc.height * .23
        width: 1.6
        height: disc.height * .12
        color: "#f7c989"
    }
}
