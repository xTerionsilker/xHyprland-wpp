import QtQuick
import QtQuick.Effects

// xHyprland-wpp — live backdrop: blurred current wallpaper (or a video's
// first-frame thumbnail) + faint drifting grays + vignette, framed by
// viewfinder corners. Emits cancelled() on click, stepped(delta)
// on wheel (delta +1 = next, -1 = prev).
Item {
    id: backdropRoot

    property string currentFile: ""
    property string currentPreview: ""
    property real enterBg: 1
    property int rootW: 1920
    property int rootH: 1080

    signal cancelled()
    signal stepped(int delta)

    // Videos have no decodable frame here — show the first-frame thumbnail
    // when one was provided, otherwise the still path directly.
    property string displayFile: currentPreview !== "" ? currentPreview : currentFile

    Rectangle {
        anchors.fill: parent
        color: "#0a0014"
    }

    // Current wallpaper, blurred + darkened, slow Ken Burns drift.
    Image {
        id: backdropSrc
        anchors.fill: parent
        source: backdropRoot.displayFile === "" ? "" : "file://" + backdropRoot.displayFile
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        SequentialAnimation on scale {
            loops: Animation.Infinite
            NumberAnimation {
                from: 1.0
                to: 1.09
                duration: 26000
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                from: 1.09
                to: 1.0
                duration: 26000
                easing.type: Easing.InOutSine
            }
        }
    }
    MultiEffect {
        id: backdropFx
        source: backdropSrc
        anchors.fill: parent
        anchors.margins: -70
        autoPaddingEnabled: true
        blurEnabled: true
        blurMax: 64
        blur: 0.62
        brightness: 0.02
        saturation: 0.35
        opacity: backdropRoot.enterBg
    }

    // Purple orbs: soft drifting discs over the blur, kept faint.
    Item {
        id: orbLayer
        anchors.fill: parent
        opacity: 0.3 * backdropRoot.enterBg
        Item {
            id: orbA
            width: 560
            height: 560
            y: Math.round(backdropRoot.rootH * 0.08)
            Rectangle {
                anchors.centerIn: parent
                width: 560
                height: 560
                radius: 280
                color: "#4c1d95"
                opacity: 0.22
            }
            Rectangle {
                anchors.centerIn: parent
                width: 380
                height: 380
                radius: 190
                color: "#7e22ce"
                opacity: 0.15
            }
            Rectangle {
                anchors.centerIn: parent
                width: 210
                height: 210
                radius: 105
                color: "#c084fc"
                opacity: 0.12
            }
            SequentialAnimation on x {
                loops: Animation.Infinite
                NumberAnimation {
                    from: -160
                    to: 240
                    duration: 21000
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    from: 240
                    to: -160
                    duration: 21000
                    easing.type: Easing.InOutSine
                }
            }
        }
        Item {
            id: orbB
            width: 620
            height: 620
            y: Math.round(backdropRoot.rootH * 0.52)
            Rectangle {
                anchors.centerIn: parent
                width: 620
                height: 620
                radius: 310
                color: "#1e0a33"
                opacity: 0.24
            }
            Rectangle {
                anchors.centerIn: parent
                width: 420
                height: 420
                radius: 210
                color: "#4c1d95"
                opacity: 0.15
            }
            Rectangle {
                anchors.centerIn: parent
                width: 230
                height: 230
                radius: 115
                color: "#a855f7"
                opacity: 0.11
            }
            SequentialAnimation on x {
                loops: Animation.Infinite
                NumberAnimation {
                    from: backdropRoot.rootW - 380
                    to: backdropRoot.rootW - 780
                    duration: 26000
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    from: backdropRoot.rootW - 780
                    to: backdropRoot.rootW - 380
                    duration: 26000
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    // Dim + top/bottom vignette so cards and text always read well.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.55 * backdropRoot.enterBg
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.round(backdropRoot.rootH * 0.32)
        opacity: backdropRoot.enterBg
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#e6000000"
            }
            GradientStop {
                position: 1.0
                color: "#00000000"
            }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.round(backdropRoot.rootH * 0.42)
        opacity: backdropRoot.enterBg
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#00000000"
            }
            GradientStop {
                position: 1.0
                color: "#e6000000"
            }
        }
    }

    // Viewfinder frame: hairline inset border + L-bracket corners.
    Item {
        id: frame
        anchors.fill: parent
        opacity: backdropRoot.enterBg
        property int gap: 30
        property int len: 30
        property color mark: "#8ce9d5ff"
        Rectangle {
            anchors.fill: parent
            anchors.margins: 16
            color: "transparent"
            border.width: 1
            border.color: "#33c084fc"
            radius: 14
        }
        Rectangle {
            x: frame.gap
            y: frame.gap
            width: frame.len
            height: 2
            color: frame.mark
        }
        Rectangle {
            x: frame.gap
            y: frame.gap
            width: 2
            height: frame.len
            color: frame.mark
        }
        Rectangle {
            x: frame.gap
            y: parent.height - frame.gap - 2
            width: frame.len
            height: 2
            color: frame.mark
        }
        Rectangle {
            x: frame.gap
            y: parent.height - frame.gap - frame.len
            width: 2
            height: frame.len
            color: frame.mark
        }
        Rectangle {
            x: parent.width - frame.gap - frame.len
            y: frame.gap
            width: frame.len
            height: 2
            color: frame.mark
        }
        Rectangle {
            x: parent.width - frame.gap - 2
            y: frame.gap
            width: 2
            height: frame.len
            color: frame.mark
        }
        Rectangle {
            x: parent.width - frame.gap - frame.len
            y: parent.height - frame.gap - 2
            width: frame.len
            height: 2
            color: frame.mark
        }
        Rectangle {
            x: parent.width - frame.gap - 2
            y: parent.height - frame.gap - frame.len
            width: 2
            height: frame.len
            color: frame.mark
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: backdropRoot.cancelled()
        onWheel: function (wheel) {
            if (wheel.angleDelta.y === 0)
                return;
            backdropRoot.stepped(wheel.angleDelta.y > 0 ? -1 : 1);
        }
    }
}
