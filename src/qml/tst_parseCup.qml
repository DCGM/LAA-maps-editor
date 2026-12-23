import QtQuick
import QtTest
import "parseCup.js" as Cup

TestCase {
    name: "parseCup"

    property string waypoints: 'name,code,country,lat,lon,elev,style,rwdir,rwlen,freq,desc\r\n'
        + '"Kostel, Drnovice",KD,CZ,4928.282N,01632.806E,350.0m,1,,,,"Church"\r\n'
        + '"South West",SW,,5207.407S,00114.074W,0m,1,,,,""\r\n'

    function test_withTasks() {
        var cup = Cup.parse(waypoints + '-----Related Tasks-----\r\n"Task","Kostel, Drnovice","South West"\r\n');
        compare(cup.waypoints.map((w) => w.Name), ["Kostel, Drnovice", "South West"]);
        compare(cup.waypoints[1].Latitude, -(52 + 7.407 / 60));
        compare(cup.waypoints[1].Longitude, -(1 + 14.074 / 60));
    }

    // A waypoint file without tasks is valid too.
    function test_withoutTasks() {
        var cup = Cup.parse(waypoints);
        compare(cup.waypoints.map((w) => w.Name), ["Kostel, Drnovice", "South West"]);
        compare(cup.tasks, []);
    }
}
