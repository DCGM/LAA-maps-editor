import QtQuick
import QtTest
import "functions.js" as F

TestCase {
    name: "interpolateLegDistances"

    // category A-RAL1 of the 2026 Kotvrdovice track: the organizer typed the rounded leg distance
    // on each known point, the hidden gates kept their real distance
    property var data: {"points": [{"pid": 1, "name": "VBT Křižovatka na Rudice", "lat": 49.344418032563624, "lon": 16.735610961914062}, {"pid": 2, "name": "OB1 Kostel Drnovice", "lat": 49.47137482201249, "lon": 16.54676467180252}, {"pid": 3, "name": "OB2 Vysílač Březová nad Svitavou", "lat": 49.64128933779009, "lon": 16.515305042266846}, {"pid": 5, "name": "OB3 Nectavsky mlýn - přejezd", "lat": 49.659436775296406, "lon": 16.775216460227966}, {"pid": 6, "name": "OB4 Nádraží Ptení", "lat": 49.52921957480631, "lon": 16.957826614379883}, {"pid": 28, "name": "KBT Hriste Sosuvka", "lat": 49.415328831976495, "lon": 16.754504442214966}, {"pid": 29, "name": "Druha sada fotek", "lat": 49.652183322849226, "lon": 16.67131936268909}, {"pid": 30, "name": "VBT - TB1", "lat": 49.405928920013515, "lon": 16.644175436636917}, {"pid": 31, "name": "VBT - TB2", "lat": 49.45347302912008, "lon": 16.573422916398975}, {"pid": 33, "name": "OB1 - TB4", "lat": 49.54180808667365, "lon": 16.567534851975868}, {"pid": 34, "name": "OB1 - TB5", "lat": 49.62738818816084, "lon": 16.52989041338715}, {"pid": 35, "name": "OB2 - TB6", "lat": 49.643892251972126, "lon": 16.552578574949166}, {"pid": 36, "name": "OB2 -TB7", "lat": 49.64845167063853, "lon": 16.617873905465228}, {"pid": 37, "name": "ČB - TB8", "lat": 49.657185677870885, "lon": 16.742970504106726}, {"pid": 38, "name": "OB3 - TB9", "lat": 49.61963187416279, "lon": 16.82811660586663}, {"pid": 39, "name": "OB3 - TB10", "lat": 49.593024373791955, "lon": 16.881130922594895}, {"pid": 40, "name": "OB3 - TB11", "lat": 49.578441775996275, "lon": 16.899096965789795}, {"pid": 41, "name": "OB4 - TB12", "lat": 49.510645716787316, "lon": 16.924635557492437}, {"pid": 42, "name": "OB4 - TB13", "lat": 49.4724092494746, "lon": 16.856347524948404}], "track": {"name": "A-RAL1", "default_flags": 3, "conn": [{"tid": 1, "pid": 1, "type": "line", "flags": -1, "distance": -1, "addTime": 240, "computed_distance": 0}, {"tid": 8, "pid": 30, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 9518.62303573605}, {"tid": 9, "pid": 31, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 7357.306681629242}, {"tid": 2, "pid": 2, "type": "line", "flags": -1, "distance": 2724, "addTime": 0, "computed_distance": 2770.2482405895516}, {"tid": 10, "pid": 33, "type": "arc1", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 8027.897157847755}, {"tid": 11, "pid": 34, "type": "arc1", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 10009.144778944821}, {"tid": 3, "pid": 3, "type": "arc1", "flags": -1, "distance": 1863, "addTime": 0, "computed_distance": 1870.7086713174763}, {"tid": 15, "pid": 35, "type": "line", "flags": 4, "distance": -1, "addTime": 60, "computed_distance": 2699.429847939284}, {"tid": 13, "pid": 36, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 4728.481123741032}, {"tid": 7, "pid": 29, "type": "line", "flags": 2, "distance": 3772, "addTime": 0, "computed_distance": 3870.0212708412964}, {"tid": 14, "pid": 37, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 5187.841449304389}, {"tid": 4, "pid": 5, "type": "line", "flags": -1, "distance": 2362, "addTime": 0, "computed_distance": 2334.567785069379}, {"tid": 17, "pid": 38, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 5839.617204468169}, {"tid": 18, "pid": 39, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 4831.847475743626}, {"tid": 16, "pid": 40, "type": "none", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 2075.2611833305846}, {"tid": 5, "pid": 6, "type": "none", "flags": -1, "distance": 6804, "addTime": 0, "computed_distance": 6921.3152459050925}, {"tid": 19, "pid": 41, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 3163.2270795189675}, {"tid": 20, "pid": 42, "type": "line", "flags": 4, "distance": -1, "addTime": 0, "computed_distance": 6511.874137574284}, {"tid": 6, "pid": 28, "type": "line", "flags": -1, "distance": 9724, "addTime": 0, "computed_distance": 9721.098863530584}]}}

    function cumulative(distances) {
        var sum = 0;
        var result = [];
        for (var i = 0; i < distances.length; i++) {
            sum += distances[i];
            result.push(sum);
        }
        return result;
    }

    function usedDistances(trk) {
        return trk.conn.map(function(c) { return (c.distance < 0) ? c.computed_distance : c.distance; });
    }

    function test_knownPointsKeepCumulativeDistance() {
        var trk = data.track;
        var before = cumulative(usedDistances(trk));
        var result = F.interpolateLegDistances(trk);
        // -1 means "use the computed distance", as in the editor
        var after = cumulative(result.map(function(d, i) { return (d < 0) ? trk.conn[i].computed_distance : d; }));
        var known = [1, 2, 3, 29, 5, 6, 28]; // VBT, OB1, OB2, ČB, OB3, OB4, KBT
        for (var i = 0; i < trk.conn.length; i++) {
            if (known.indexOf(trk.conn[i].pid) !== -1) {
                compare(after[i], Math.round(before[i]), "pid " + trk.conn[i].pid);
            }
        }
        compare(after[after.length - 1], 97200);
    }

    function test_hiddenGatesScaledWithTheLeg() {
        var trk = data.track;
        var result = F.interpolateLegDistances(trk);
        // leg VBT -> OB1: TB1, TB2, OB1; real 19646.2 m, typed 19600 m
        var real = trk.conn[1].computed_distance + trk.conn[2].computed_distance + trk.conn[3].computed_distance;
        compare(result[1], Math.round(trk.conn[1].computed_distance * 19600 / real));
        compare(result[2], Math.round(trk.conn[2].computed_distance * 19600 / real));
        compare(result[1] + result[2] + result[3], 19600);
        verify(result[1] < trk.conn[1].computed_distance, "shorter leg, shorter share");
    }

    function test_singleGateLegUnchanged() {
        var trk = {"default_flags": 3, "conn": [
            {"flags": -1, "distance": -1, "computed_distance": 0},
            {"flags": -1, "distance": 5000, "computed_distance": 5012.3}
        ]};
        compare(F.interpolateLegDistances(trk), [-1, 5000]);
    }
}
