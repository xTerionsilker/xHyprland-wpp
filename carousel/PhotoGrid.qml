import QtQuick

// xHyprland-wpp — gallery grid: uniform thumbnails, keyboard + mouse.
// The root IS the GridView, so the owner drives model/currentIndex and the
// moveCurrentIndex* methods directly. Clicks go out through cellClicked;
// double-click / right-click through cellConfirmed. isCurrentFn(path)
// reports whether a path is the applied wallpaper (red NOW ring).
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
