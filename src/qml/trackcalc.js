.pragma library
.import "geom.js" as G
.import "functions.js" as F

// Track geometry of one category, computed from plain JSON (no QML objects), so that it can also run
// in a WorkerScript. The values must stay equal to the ones the map computed while painting before,
// because they are saved as computed_angle and computed_distance and the viewer scores with them.

// Gate line orientation (bearing + 90) of the first conn, toward the second conn.
function firstGateAngle(c, prevItem, item, points, poly) {
    var angle = -1;
    switch (c.type) {
    case "none":
    case "line":
        angle = ((G.getBearingTo(prevItem.lat, prevItem.lon, item.lat, item.lon)+90)%360);
        break;
    case "polyline":
        var selPoly = F.getPolyByCid(c.ptr, poly);
        if (selPoly === undefined) {
            angle = ((G.getBearingTo(prevItem.lat, prevItem.lon, item.lat, item.lon)+90)%360);
        } else {
            var selPolyPoint = selPoly.points[0]
            angle = ((G.getBearingTo(prevItem.lat, prevItem.lon, selPolyPoint.lat, selPolyPoint.lon)+90)%360);
        }
        break;
    case "arc1":
    case "arc2":
        var cw = (c.type === "arc1")
        var center = F.getPtByPid(c.ptr, points);
        if (center !== undefined) {
            var tmp = G.insertMidArc(center.lat, center.lon, item.lat, item.lon, prevItem.lat, prevItem.lon, cw);
            if (tmp.length > 2) {
                var tmpFirst = tmp[0];
                var tmpLast = tmp[tmp.length-1];
                var firstDistance = G.getDistanceTo(tmpFirst[0], tmpFirst[1], item.lat, item.lon);
                var lastDistance = G.getDistanceTo(tmpLast[0], tmpLast[1], item.lat, item.lon);
                if (firstDistance > lastDistance) {
                    angle = ((G.getBearingTo(prevItem.lat, prevItem.lon, tmpFirst[0], tmpFirst[1])+90)%360);
                } else {
                    angle = ((G.getBearingTo(prevItem.lat, prevItem.lon, tmpLast[0], tmpLast[1])+90)%360);
                }
            }
        }
        break;
    }
    return angle;
}

// One leg from prevItem to the point of conn c: its length, the gate angle at its end and the path.
// path holds the points after prevItem, the last one is the conn point; an empty path is not drawn.
// center is the centre of an arc, snapPath the points the snapping uses (start, without the conn point).
function computeLeg(c, prevItem, item, points, poly) {
    var leg = {
        "distance": G.getDistanceTo(item.lat, item.lon, prevItem.lat, prevItem.lon),
        "angle": ((G.getBearingTo(prevItem.lat, prevItem.lon, item.lat, item.lon)+90)%360),
        "path": [],
        "center": undefined,
        "snapPath": []
    };

    switch (c.type) {
    case "line":
        leg.path = [{"lat": item.lat, "lon": item.lon}];
        leg.snapPath = [{"lat": prevItem.lat, "lon": prevItem.lon}, {"lat": item.lat, "lon": item.lon}];
        break;
    case "polyline":
        leg.distance = 0;
        var selPoly = F.getPolyByCid(c.ptr, poly);
        if (selPoly !== undefined) {
            var selPolyPoints = selPoly.points
            var prevPolyItem = {
                "lat": prevItem.lat,
                "lon": prevItem.lon
            }
            leg.snapPath.push(prevPolyItem);
            for (var k = 0; k < selPolyPoints.length; k++) {
                var selPolyItem = selPolyPoints[k];
                leg.path.push({"lat": selPolyItem.lat, "lon": selPolyItem.lon});
                leg.snapPath.push({"lat": selPolyItem.lat, "lon": selPolyItem.lon});
                leg.distance = leg.distance + G.getDistanceTo(selPolyItem.lat, selPolyItem.lon,
                                                              prevPolyItem.lat, prevPolyItem.lon);
                prevPolyItem = selPolyItem;
            }
            leg.distance = leg.distance + G.getDistanceTo(prevPolyItem.lat, prevPolyItem.lon, item.lat, item.lon)
            leg.angle = ((G.getBearingTo(prevPolyItem.lat, prevPolyItem.lon, item.lat, item.lon)+90)%360);
            leg.path.push({"lat": item.lat, "lon": item.lon});
        }
        break;
    case "arc1":
    case "arc2":
        leg.distance = 0;
        var prevArcItem = [prevItem.lat, prevItem.lon];
        var cw = (c.type === "arc1")
        var center = F.getPtByPid(c.ptr, points);
        if (center === undefined) {
            break;
        }
        var tmp = G.insertMidArc(center.lat, center.lon, item.lat, item.lon, prevItem.lat, prevItem.lon, cw);
        if (tmp.length <= 2) {
            break;
        }
        var tmpFirst = tmp[0];
        var tmpLast = tmp[tmp.length-1];
        var firstDistance = G.getDistanceTo(tmpFirst[0], tmpFirst[1], item.lat, item.lon);
        var lastDistance = G.getDistanceTo(tmpLast[0], tmpLast[1], item.lat, item.lon);
        if (firstDistance <= lastDistance) {
            tmp.reverse();
        }
        leg.snapPath.push({"lat": prevItem.lat, "lon": prevItem.lon});
        for (var k = 0; k < tmp.length; k++) {
            var arcItem = tmp[k]
            leg.distance = leg.distance + G.getDistanceTo(arcItem[0], arcItem[1], prevArcItem[0], prevArcItem[1]);
            leg.path.push({"lat": arcItem[0], "lon": arcItem[1]});
            leg.snapPath.push({"lat": arcItem[0], "lon": arcItem[1]});
            prevArcItem = arcItem
        }
        leg.angle = ((G.getBearingTo(prevArcItem[0], prevArcItem[1], item.lat, item.lon)+90)%360);
        leg.distance = leg.distance + G.getDistanceTo(item.lat, item.lon, prevArcItem[0], prevArcItem[1]);
        leg.path.push({"lat": item.lat, "lon": item.lon});
        leg.center = {"lat": G.global_center_lat, "lon": G.global_center_lon};
        break;
    }
    return leg;
}

// The track of one category.
// Returns {start, legs, computed}: start is the first conn point (or undefined), legs the drawn legs in order
// ({idx, start, end, path, center, snapPath, name}; start is undefined when the pen only moves to end),
// computed[i] is {angle, distance} for conn i, or undefined when conn i gets no computed value.
function computeTrack(track, points, poly) {
    var conns = track.conn;
    var result = {
        "start": undefined,
        "legs": [],
        "computed": []
    };
    if ((conns === undefined) || (conns.length === 0)) {
        return result;
    }

    var prevItem = F.getPtByPid(conns[0].pid, points);
    result.start = prevItem;

    if ((conns.length >= 2) && (prevItem !== undefined) && (F.getPtByPid(conns[1].pid, points) !== undefined)) {
        var angle = firstGateAngle(conns[1], prevItem, F.getPtByPid(conns[1].pid, points), points, poly);
        result.computed[0] = {"angle": angle, "distance": 0};
    }

    for (var i = 1; i < conns.length; i++) {
        var c = conns[i];
        var item = F.getPtByPid(c.pid, points);
        if (item === undefined) {
            continue;
        }
        if (prevItem === undefined) {
            result.legs.push({"idx": i, "start": undefined, "end": item, "path": [], "snapPath": []});
            prevItem = item;
            continue;
        }

        var leg = computeLeg(c, prevItem, item, points, poly);
        leg.idx = i;
        leg.start = prevItem;
        leg.end = item;
        leg.name = "track: " + item.name + "-" + prevItem.name;
        result.legs.push(leg);
        result.computed[i] = {"angle": leg.angle, "distance": leg.distance};
        prevItem = item;
    }
    return result;
}

function hasFlag(current, defaults, flag_index) {
    var mask = (0x1 << flag_index);
    if (current < 0) {
        return ((defaults & mask) === mask)
    }
    return ((current & mask) === mask)
}

function circleShape(c, item, radius) {
    var tmp_points = G.insertMidArcByAngle(item.lat, item.lon, 0, Math.PI*2, true, G.distToAngle(radius));
    var points_ll = [];
    for (var k = 0; k < tmp_points.length; k++) {
        var arcPoint = tmp_points[k];
        points_ll.push({"lat": arcPoint[0], "lon": arcPoint[1]})
    }
    var arcPoint = tmp_points[0]
    points_ll.push({"lat": arcPoint[0], "lon": arcPoint[1]})
    return {
        "cid": 1,
        "name": "circle: " + item.name,
        "color": "0000FF",
        "points": points_ll,
        "tid": c.tid
    };
}

function gateShape(c, item, name, radius, backLength, color, computed) {
    var angle = c.angle;
    if (angle < 0) {
        angle = c.computed_angle
        if (computed !== undefined) {
            angle = computed.angle
        }
    }
    var gateA = G.getCoordByDistanceBearing(item.lat, item.lon, (angle)%360, radius)
    var gateB = G.getCoordByDistanceBearing(item.lat, item.lon, (180+angle)%360, radius)
    var gateC = G.getCoordByDistanceBearing(item.lat, item.lon, (270+angle)%360, backLength)
    return {
        "cid": 1,
        "name": "gate: " + name,
        "color": color,
        "points": [
            {"lat": gateA.lat, "lon": gateA.lon},
            {"lat": gateB.lat, "lon": gateB.lon},
            {"lat": gateC.lat, "lon": gateC.lon},
            {"lat": gateA.lat, "lon": gateA.lon}
        ],
        "tid": c.tid
    };
}

// Turn point circles and gate triangles of one category, in the order the map exports them.
// Each item is {cid, name, color, points, tid}.
function trackShapes(track, points, computed) {
    var conns = track.conn;
    var shapes = [];
    if ((conns === undefined) || (conns.length === 0)) {
        return shapes;
    }

    var c = conns[0];
    var prevItem = F.getPtByPid(c.pid, points);
    var radius = (c.radius < 0) ? track.default_radius : c.radius;
    if (hasFlag(c.flags, track.default_flags, 0) && (prevItem !== undefined)) {
        shapes.push(circleShape(c, prevItem, radius));
    }
    if (conns.length < 2) {
        return shapes;
    }

    var item = F.getPtByPid(conns[1].pid, points);
    var show_gate = (c.flags > 1)
    if (c.flags < 0) {
        show_gate = (track.default_flags > 1)
    }
    if (show_gate && (prevItem !== undefined) && (item !== undefined)) {
        shapes.push(gateShape(c, prevItem, item.name, radius, 0.2*radius, "0000ff", computed[0]));
    }

    for (var i = 1; i < conns.length; i++) {
        c = conns[i];
        item = F.getPtByPid(c.pid, points);
        if (item === undefined) {
            continue;
        }
        radius = (c.radius < 0) ? track.default_radius : c.radius;
        if (hasFlag(c.flags, track.default_flags, 0)) {
            shapes.push(circleShape(c, item, radius));
        }
        show_gate = (c.flags > 1)
        if (c.flags < 0) {
            show_gate = (track.default_flags > 1)
        }
        if (show_gate) {
            shapes.push(gateShape(c, item, item.name, radius, 100, "0000FF", computed[i]));
        }
    }
    return shapes;
}

// The track as polygons for the KML and GPX export: the legs, then the circles and gates.
function trackPolygons(trackResult, shapes) {
    var result = [];
    var legs = trackResult.legs;
    for (var i = 0; i < legs.length; i++) {
        var leg = legs[i];
        if (leg.start === undefined) {
            continue;
        }
        var points = [{"lat": leg.start.lat, "lon": leg.start.lon}].concat(leg.path);
        // the first leg starts with the first conn point twice, as the export always had it
        if (result.length === 0) {
            points.unshift({"lat": leg.start.lat, "lon": leg.start.lon});
        }
        result.push({
                        "cid": 1,
                        "name": leg.name,
                        "color": "cc00cc",
                        "points": points
                    });
    }
    return result.concat(shapes);
}

// computed_angle and computed_distance of every conn of every category, as [category][conn] = {angle, distance}.
function computeAll(doc) {
    var result = [];
    for (var i = 0; i < doc.tracks.length; i++) {
        result.push(computeTrack(doc.tracks[i], doc.points, doc.poly).computed);
    }
    return result;
}

// Writes the values of computeAll into the conns of doc. Returns true when a value changed.
function applyComputed(doc, values) {
    var changed = false;
    for (var i = 0; (i < doc.tracks.length) && (i < values.length); i++) {
        var conns = doc.tracks[i].conn;
        var computed = values[i];
        for (var j = 0; (j < conns.length) && (j < computed.length); j++) {
            var item = computed[j];
            if ((item === undefined) || (item === null)) {
                continue;
            }
            if (item.angle !== conns[j].computed_angle) {
                conns[j].computed_angle = item.angle;
                changed = true;
            }
            if (item.distance !== conns[j].computed_distance) {
                conns[j].computed_distance = item.distance;
                changed = true;
            }
        }
    }
    return changed;
}

// The nearest point of the track legs (projection on a segment or an arc centre) within 100 km, or undefined.
function nearestTrackPoint(trackResult, lat, lon) {
    var snapDistance = 100000;
    var nearest = undefined;
    var legs = trackResult.legs;
    for (var i = 0; i < legs.length; i++) {
        var snapPath = legs[i].snapPath;
        for (var k = 1; k < snapPath.length; k++) {
            var a = snapPath[k-1];
            var b = snapPath[k];
            var projPoint = G.projectionPointToLineLatLon(a.lat, a.lon, b.lat, b.lon, lat, lon)
            var tmpDistance = G.getDistanceTo(lat, lon, projPoint[0], projPoint[1])
            if (tmpDistance < snapDistance) {
                snapDistance = tmpDistance;
                nearest = {"lat": projPoint[0], "lon": projPoint[1]};
            }
        }
        var center = legs[i].center;
        if (center !== undefined) {
            var tmpDistance = G.getDistanceTo(lat, lon, center.lat, center.lon)
            if (tmpDistance < snapDistance) {
                snapDistance = tmpDistance;
                nearest = {"lat": center.lat, "lon": center.lon};
            }
        }
    }
    return nearest;
}
