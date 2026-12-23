import QtQuick
import QtQuick.Controls
import QtTest

// The Angle cell of a gate: -1 means the angle computed from the track, as the user docs say.
Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
        // as MainWindow does: the edited categories become the document
        onNewTracks: (t) => {
            cupData = {"points": cupData.points, "poly": cupData.poly, "tracks": t};
        }
    }

    function makeCupData() {
        var t = {"name": "A", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3,
                 "poly": []};
        t.conn = [1, 2].map(function(pid) {
            return {"tid": pid, "pid": pid, "type": "line", "flags": -1, "distance": -1, "addTime": 0, "angle": 135,
                    "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1};
        });
        return {
            "points": [{"pid": 1, "name": "P1", "lat": 49.0, "lon": 16.0}, {"pid": 2, "name": "P2", "lat": 49.0, "lon": 16.1}],
            "poly": [],
            "tracks": [t]
        };
    }

    function findWithFunction(item, name) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (typeof child[name] === "function") {
                return child;
            }
            var found = findWithFunction(child, name);
            if (found) {
                return found;
            }
        }
        return null;
    }

    TestCase {
        name: "GateAngle"
        when: windowShown

        // the text editor of the Angle cell of row 1; a selected row shows editors with the next layout
        function angleEditor() {
            var gates = findWithFunction(tracksList, "switchFlag");
            var view = gates.children.find((c) => c instanceof ListView);
            view.currentIndex = 1;
            gates.selection.clear();
            gates.selection.select(1);
            var editor;
            function walk(item) {
                for (var i = 0; i < item.children.length; i++) {
                    var child = item.children[i];
                    if (child.role === "angle" && child.row === 1) {
                        var loader = child.children.find((c) => (c instanceof Loader) && c.item && c.item.newValue !== undefined);
                        if (loader !== undefined) {
                            editor = loader.item;
                        }
                    }
                    walk(child);
                }
            }
            tryVerify(function() {
                editor = undefined;
                if (view.itemAtIndex(1) !== null) {
                    walk(view.itemAtIndex(1));
                }
                return editor !== undefined;
            });
            return editor;
        }

        function test_angle_data() {
            return [
                {tag: "computed", text: "-1", value: -1},
                {tag: "empty", text: "", value: -1},
                {tag: "45", text: "45", value: 135},
                {tag: "negative", text: "-100", value: 350},
            ];
        }

        function test_angle(data) {
            tracksList.cupData = makeCupData();
            var editor = angleEditor();
            editor.text = data.text;
            editor.accepted();
            compare(tracksList.cupData.tracks[0].conn[1].angle, data.value);
        }
    }
}
