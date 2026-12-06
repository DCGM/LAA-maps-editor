import QtQuick
import QtTest
import "functions.js" as F
import "trackcalc.js" as T

TestCase {
    name: "navigationTableRows"

    // category A-RAL1 of the 2026 Kotvrdovice track (only the fields the table uses)
    property var data: {"points": [{"pid": 1, "name": "VBT Křižovatka na Rudice", "lat": 49.344418032563624, "lon": 16.735610961914062}, {"pid": 2, "name": "OB1 Kostel Drnovice", "lat": 49.47137482201249, "lon": 16.54676467180252}, {"pid": 3, "name": "OB2 Vysílač Březová nad Svitavou", "lat": 49.64128933779009, "lon": 16.515305042266846}, {"pid": 5, "name": "OB3 Nectavsky mlýn - přejezd", "lat": 49.659436775296406, "lon": 16.775216460227966}, {"pid": 6, "name": "OB4 Nádraží Ptení", "lat": 49.52921957480631, "lon": 16.957826614379883}, {"pid": 28, "name": "KBT Hriste Sosuvka", "lat": 49.415328831976495, "lon": 16.754504442214966}, {"pid": 29, "name": "Druha sada fotek", "lat": 49.652183322849226, "lon": 16.67131936268909}, {"pid": 30, "name": "VBT - TB1", "lat": 49.405928920013515, "lon": 16.644175436636917}, {"pid": 31, "name": "VBT - TB2", "lat": 49.45347302912008, "lon": 16.573422916398975}, {"pid": 33, "name": "OB1 - TB4", "lat": 49.54180808667365, "lon": 16.567534851975868}, {"pid": 34, "name": "OB1 - TB5", "lat": 49.62738818816084, "lon": 16.52989041338715}, {"pid": 35, "name": "OB2 - TB6", "lat": 49.643892251972126, "lon": 16.552578574949166}, {"pid": 36, "name": "OB2 -TB7", "lat": 49.64845167063853, "lon": 16.617873905465228}, {"pid": 37, "name": "ČB - TB8", "lat": 49.657185677870885, "lon": 16.742970504106726}, {"pid": 38, "name": "OB3 - TB9", "lat": 49.61963187416279, "lon": 16.82811660586663}, {"pid": 39, "name": "OB3 - TB10", "lat": 49.593024373791955, "lon": 16.881130922594895}, {"pid": 40, "name": "OB3 - TB11", "lat": 49.578441775996275, "lon": 16.899096965789795}, {"pid": 41, "name": "OB4 - TB12", "lat": 49.510645716787316, "lon": 16.924635557492437}, {"pid": 42, "name": "OB4 - TB13", "lat": 49.4724092494746, "lon": 16.856347524948404}], "track": {"name": "A-RAL1", "default_flags": 3, "conn": [{"tid": 1, "pid": 1, "type": "line", "flags": -1, "distance": -1, "addTime": 240, "computed_distance": 0}, {"tid": 8, "pid": 30, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 9518.62303573605}, {"tid": 9, "pid": 31, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 7357.306681629242}, {"tid": 2, "pid": 2, "type": "line", "flags": -1, "distance": 2724, "addTime": 0, "computed_distance": 2770.2482405895516}, {"tid": 10, "pid": 33, "type": "arc1", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 8027.897157847755}, {"tid": 11, "pid": 34, "type": "arc1", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 10009.144778944821}, {"tid": 3, "pid": 3, "type": "arc1", "flags": -1, "distance": 1863, "addTime": 0, "computed_distance": 1870.7086713174763}, {"tid": 15, "pid": 35, "type": "line", "flags": 4, "distance": -1, "addTime": 60, "computed_distance": 2699.429847939284}, {"tid": 13, "pid": 36, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 4728.481123741032}, {"tid": 7, "pid": 29, "type": "line", "flags": 2, "distance": 3772, "addTime": 0, "computed_distance": 3870.0212708412964}, {"tid": 14, "pid": 37, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 5187.841449304389}, {"tid": 4, "pid": 5, "type": "line", "flags": -1, "distance": 2362, "addTime": 0, "computed_distance": 2334.567785069379}, {"tid": 17, "pid": 38, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 5839.617204468169}, {"tid": 18, "pid": 39, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 4831.847475743626}, {"tid": 16, "pid": 40, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 2075.2611833305846}, {"tid": 5, "pid": 6, "type": "none", "flags": -1, "distance": 6804, "addTime": 0, "computed_distance": 6921.3152459050925}, {"tid": 19, "pid": 41, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 3163.2270795189675}, {"tid": 20, "pid": 42, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 6511.874137574284}, {"tid": 6, "pid": 28, "type": "line", "flags": -1, "distance": 9724, "addTime": 0, "computed_distance": 9721.098863530584}]}}

    function rowByName(rows, name) {
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].name === name) {
                return rows[i];
            }
        }
        return undefined;
    }

    // Distances from the printed task sheet (2026-zadani.odt), directions toward the next gate.
    function test_knownPoints_data() {
        return [
            {tag: "VBT", name: "VBT Křižovatka na Rudice", cumulative: 0, direction: 316},
            {tag: "OB1", name: "OB1 Kostel Drnovice", cumulative: 19600, direction: 11},
            {tag: "OB2", name: "OB2 Vysílač Březová nad Svitavou", cumulative: 39500, direction: 84},
            {tag: "ČB", name: "Druha sada fotek", cumulative: 50700, direction: 84},
            {tag: "OB3", name: "OB3 Nectavsky mlýn - přejezd", cumulative: 58250, direction: 139},
            {tag: "OB4", name: "OB4 Nádraží Ptení", cumulative: 77800, direction: 229},
            {tag: "KBT", name: "KBT Hriste Sosuvka", cumulative: 97200, direction: -1},
        ];
    }

    function test_knownPoints(row) {
        var rows = F.navigationTableRows(data.track, data.points);
        var r = rowByName(rows, row.name);
        verify(r !== undefined, row.name + " missing");
        compare(Math.round(r.cumulativeDistance), row.cumulative);
        compare(Math.round(r.direction), row.direction);
    }

    function test_legDistancesSumUp() {
        var rows = F.navigationTableRows(data.track, data.points);
        var sum = 0;
        for (var i = 0; i < rows.length; i++) {
            sum += rows[i].distance;
        }
        compare(Math.round(sum), 97200);
        compare(rows[0].addTime, 240, "VBT entry time + 4 min");
    }

    // A west of B; the leg from A to B follows a polygon that goes north first, or an arc around a centre between them.
    property var shapePoints: [{"pid": 1, "name": "A", "lat": 49.0, "lon": 16.0},
                               {"pid": 2, "name": "B", "lat": 49.0, "lon": 16.1},
                               {"pid": 3, "name": "C", "lat": 49.0, "lon": 16.05}]
    property var shapePoly: [{"cid": 7, "name": "north", "closed": false,
                              "points": [{"lat": 49.05, "lon": 16.0}, {"lat": 49.05, "lon": 16.1}]}]

    function shapeTrack(type, ptr) {
        return {"name": "X", "default_flags": 3, "default_addTime": 0,
                "conn": [{"tid": 1, "pid": 1, "type": "line", "flags": 3, "distance": -1, "addTime": 0, "ptr": -1,
                          "computed_distance": 0},
                         {"tid": 2, "pid": 2, "type": type, "flags": 3, "distance": -1, "addTime": 0, "ptr": ptr,
                          "computed_distance": 10000}]};
    }

    function test_directionFollowsPolyline() {
        var trk = shapeTrack("polyline", 7);
        var straight = F.navigationTableRows(trk, shapePoints);
        compare(Math.round(straight[0].direction), 90, "without legs: straight toward B");
        var legs = T.computeTrack(trk, shapePoints, shapePoly).legs;
        var rows = F.navigationTableRows(trk, shapePoints, legs);
        compare(Math.round(rows[0].direction), 0, "with legs: north, along the polygon");
    }

    function test_directionFollowsArc() {
        var trk = shapeTrack("arc1", 3);
        var legs = T.computeTrack(trk, shapePoints, shapePoly).legs;
        var direction = F.navigationTableRows(trk, shapePoints, legs)[0].direction;
        verify(Math.min(Math.abs(direction), Math.abs(direction - 180), Math.abs(direction - 360)) < 20,
               "the arc leaves A to the north or south, not east: " + direction);
    }

    function test_hiddenGatesAreLeftOut() {
        var rows = F.navigationTableRows(data.track, data.points);
        compare(rows.length, 7, "VBT, OB1-OB4, ČB, KBT");
        for (var i = 0; i < rows.length; i++) {
            verify(rows[i].name.indexOf("TB") === -1, rows[i].name + " is a hidden gate");
        }
    }
}
