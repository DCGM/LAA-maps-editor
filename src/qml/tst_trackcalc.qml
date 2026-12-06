import QtQuick
import QtTest
import "trackcalc.js" as T
import "geom.js" as G
import "../../tests/data/trackcalc-2026.js" as D2026
import "../../tests/data/trackcalc-81.js" as D81
import "../../tests/data/trackcalc-hb2016.js" as DHB2016

TestCase {
    name: "trackcalc"

    function copy(doc) {
        return JSON.parse(JSON.stringify(doc));
    }

    function clearComputed(doc) {
        for (var i = 0; i < doc.tracks.length; i++) {
            var conns = doc.tracks[i].conn;
            for (var j = 0; j < conns.length; j++) {
                conns[j].computed_angle = -1;
                conns[j].computed_distance = -1;
            }
        }
    }

    function test_computedValues_data() {
        return [
                    {tag: "2026 Kotvrdovice (arc1, none)", doc: D2026.doc},
                    {tag: "81 (arc1, polyline)", doc: D81.doc},
                    {tag: "HB 2016 (arc1, arc2, none, polyline without polygon)", doc: DHB2016.doc},
                ];
    }

    // the values the editor computed in its paint before, written into a document without them
    function test_computedValues(data) {
        var doc = copy(data.doc);
        clearComputed(doc);
        verify(T.applyComputed(doc, T.computeAll(doc)));

        for (var i = 0; i < doc.tracks.length; i++) {
            var conns = doc.tracks[i].conn;
            var expected = data.doc.tracks[i].conn;
            for (var j = 0; j < conns.length; j++) {
                var where = doc.tracks[i].name + " conn " + j + " tid " + conns[j].tid;
                fuzzyCompare(conns[j].computed_angle, expected[j].computed_angle, 1e-6, where + " angle");
                fuzzyCompare(conns[j].computed_distance, expected[j].computed_distance, 1e-6, where + " distance");
            }
        }
    }

    function test_unchangedDocument() {
        var doc = copy(D81.doc);
        verify(!T.applyComputed(doc, T.computeAll(doc)));
        compare(JSON.stringify(doc), JSON.stringify(D81.doc));
    }

    function test_firstConnHasNoLength() {
        var computed = T.computeTrack(D2026.doc.tracks[0], D2026.doc.points, D2026.doc.poly).computed;
        compare(computed[0].distance, 0);
        verify(computed[0].angle >= 0);
    }

    function test_missingPointGetsNoValue() {
        var doc = copy(D2026.doc);
        var conns = doc.tracks[0].conn;
        conns[2].pid = 9999;
        var computed = T.computeTrack(doc.tracks[0], doc.points, doc.poly).computed;
        compare(computed[2], undefined);
        // the next leg starts at the last existing point
        var p1 = doc.points.find(function(p) { return p.pid === conns[1].pid; });
        var p3 = doc.points.find(function(p) { return p.pid === conns[3].pid; });
        compare(computed[3].distance, G.getDistanceTo(p3.lat, p3.lon, p1.lat, p1.lon));
    }

    function test_trackPolygons() {
        var doc = D81.doc;
        var result = T.computeTrack(doc.tracks[0], doc.points, doc.poly);
        var shapes = T.trackShapes(doc.tracks[0], doc.points, result.computed);
        var polygons = T.trackPolygons(result, shapes);
        compare(polygons.length, result.legs.length + shapes.length);
        // the export always had the first point twice in the first leg
        compare(polygons[0].points[0], polygons[0].points[1]);
        compare(polygons[0].points[0].lat, result.start.lat);
        compare(polygons[1].points[0].lat, result.legs[0].end.lat);
    }

    function test_nearestTrackPoint() {
        var points = [{"pid": 1, "name": "A", "lat": 49.0, "lon": 16.0},
                      {"pid": 2, "name": "B", "lat": 49.0, "lon": 16.1}];
        var track = {"conn": [{"pid": 1, "type": "line"}, {"pid": 2, "type": "line"}]};
        var result = T.computeTrack(track, points, []);
        var nearest = T.nearestTrackPoint(result, 49.001, 16.05);
        fuzzyCompare(nearest.lat, 49.0, 1e-4);
        fuzzyCompare(nearest.lon, 16.05, 1e-4);

        track.conn[1].type = "none";
        result = T.computeTrack(track, points, []);
        compare(T.nearestTrackPoint(result, 49.001, 16.05), undefined);
    }
}
