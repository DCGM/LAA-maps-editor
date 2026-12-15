import QtQuick
import "functions.js" as F
import QtTest

Item {

    TestCase {
        name: "functions.js tests"

        function test_arrayFromMask() {
            var arr = F.arrayFromMask(0x10000);
            var ref = [false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,true];
            compare(arr, ref);

            var input = 2 | 8;
            compare(F.arrayFromMask(input), [false,true,false,true])
        }

        function test_getFlagsByIndex() {
            //          [0]   [1]   [2]   [3]   [4]
            //          1*0 + 2*1 + 4*0 + 8*1 + 16*0
            var input =       2          |8;
            compare(F.getFlagsByIndex(0, input), false, "flag[0] failed")
            compare(F.getFlagsByIndex(1, input), true,  "flag[1] failed")
            compare(F.getFlagsByIndex(2, input), false, "flag[2] failed")
            compare(F.getFlagsByIndex(3, input), true,  "flag[3] failed")
            compare(F.getFlagsByIndex(4, input), false, "flag[4] failed")
        }

        function test_mergeKeys() {
            var base = {"tid": 1, "speed_min": 80, "angle": 10};
            var merged = F.mergeKeys(base, {"tid": 1, "angle": 20});
            compare(merged, {"tid": 1, "speed_min": 80, "angle": 20});
            compare(base.angle, 10, "base must not change");
            compare(F.mergeKeys(undefined, {"tid": 2}), {"tid": 2});
        }

        function test_cloneCategory() {
            var src = {"name": "A", "tg_tolerance": 2, "preparation_time": 240, "default_radius": 300,
                       "conn": [{"tid": 1, "addTime": 240}], "poly": [{"cid": 1}]};
            var dst = {"name": "B", "tg_tolerance": 5, "preparation_time": 0, "default_radius": 500,
                       "default_speed_min": 70, "conn": [], "poly": []};

            var gatesOnly = F.cloneCategory(src, dst, false);
            compare(gatesOnly.name, "B");
            compare(gatesOnly.tg_tolerance, 5, "own settings stay");
            compare(gatesOnly.default_radius, 500, "own settings stay");
            compare(gatesOnly.default_speed_min, 70, "unknown fields stay");
            compare(gatesOnly.preparation_time, 240, "entry point time is always copied");
            compare(gatesOnly.conn, src.conn);
            gatesOnly.conn[0].addTime = 60;
            compare(src.conn[0].addTime, 240, "gates are a copy");

            var all = F.cloneCategory(src, dst, true);
            compare(all.name, "B");
            compare(all.tg_tolerance, 2);
            compare(all.default_radius, 300);
            compare(all.poly, src.poly);
        }

        function test_getPtByPid() {
            var points = [{"pid": 1, "name": "TP1"}, {"pid": 7, "name": "TP7"}];
            compare(F.getPtByPid(7, points).name, "TP7");
            compare(F.getPtByPid(3, points), undefined, "a missing point must not fall back to the first one");
        }

        function test_categoriesUsingPoint() {
            var tracks = [
                {"name": "A", "conn": [{"pid": 1, "type": "line", "ptr": -1}, {"pid": 2, "type": "line", "ptr": 5}]},
                {"name": "B", "conn": [{"pid": 2, "type": "arc1", "ptr": 5}]},
                {"name": "C", "conn": []}
            ];
            compare(F.categoriesUsingPoint(1, tracks), ["A"]);
            compare(F.categoriesUsingPoint(2, tracks), ["A", "B"]);
            compare(F.categoriesUsingPoint(5, tracks), ["B"], "the centre of an arc is a point too");
            compare(F.categoriesUsingPoint(9, tracks), []);
        }

        function test_categoriesUsingPolygon() {
            var tracks = [
                {"name": "A", "conn": [{"pid": 1, "type": "polyline", "ptr": 3}], "poly": []},
                {"name": "B", "conn": [{"pid": 3, "type": "line", "ptr": 4}], "poly": [{"cid": 4, "score": 0}]},
                {"name": "C", "conn": []}
            ];
            compare(F.categoriesUsingPolygon(3, tracks), ["A"], "pid 3 in B is a point, not the polygon");
            compare(F.categoriesUsingPolygon(4, tracks), ["B"]);
            compare(F.categoriesUsingPolygon(9, tracks), []);
        }

        function test_placeName() {
            compare(F.placeName({"village": "Kotvrdovice", "district": "okres Blansko"}), "Kotvrdovice");
            compare(F.placeName({"village": "Třebětín", "town": "Letovice"}), "Letovice");
            compare(F.placeName({"administrative": "Konice", "district": "okres Prostějov"}), "Konice");
            compare(F.placeName({"country": "Česko"}), undefined);
        }

        function test_basename() {
            var refIn = "/home/jmlich/untitled6/tst_quicktest.qml";
            var refOut = "tst_quicktest";
            compare(F.basename(refIn),refOut)
        }

        function test_addExtension() {
            compare(F.addExtension("file:///tmp/track", "json"), "file:///tmp/track.json")
            compare(F.addExtension("file:///tmp/track.json", "json"), "file:///tmp/track.json")
            compare(F.addExtension("file:///tmp/TRACK.JSON", "json"), "file:///tmp/TRACK.JSON")
            compare(F.addExtension("file:///tmp/1. kolo", "html"), "file:///tmp/1. kolo.html")
            compare(F.addExtension("file:///tmp/track.kml", "html"), "file:///tmp/track.kml.html")
        }

        function test_addSlashes() {
            var refIn  = "qt \"string\" rules"
            var refOut = "qt \\\"string\\\" rules"
            compare(F.addSlashes(refIn), refOut)
        }

        function test_addTimeStrFormat() {
            compare(F.addTimeStrFormat(1000), "00:16:40");
//            compare(F.addTimeStrFormat(-1000), "-00:16:40");
        }
        function test_pad2() {
            compare(F.pad2(4),"04");
            compare(F.pad2(40),"40");
            compare(F.pad2(400),"400");
        }
        function test_getPolyByCid() {

        }
    }
}
