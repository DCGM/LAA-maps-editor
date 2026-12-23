import QtQuick
import QtTest
import "geom.js" as G

TestCase {
    name: "geom"

    // DM is the format of SeeYou .cup files: DDMM.mmm and DDDMM.mmm, minutes with 3 decimals.
    function test_dm_data() {
        return [
            {tag: "lat", value: 49.344418032563624, lat: true, text: "4920.665N"},
            {tag: "lon", value: 16.735610961914062, lat: false, text: "01644.137E"},
            {tag: "south", value: -(52 + 7.407 / 60), lat: true, text: "5207.407S"},
            {tag: "west", value: -(1 + 14.074 / 60), lat: false, text: "00114.074W"},
            {tag: "minute up", value: 49 + 0.9996 / 60, lat: true, text: "4901.000N"},
            {tag: "degree up", value: 49 + 59.9996 / 60, lat: true, text: "5000.000N"},
            {tag: "lon degree up", value: 16 + 59.9998 / 60, lat: false, text: "01700.000E"},
            {tag: "zero", value: 0, lat: true, text: "0000.000N"},
        ];
    }

    function test_dm(data) {
        var settings = {coordinateFormat: "DM"};
        compare(data.lat ? G.getLat(data.value, settings) : G.getLon(data.value, settings), data.text);
    }
}
