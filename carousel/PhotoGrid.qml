import QtQuick

// xHyprland-wpp — gallery grid: uniform thumbnails, keyboard + mouse.
// The root IS the GridView, so the owner drives model/currentIndex and the
// moveCurrentIndex* methods directly. Clicks go out through cellClicked;
// double left click through cellConfirmed. isCurrentFn(path) reports
// whether a path is the applied wallpaper (red NOW ring).
// Wheel/drag only scroll the list — they never browse wallpapers; the old
// backdrop wheel-step is gone. No right-click anywhere.
GridView {
    id: gridRoot

    property var isCurrentFn: null

    // Wheel scrolling speed: one mouse notch (~120 angle units) moves this
    // many pixels; touchpads send pixelDelta instead and are scaled by
    // wheelPixelScale. Defaults are much faster than Flickable's own step.
    property int wheelStepPx: 400
    property real wheelPixelScale: 3.0

    signal cellClicked(int idx)
    signal cellConfirmed(int idx)

    clip: true
    flow: GridView.FlowLeftToRight
    cellWidth: 248
    cellHeight: 200
    cacheBuffer: 800
    // Drag still flicks natively. Wheel events are handled explicitly below
    // so a single notch scrolls further; they do NOT browse wallpapers:
    // only the focused cell changes via currentIndex.
    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            var maxY = Math.max(0, gridRoot.contentHeight - gridRoot.height);
            var dy = event.pixelDelta.y;
            if (dy !== 0)
                dy *= gridRoot.wheelPixelScale;
            else
                dy = (event.angleDelta.y / 120) * gridRoot.wheelStepPx;
            gridRoot.contentY = Math.max(0, Math.min(maxY, gridRoot.contentY - dy));
            event.accepted = true;
        }
    }
    delegate: PhotoCell {
        filePath: modelData.filePath
        isCurrentWallpaper: gridRoot.isCurrentFn !== null && gridRoot.isCurrentFn(modelData.filePath)
        onClicked: (idx) => {
            gridRoot.currentIndex = idx;
            gridRoot.cellClicked(idx);
        }
        onConfirmed: (idx) => {
            gridRoot.currentIndex = idx;
            gridRoot.cellConfirmed(idx);
        }
    }
}
