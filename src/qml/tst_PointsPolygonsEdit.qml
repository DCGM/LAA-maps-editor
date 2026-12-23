import QtQuick
import QtQuick.Controls
import QtTest

// The Points and Polygons tabs: a cell edit and each menu action change the document as MainWindow gets it.
Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    CupTextData {
        id: tabs
        anchors.fill: parent
        mapCenterLat: 49.25
        mapCenterLon: 16.75
        // as MainWindow does: the edited part becomes the document
        onPointsUpdated: (p) => {
            tracksData = {"points": p, "poly": tracksData.poly, "tracks": tracksData.tracks};
        }
        onPolygonsUpdated: (p) => {
            tracksData = {"points": tracksData.points, "poly": p, "tracks": tracksData.tracks};
        }
    }

    SignalSpy {
        id: pointSnapSpy
        target: tabs
        signalName: "pointSnap"
    }

    function makeDocument() {
        return {
            "points": [{"pid": 1, "name": "P1", "lat": 49.0, "lon": 16.0},
                       {"pid": 5, "name": "P5", "lat": 49.1, "lon": 16.1}],
            "poly": [{"cid": 3, "name": "Area", "color": "FF0000", "closed": false,
                      "points": [{"lat": 49.0, "lon": 16.0}, {"lat": 49.2, "lon": 16.0}, {"lat": 49.2, "lon": 16.2}]}],
            "tracks": [{"name": "A", "conn": [], "poly": []}]
        };
    }

    // the visible table of the shown tab
    function shownList() {
        var lists = [];
        function walk(item) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                // the TabBar is a ListView too
                if ((child instanceof ListView) && child.visible && (child.parent.selection !== undefined)) {
                    lists.push(child);
                }
                walk(child);
            }
        }
        walk(tabs);
        return lists[0];
    }

    // the cell of the role in the row of the shown table
    function cell(row, role) {
        var found = null;
        function walk(item) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                if (child.role === role && child.changeModel !== undefined) {
                    found = child;
                    return;
                }
                walk(child);
            }
        }
        walk(shownList().itemAtIndex(row));
        return found;
    }

    // the editor of a cell: the Loader item of a selected cell
    function editor(cellItem) {
        var loader = cellItem.children.find((c) => c instanceof Loader);
        return loader.item;
    }

    function findMenuItem(text) {
        var found = null;
        function walk(item) {
            for (var i = 0; i < item.data.length; i++) {
                var child = item.data[i];
                if (child instanceof Menu) {
                    for (var j = 0; j < child.count; j++) {
                        var menuItem = child.itemAt(j);
                        if (menuItem && menuItem.text === text) {
                            found = menuItem;
                        }
                    }
                }
            }
            for (var k = 0; k < item.children.length; k++) {
                walk(item.children[k]);
            }
        }
        walk(tabs);
        return found;
    }

    TestCase {
        name: "PointsPolygonsEdit"
        when: windowShown

        function init() {
            failOnWarning(/Binding loop detected/)
            tabs.currentIndex = 0;
            tabs.showTrackAlways = false;
            tabs.tracksData = makeDocument();
        }

        function trigger(text) {
            var item = findMenuItem(qsTrId(text));
            verify(item !== null, text + " not found");
            verify(item.enabled, text + " is disabled");
            if (item.action) {
                item.action.trigger();
            } else {
                item.triggered();
            }
        }

        // After an edit the table is filled again; its new rows come with the next layout.
        function laidOutCell(row, role) {
            tryVerify(function() { var c = cell(row, role); return c !== null && c.row === row; });
            return cell(row, role);
        }

        function selectRow(row) {
            var list = shownList();
            list.currentIndex = row;
            list.parent.selection.clear();
            list.parent.selection.select(row);
        }

        function test_addPoint() {
            trigger("points-list-add-point");
            compare(tabs.tracksData.points.length, 3);
            var p = tabs.tracksData.points[2];
            compare(p.pid, 6);
            compare(p.lat, 49.25);
            compare(p.lon, 16.75);
            compare(p.name, qsTrId("points-list-default-name"));
        }

        // A selected row shows editors; Enter in an editor writes the value.
        function test_editPoint() {
            selectRow(1);
            var name = editor(laidOutCell(1, "name"));
            verify(name !== null, "no editor in a selected row");
            name.text = "Renamed";
            name.accepted();
            compare(tabs.tracksData.points[1].name, "Renamed");
            compare(tabs.tracksData.points[1].lat, 49.1);

            selectRow(1);
            var lat = editor(laidOutCell(1, "lat"));
            lat.text = "N 49° 30' 36.000''";
            lat.accepted();
            compare(tabs.tracksData.points[1].lat, 49.51);
            compare(tabs.tracksData.points[1].name, "Renamed");

            selectRow(1);
            var lon = editor(laidOutCell(1, "lon"));
            lon.text = "W 1° 15' 0.000''";
            lon.accepted();
            compare(tabs.tracksData.points[1].lon, -1.25);
            compare(tabs.tracksData.points[0], {"pid": 1, "name": "P1", "lat": 49.0, "lon": 16.0});
        }

        // The table shows degrees, minutes and seconds; Enter without a change keeps the value to 0.001 seconds.
        function test_editPointUnchanged() {
            tabs.tracksData = {"points": [{"pid": 1, "name": "P1", "lat": 49.344418032563624, "lon": 16.735610961914062}],
                               "poly": [], "tracks": []};
            selectRow(0);
            var lat = editor(laidOutCell(0, "lat"));
            lat.accepted();
            verify(Math.abs(tabs.tracksData.points[0].lat - 49.344418032563624) < 0.001 / 3600);
        }

        // Snap to.. is there only when the track is shown on every tab.
        function test_snap() {
            var snap = findMenuItem(qsTrId("points-list-snap-to"));
            selectRow(1);
            snap.menu.popup();
            tryVerify(function() { return snap.menu.opened; });
            verify(!snap.visible);
            tabs.showTrackAlways = true;
            verify(snap.visible);
            snap.menu.close();
            pointSnapSpy.clear();
            snap.triggered();
            compare(pointSnapSpy.count, 1);
            compare(pointSnapSpy.signalArguments[0][0], 5);
        }

        function test_editPolygon() {
            tabs.currentIndex = 1;
            tryVerify(function() { return shownList() !== undefined && shownList().count === 1; });
            selectRow(0);
            var name = editor(laidOutCell(0, "name"));
            name.text = "Zone";
            name.accepted();
            compare(tabs.tracksData.poly[0].name, "Zone");
            compare(tabs.tracksData.poly[0].points.length, 3);

            var closed = editor(laidOutCell(0, "closed"));
            verify(closed instanceof CheckBox);
            mouseClick(closed);
            compare(tabs.tracksData.poly[0].closed, true);

            selectRow(0);
            var color = editor(laidOutCell(0, "color"));
            verify(color !== null);
            laidOutCell(0, "color").changeModel(0, "color", "00ff00");
            compare(tabs.tracksData.poly[0].color, "00ff00");
            compare(tabs.tracksData.poly[0].cid, 3);
        }

        // Transform to points: a point for each vertex, named after the polygon, with new pids.
        function test_polygonToPoints() {
            tabs.currentIndex = 1;
            tryVerify(function() { return shownList() !== undefined && shownList().count === 1; });
            selectRow(0);
            trigger("polygon-list-polygon-to-points");
            compare(tabs.tracksData.points.map((p) => [p.pid, p.name]),
                    [[1, "P1"], [5, "P5"], [6, "Area 0"], [7, "Area 1"], [8, "Area 2"]]);
            compare(tabs.tracksData.points[3].lat, 49.2);
            compare(tabs.tracksData.poly.length, 1);
        }

        function test_removePolygon() {
            tabs.currentIndex = 1;
            tryVerify(function() { return shownList() !== undefined && shownList().count === 1; });
            selectRow(0);
            trigger("polygon-list-remove-polygon");
            compare(tabs.tracksData.poly, []);
        }
    }
}
