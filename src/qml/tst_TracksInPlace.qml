import QtQuick
import QtQuick.Controls
import QtTest

Item {
    width: 800
    height: 600

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
    }

    SignalSpy {
        id: newTracksSpy
        target: tracksList
        signalName: "newTracks"
    }

    function makeCupData(addTime) {
        var t = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3};
        t.name = "A-RAL1";
        t.conn = [];
        for (var i = 1; i <= 3; i++) {
            t.conn.push({"tid": i, "pid": i, "type": "line", "flags": -1, "distance": -1, "addTime": (i === 1) ? addTime : 0,
                         "angle": -1, "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                         "computed_angle": 90, "computed_distance": 1000});
        }
        t.poly = [];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                       {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.0},
                       {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.0}],
            "poly": [],
            "tracks": [t]
        };
    }

    function findTracksView(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (child instanceof ListView && child.model && child.model.tracksChanged !== undefined) {
                return child;
            }
            var found = findTracksView(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    TestCase {
        name: "TracksInPlace"
        when: windowShown

        // An edit with the same number of gates changes the rows in place: the table keeps its delegates
        // and the new values show. Filling the table is not an edit.
        function test_sameRowsKeepDelegates() {
            tracksList.cupData = makeCupData(0);
            var view = findTracksView(tracksList);
            verify(view !== null, "gate table not found");
            waitForRendering(view);
            var row = view.itemAtIndex(0);
            verify(row !== null);

            newTracksSpy.clear();
            tracksList.cupData = makeCupData(62);
            waitForRendering(view);
            verify(view.itemAtIndex(0) === row, "the row delegate was created again");
            compare(view.model.get(0).addTime, 62);
            compare(newTracksSpy.count, 0);
        }
    }
}
