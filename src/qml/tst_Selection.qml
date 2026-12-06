import QtQuick
import QtTest

Item {
    width: 800
    height: 600

    // set by main.cpp in the app
    property string localeBcp: "en"

    PolygonList {
        id: polygonList
        anchors.fill: parent
        polygons: [0, 1, 2, 3, 4, 5].map(function(i) {
            return {"cid": i + 1, "name": "P" + i, "color": "FF0000", "points": [{"lat": 49, "lon": 16}],
                    "closed": true};
        })
    }

    TestCase {
        name: "Selection"
        when: windowShown

        // Removing rows one by one with an offset needs the rows in ascending order,
        // whatever order the user clicked them in.
        function test_forEachIsAscending() {
            var selection = polygonList.selection;
            selection.clear();
            selection.select(5);
            selection.select(2);
            selection.select(0);
            var visited = [];
            selection.forEach(function(row) { visited.push(row); });
            compare(visited, [0, 2, 5]);
        }
    }
}
