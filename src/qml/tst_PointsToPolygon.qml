import QtQuick
import QtQuick.Controls
import QtTest

Item {
    width: 800
    height: 600

    CupTextData {
        id: cupTextData
        anchors.fill: parent
        // as MainWindow does: the document is replaced by a new object
        onPolygonsUpdated: (p) => {
            tracksData = {"points": tracksData.points, "tracks": tracksData.tracks, "poly": p};
        }
    }

    SignalSpy {
        id: polygonsUpdatedSpy
        target: cupTextData
        signalName: "polygonsUpdated"
    }

    function findItem(item, test) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (test(child)) {
                return child;
            }
            var found = findItem(child, test);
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
        name: "PointsToPolygon"
        when: windowShown

        // The new polygon must appear in the Polygons table, not only in the document (and on the map).
        function test_transformToPolygonShowsInPolygonsTab() {
            cupTextData.tracksData = {
                "points": [{"pid": 1, "name": "A", "lat": 49.0, "lon": 16.0},
                           {"pid": 2, "name": "B", "lat": 49.1, "lon": 16.1},
                           {"pid": 3, "name": "C", "lat": 49.2, "lon": 16.2},
                           {"pid": 4, "name": "D", "lat": 49.3, "lon": 16.3}],
                "poly": [],
                "tracks": []
            };
            var pointsList = findItem(cupTextData, function(item) { return item.hasOwnProperty("newPolygon"); });
            var polygonList = findItem(cupTextData, function(item) { return item.hasOwnProperty("polygonToPoints"); });
            verify(pointsList !== null, "points list not found");
            verify(polygonList !== null, "polygon list not found");
            var polygonRows = findItem(polygonList, function(child) { return child instanceof ListView; });

            // the user has seen the Polygons tab before
            cupTextData.currentIndex = 1;
            waitForRendering(polygonList);
            compare(polygonRows.count, 0);
            cupTextData.currentIndex = 0;
            waitForRendering(pointsList);

            // header 30 px, rows 30 px
            mouseClick(pointsList, 25, 45);
            mouseClick(pointsList, 25, 75, Qt.LeftButton, Qt.ControlModifier);
            mouseClick(pointsList, 25, 105, Qt.LeftButton, Qt.ControlModifier);
            compare(pointsList.selection.items.length, 3);

            var transform = findMenuItem(pointsList, qsTrId("points-list-transform-to-polygon"));
            verify(transform !== null, "transform to polygon menu item not found");
            polygonsUpdatedSpy.clear();
            mouseClick(pointsList, 300, 300, Qt.RightButton);
            tryCompare(transform.menu, "opened", true);
            waitForRendering(transform);
            mouseClick(transform);

            compare(polygonsUpdatedSpy.count, 1);
            var poly = cupTextData.tracksData.poly;
            compare(poly.length, 1);
            compare(poly[0].cid, 1);
            compare(poly[0].points, [{"lat": 49.0, "lon": 16.0},
                                     {"lat": 49.1, "lon": 16.1},
                                     {"lat": 49.2, "lon": 16.2}]);

            cupTextData.currentIndex = 1;
            waitForRendering(polygonList);
            compare(polygonRows.count, 1);
        }
    }
}
