import QtQuick
import QtQuick.Controls
import QtTest

Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
    }

    function makeCupData() {
        // category settings as in a real track file (2026)
        var t = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3};
        t.name = "A-RAL1";
        t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": 0, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                   "computed_angle": 90, "computed_distance": 0},
                  {"tid": 2, "pid": 2, "type": "line", "flags": 1, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                   "computed_angle": 90, "computed_distance": 5000}];
        t.poly = [];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                       {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1}],
            "poly": [],
            "tracks": [t]
        };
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

    function findMenuItem(table, text) {
        for (var i = 0; i < table.data.length; i++) {
            var menu = table.data[i];
            if (!(menu instanceof Menu)) {
                continue;
            }
            for (var j = 0; j < menu.count; j++) {
                var menuItem = menu.itemAt(j);
                if (menuItem && menuItem.text === text) {
                    return menuItem;
                }
            }
        }
        return null;
    }

    TestCase {
        name: "TracksCurrentRow"
        when: windowShown

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
        }

        // The context menu shows the flags of the clicked row, also right after a click on another row.
        function test_menuShowsFlagsOfClickedRow() {
            tracksList.cupData = makeCupData();
            var table = findGateTable(tracksList);
            verify(table !== null, "gate table not found");
            var turnPoint = findMenuItem(table, qsTrId("point-detail-turn-point-checkbox"));
            verify(turnPoint !== null, "turn point menu item not found");

            // header 30 px, rows 30 px high
            waitForRendering(table);
            mouseClick(table, 25, 45);
            compare(table.currentRow, 0);
            verify(!turnPoint.checked, "row 1 has no turn point");

            mouseClick(table, 25, 75);
            compare(table.currentRow, 1);
            verify(turnPoint.checked, "row 2 is a turn point");
        }

        function test_menuShowsFlagsOfRightClickedRow() {
            tracksList.cupData = makeCupData();
            var table = findGateTable(tracksList);
            var turnPoint = findMenuItem(table, qsTrId("point-detail-turn-point-checkbox"));

            waitForRendering(table);
            mouseClick(table, 25, 45);
            verify(!turnPoint.checked, "row 1 has no turn point");

            mouseClick(table, 25, 75, Qt.RightButton);
            compare(table.currentRow, 1);
            verify(turnPoint.checked, "row 2 is a turn point");
            keyClick(Qt.Key_Escape);
        }
    }
}
