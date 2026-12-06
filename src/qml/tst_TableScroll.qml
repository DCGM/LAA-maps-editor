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
        width: 300
        height: 600
    }

    PointsList {
        id: pointsList
        x: 350
        width: 300
        height: 300
    }

    PolygonList {
        id: polygonList
        x: 350
        y: 350
        width: 300
        height: 300
    }

    TestCase {
        name: "TableScroll"
        when: windowShown

        function findText(item, text) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                if (child instanceof Text && child.text === text) {
                    return child;
                }
                var found = findText(child, text);
                if (found) {
                    return found;
                }
            }
            return null;
        }

        function findScrollBar(item, orientation) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                if (child instanceof ScrollBar && child.orientation === orientation) {
                    return child;
                }
            }
            return null;
        }

        function findTable(item) {
            while (item !== null && !(item instanceof Flickable)) {
                item = item.parent;
            }
            return item;
        }

        // The table is narrower than its columns: the horizontal scroll bar must bring
        // the last column into view, with the rows under the header.
        function checkLastColumnReachable(lastHeaderText) {
            var headerText = findText(tracksList.parent, lastHeaderText);
            verify(headerText !== null, "header " + lastHeaderText + " not found");
            var table = findTable(headerText);
            verify(table !== null, "no flickable around header " + lastHeaderText);
            verify(findScrollBar(table, Qt.Vertical) !== null, "no vertical scroll bar");
            var scrollBar = findScrollBar(table, Qt.Horizontal);
            verify(scrollBar !== null, "no horizontal scroll bar");

            var pos = headerText.mapToItem(table, 0, 0);
            verify(pos.x + headerText.width > table.width, "last column visible without scrolling");

            scrollBar.position = 1 - scrollBar.size;
            pos = headerText.mapToItem(table, 0, 0);
            verify(pos.x >= 0, "last column starts left of the view");
            verify(pos.x + headerText.width <= table.width, "last column ends right of the view");

            tryVerify(function() { return table.itemAtIndex(0) !== null; }, 1000, "no row");
            var row = table.itemAtIndex(0);
            compare(row.mapToItem(table, 0, 0).x, table.headerItem.mapToItem(table, 0, 0).x);
            verify(row.width >= table.headerItem.width, "row narrower than the header");
        }

        function test_tracksTables() {
            tracksList.cupData = {
                "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
                "poly": [{"cid": 1, "name": "A", "color": "FF0000", "points": []}],
                "tracks": [{"name": "A-RAL1", "tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6,
                            "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100,
                            "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30,
                            "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100,
                            "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6,
                            "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225,
                            "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3,
                            "conn": [{"tid": 1, "pid": 1, "type": "none", "flags": -1, "distance": -1, "addTime": 0,
                                      "angle": -1, "computed_angle": -1, "computed_distance": -1,
                                      "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1}],
                            "poly": [{"did": 1, "cid": 1, "score": 0}]}]
            };
            checkLastColumnReachable(qsTrId("track-list-polygon-score"));
            checkLastColumnReachable(qsTrId("tracks-list-ptr"));
        }

        function test_pointsList() {
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}];
            wait(0);
            checkLastColumnReachable(qsTrId("points-list-lon"));
        }

        function test_polygonList() {
            polygonList.polygons = [{"cid": 1, "name": "A", "color": "FF0000", "points": [], "closed": true}];
            wait(0);
            checkLastColumnReachable(qsTrId("polygon-closed"));
        }
    }
}
