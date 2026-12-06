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
        var t = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50,
                 "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30,
                 "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100,
                 "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600",
                 "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3};
        t.name = "A-RAL1";
        t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": 0, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                   "computed_angle": 90, "computed_distance": 0}];
        t.poly = [];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
            "poly": [{"cid": 1, "name": "Area", "color": "FF0000", "points": [], "closed": true}],
            "tracks": [t]
        };
    }

    // the menu of the category polygons table, found by its "Add polygon" item
    function findPolygonMenu(item) {
        for (var i = 0; i < item.data.length; i++) {
            var child = item.data[i];
            if ((child instanceof Menu) && (child.count > 0)
                    && (child.itemAt(0).text === qsTrId("tracks-list-polygons-table-add"))) {
                return {"table": item, "menu": child};
            }
        }
        for (var j = 0; j < item.children.length; j++) {
            var found = findPolygonMenu(item.children[j]);
            if (found) {
                return found;
            }
        }
        return null;
    }

    TestCase {
        name: "TracksPolygonMenu"
        when: windowShown

        // A category without polygons: a right click in the empty table must open the menu with "Add polygon".
        function test_rightClickOnEmptyTableOpensMenu() {
            tracksList.cupData = makeCupData();
            var found = findPolygonMenu(tracksList);
            verify(found !== null, "polygon table menu not found");
            verify(!found.menu.visible);
            mouseClick(found.table, found.table.width / 2, found.table.height - 20, Qt.RightButton);
            tryVerify(function() { return found.menu.visible; }, 1000, "menu must open on an empty table");
            found.menu.close();
        }
    }
}
