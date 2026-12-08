import QtQuick
import QtTest
import "components"

// WorldFileImage reads these from PinchMap.
Item {
    id: root
    property var wfcoords
    function getMappointFromCoord(lat, lon) {
        return [lon, lat];
    }
    Item {
        id: map
    }
    Item {
        id: canvas
        function requestPaint() {
        }
    }

    WorldFileImage {
        id: wfi
        // rokycan.Rokycany 2013_300DPI.gfw, a 3508 x 2480 px map, UTM zone 33 north
        param: [16.933333333333, 0, 0, -16.933333333333, 345230.4667, 5526814.5330]
        zone: 33
        northHemi: true
    }

    TestCase {
        name: "WorldFileImage"

        // Reference values: an independent inverse transverse mercator (Snyder), tmp/laa/gfw/affine_err.py.
        function compareLatLon(actual, lat, lon) {
            fuzzyCompare(actual[0], lat, 0.00001);
            fuzzyCompare(actual[1], lon, 0.00001);
        }

        function test_pieces() {
            wfi.computeCoords(3508, 2480);
            var pieces = wfi.pieces;
            compare(pieces.length, 14 * 10);

            // the outer corner of the top left pixel, not its centre
            compareLatLon(pieces[0].tl, 49.873785778826495, 12.84586779533503);
            compareLatLon(root.wfcoords[3], 49.508576746665625, 13.682543374792896);

            var last = pieces[pieces.length - 1];
            compare(last.x + last.w, 3508);
            compare(last.y + last.h, 2480);
            compareLatLon(last.tl, 49.54567250540337, 13.624194077175567);

            // neighbours overlap by one pixel, so no gap shows
            compare(pieces[0].x + pieces[0].w, pieces[1].x + 1);
            compare(pieces[0].y + pieces[0].h, pieces[14].y + 1);
        }
    }
}
