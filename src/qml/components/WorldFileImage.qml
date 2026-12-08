import QtQuick
import "../geom.js" as G

// A map image placed by its world file (UTM). The image is cut into pieces of about 256 px. Each piece is placed
// by its three corners with an affine transform: on a 60 km map the error is under 4 m, a quarter of an image pixel.
// Pieces overlap by one pixel, so no gap shows between them.
Item {
    id: worldFileImage;

    property variant param
    property double zone
    property bool northHemi
    property url source

    // [{x, y, w, h, tl, tr, bl}]: a piece of the image in pixels and its corners as [lat, lon]
    property variant pieces: []

    readonly property int pieceSize: 256

    Image {
        id: sizeProbe
        visible: false
        source: (String(worldFileImage.source) === "") ? "" : "image://worldfile/all/"
                + encodeURIComponent(String(worldFileImage.source))
        onStatusChanged: {
            if (status === Image.Ready) {
                worldFileImage.computeCoords(implicitWidth, implicitHeight)
                source = "";
            }
        }
    }

    function cornerLatLon(px, py) {
        // the world file gives the centre of the top left pixel
        var utmX = param[4] - (0.5 * param[0]) + (px * param[0]);
        var utmY = param[5] - (0.5 * param[3]) + (py * param[3]);
        return G.rad2degPair(G.utmXYToLatLon(utmX, utmY, zone, !northHemi));
    }

    function computeCoords(ssWidth, ssHeight) {
        var columns = Math.ceil(ssWidth / pieceSize);
        var rows = Math.ceil(ssHeight / pieceSize);
        var w = Math.ceil(ssWidth / columns);
        var h = Math.ceil(ssHeight / rows);
        var result = [];
        for (var row = 0; row < rows; row++) {
            for (var column = 0; column < columns; column++) {
                var x = column * w;
                var y = row * h;
                var pw = Math.min(w + 1, ssWidth - x);
                var ph = Math.min(h + 1, ssHeight - y);
                result.push({
                    "x": x,
                    "y": y,
                    "w": pw,
                    "h": ph,
                    "tl": cornerLatLon(x, y),
                    "tr": cornerLatLon(x + pw, y),
                    "bl": cornerLatLon(x, y + ph),
                });
            }
        }
        pieces = result;

        wfcoords = [cornerLatLon(0, 0), cornerLatLon(ssWidth, 0), cornerLatLon(0, ssHeight), cornerLatLon(ssWidth, ssHeight)];
        canvas.requestPaint();
    }

    Repeater {
        model: worldFileImage.pieces
        delegate: Image {
            required property var modelData
            // decoded once by WorldFileImageProvider, not once per piece
            source: (String(worldFileImage.source) === "") ? "" : "image://worldfile/"
                    + [modelData.x, modelData.y, modelData.w, modelData.h].join(",") + "/"
                    + encodeURIComponent(String(worldFileImage.source))
            width: modelData.w
            height: modelData.h
            smooth: true
            property var tl: getMappointFromCoord(modelData.tl[0], modelData.tl[1])
            property var tr: getMappointFromCoord(modelData.tr[0], modelData.tr[1])
            property var bl: getMappointFromCoord(modelData.bl[0], modelData.bl[1])
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(
                            (tr[0] - tl[0]) / width, (bl[0] - tl[0]) / height, 0, map.x + tl[0],
                            (tr[1] - tl[1]) / width, (bl[1] - tl[1]) / height, 0, map.y + tl[1],
                            0, 0, 1, 0,
                            0, 0, 0, 1)
            }
        }
    }
}
