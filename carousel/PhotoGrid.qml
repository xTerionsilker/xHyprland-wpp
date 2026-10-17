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

    signal cellClicked(int idx)
    signal cellConfirmed(int idx)

    clip: true
    flow: GridView.FlowLeftToRight
    cellWidth: 248
    cellHeight: 200
    cacheBuffer: 800
    // Wheel and drag scroll the list (default Flickable behaviour). They do
    // NOT browse wallpapers: only the focused cell changes via currentIndex.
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
