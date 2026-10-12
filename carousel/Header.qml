import QtQuick

// xHyprland-wpp — header: glass segmented group tabs (Photos / Videos /
// GIFs) with per-group totals. Emits groupSelected(idx) on click.
// Wordmark, counter and progress were removed; counts live on the tabs.
Item {
    id: headerRoot

    property int groupIndex: 0
    property var groupNames: ["Photos", "Videos", "GIFs"]
    property var groupCounts: [0, 0, 0]
    property real enterBg: 1
    property int enterRise: 0

    signal groupSelected(int idx)

    z: 10
    anchors.top: parent.top
    anchors.topMargin: 28 + headerRoot.enterRise
    anchors.horizontalCenter: parent.horizontalCenter
    width: tabBox.width
    height: tabBox.height
    opacity: headerRoot.enterBg

    // Glass pill: dark purple translucent + lavender hairline + top sheen.
    Rectangle {
        id: tabBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: tabRow.implicitWidth + 10
        height: 42
        radius: 21
        color: "#9912002e"
        border.width: 1
        border.color: "#55c084fc"
        // Top specular sheen (iOS glass).
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "#26ffffff"
                }
                GradientStop {
                    position: 0.45
                    color: "#00ffffff"
                }
                GradientStop {
                    position: 1.0
                    color: "#1aa855f7"
                }
            }
        }
        Row {
            id: tabRow
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: 3
                delegate: Rectangle {
                    width: tabText.implicitWidth + 28
                    height: 32
                    radius: 16
                    color: "transparent"
                    border.width: index === headerRoot.groupIndex ? 0 : 1
                    border.color: "#22c084fc"
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        visible: index === headerRoot.groupIndex
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0.0
                                color: "#d8b4fe"
                            }
                            GradientStop {
                                position: 1.0
                                color: "#a855f7"
                            }
                        }
                    }
                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: headerRoot.groupNames[index].toUpperCase() + "  " + headerRoot.groupCounts[index]
                        color: index === headerRoot.groupIndex ? "#0a0014" : "#e9d5ff"
                        opacity: index === headerRoot.groupIndex ? 1.0 : 0.75
                        font.family: "MesloLGLDZ Nerd Font Mono"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: headerRoot.groupSelected(index)
                    }
                }
            }
        }
    }
}
