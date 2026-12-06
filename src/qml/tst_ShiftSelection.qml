import QtQuick
import QtTest

Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    PointsList {
        id: pointsList
        anchors.fill: parent
        visible: false
    }

    PolygonList {
        id: polygonList
        anchors.fill: parent
        visible: false
    }

    TracksList {
        id: tracksList
        anchors.fill: parent
        visible: false
    }

    function makePoints() {
        var points = [];
        for (var i = 0; i < 6; i++) {
            points.push({"pid": i + 1, "name": "TP" + (i + 1), "lat": 49.0 + i / 10, "lon": 16.0 + i / 10});
        }
        return points;
    }

    function makeCupData() {
        var conn = [];
        for (var i = 0; i < 6; i++) {
            conn.push({"tid": i + 1, "pid": i + 1, "type": "line", "flags": 0, "distance": -1, "addTime": 0,
                       "angle": -1, "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                       "computed_angle": 90, "computed_distance": 1000});
        }
        var t = {"name": "A-RAL1", "tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50,
                 "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60,
                 "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100,
                 "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200,
                 "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225,
                 "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3,
                 "conn": conn, "poly": []};
        return {"points": makePoints(), "poly": [], "tracks": [t]};
    }

    function findGateTable(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (typeof child.switchFlag === "function") {
                return child;
            }
            var found = findGateTable(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function sorted(items) {
        return items.slice().sort(function(a, b) { return a - b; });
    }

    TestCase {
        name: "ShiftSelection"
        when: windowShown

        function cleanup() {
            pointsList.visible = false;
            polygonList.visible = false;
            tracksList.visible = false;
        }

        // header 30 px, rows 30 px: the middle of row r is at 45 + 30 * r
        function test_points() {
            pointsList.visible = true;
            pointsList.points = makePoints();
            waitForRendering(pointsList);
            mouseClick(pointsList, 25, 45 + 30 * 1);
            mouseClick(pointsList, 25, 45 + 30 * 4, Qt.LeftButton, Qt.ShiftModifier);
            compare(sorted(pointsList.selection.items), [1, 2, 3, 4]);
            compare(pointsList.currentRow, 1);

            // upwards from the same row
            mouseClick(pointsList, 25, 45 + 30 * 0, Qt.LeftButton, Qt.ShiftModifier);
            compare(sorted(pointsList.selection.items), [0, 1]);
        }

        function test_polygons() {
            polygonList.visible = true;
            var polygons = [];
            for (var i = 0; i < 6; i++) {
                polygons.push({"cid": i + 1, "name": "P" + (i + 1), "color": "FF0000",
                               "points": [{"lat": 49.0, "lon": 16.0}], "closed": false});
            }
            polygonList.polygons = polygons;
            waitForRendering(polygonList);
            mouseClick(polygonList, 25, 45 + 30 * 1);
            mouseClick(polygonList, 25, 45 + 30 * 4, Qt.LeftButton, Qt.ShiftModifier);
            compare(sorted(polygonList.selection.items), [1, 2, 3, 4]);
        }

        function test_gateTable() {
            tracksList.visible = true;
            tracksList.cupData = makeCupData();
            var table = findGateTable(tracksList);
            verify(table !== null, "gate table not found");
            waitForRendering(table);
            mouseClick(table, 25, 45 + 30 * 1);
            mouseClick(table, 25, 45 + 30 * 4, Qt.LeftButton, Qt.ShiftModifier);
            compare(sorted(table.selection.items), [1, 2, 3, 4]);
            compare(table.currentRow, 1);
        }
    }
}
