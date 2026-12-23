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
                  {"tid": 2, "pid": 2, "type": "line", "flags": 0, "distance": -1, "addTime": 0, "angle": -1,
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
        name: "TracksSelection"
        when: windowShown

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
        }

        // After a click on a gate, Up and Down select the previous or the next gate.
        function test_arrowKeys() {
            tracksList.cupData = makeCupData();
            var table = findGateTable(tracksList);
            waitForRendering(table);
            mouseClick(table, 25, 45);
            compare(table.currentRow, 0);
            keyClick(Qt.Key_Down);
            compare(table.currentRow, 1);
            compare(table.selection.items, [1]);
            keyClick(Qt.Key_Up);
            compare(table.selection.items, [0]);
        }

        // Turn point on with the context menu: the menu must still let the user turn it off.
        function test_flagCanBeTurnedOffAgain() {
            tracksList.cupData = makeCupData();
            var table = findGateTable(tracksList);
            verify(table !== null, "gate table not found");
            var turnPoint = findMenuItem(table, qsTrId("point-detail-turn-point-checkbox"));
            verify(turnPoint !== null, "turn point menu item not found");

            // header 30 px, first row below it
            waitForRendering(table);
            mouseClick(table, 25, 45);
            compare(table.currentRow, 0);
            compare(table.selection.items, [0]);

            table.switchFlag(0);
            verify(turnPoint.checked);
            verify(turnPoint.enabled, "turn point is set on the only selected row, the menu item must be enabled");
        }
    }
}
