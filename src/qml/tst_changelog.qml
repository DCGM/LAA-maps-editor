import QtQuick
import QtTest
import "changelog.js" as ChangeLog

TestCase {
    name: "ChangeLog"

    function doc() {
        return {
            "points": [{"pid": 1, "name": "A", "lat": 49.1}, {"pid": 2, "name": "B", "lat": 49.5}],
            "poly": [{"cid": 1, "name": "P", "points": [{"lat": 1, "lon": 2}, {"lat": 3, "lon": 4}]}],
            "tracks": [{"name": "A-RAL1", "tg_penalty": 3, "conn": [{"tid": 1, "pid": 1, "computed_angle": 0}, {"tid": 2, "pid": 2}]}]
        };
    }

    function test_changes_data() {
        return [
            { tag: "nothing", edit: function(d) {}, lines: [] },
            { tag: "computed", edit: function(d) { d.tracks[0].conn[0].computed_angle = 90; }, lines: [] },
            { tag: "point moved", edit: function(d) { d.points[1].lat = 49.6; }, lines: ["points pid 2 lat: 49.5 -> 49.6"] },
            { tag: "point added", edit: function(d) { d.points.push({"pid": 3}); }, lines: ["points pid 3: added {\"pid\":3}"] },
            { tag: "gate removed", edit: function(d) { d.tracks[0].conn.shift(); },
              lines: ["tracks name A-RAL1 conn tid 1: removed {\"tid\":1,\"pid\":1,\"computed_angle\":0}"] },
            { tag: "gates swapped", edit: function(d) { d.tracks[0].conn.reverse(); },
              lines: ["tracks name A-RAL1 conn: new order tid 2, tid 1"] },
            { tag: "category setting", edit: function(d) { d.tracks[0].tg_penalty = "5"; },
              lines: ["tracks name A-RAL1 tg_penalty: 3 -> \"5\""] },
            { tag: "polygon corner", edit: function(d) { d.poly[0].points[1].lon = 5; }, lines: ["poly cid 1 points [1] lon: 4 -> 5"] }
        ];
    }

    function test_changes(data) {
        var after = doc();
        data.edit(after);
        compare(ChangeLog.changes(doc(), after), data.lines);
    }

    function test_manyChanges() {
        var before = {"points": []};
        var after = {"points": []};
        for (var i = 0; i < 50; i++) {
            before.points.push({"pid": i, "lat": 1});
            after.points.push({"pid": i, "lat": 2});
        }
        var lines = ChangeLog.changes(before, after);
        compare(lines.length, 21);
        compare(lines[20], "and 30 more changes");
    }
}
