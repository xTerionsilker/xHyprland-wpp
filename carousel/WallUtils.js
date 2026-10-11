.pragma library

// xHyprland-wpp — pure path/string helpers for the carousel.
// Stateless: safe as a .pragma library, callable from any component.

function baseName(p) {
    var i = p.lastIndexOf("/");
    return i >= 0 ? p.slice(i + 1) : p;
}

function nameNoExt(p) {
    var b = baseName(p);
    var d = b.lastIndexOf(".");
    return d > 0 ? b.slice(0, d) : b;
}

function extOf(p) {
    var b = baseName(p);
    var d = b.lastIndexOf(".");
    return d > 0 ? b.slice(d + 1).toUpperCase() : "";
}

function extLower(p) {
    var b = baseName(p);
    var d = b.lastIndexOf(".");
    return d > 0 ? b.slice(d + 1).toLowerCase() : "";
}

function isVideoExt(e) {
    return e === "mp4" || e === "mkv" || e === "webm" || e === "mov" || e === "avi" || e === "m4v" || e === "flv" || e === "ogv";
}

function pad2(n) {
    return (n < 10 ? "0" : "") + n;
}
