.pragma library

function arrayFromMask (nMask) {
    // nMask must be between -2147483648 and 2147483647
    if (nMask > 0x7fffffff || nMask < -0x80000000) { throw new TypeError("arrayFromMask - out of range"); }
    for (var nShifted = nMask, aFromMask = []; nShifted; aFromMask.push(Boolean(nShifted & 1)), nShifted >>>= 1);
    return aFromMask;
}

function basename(path) {
    return String(path).replace(/.*\/|\.[^.]*$/g, '');
}

function addSlashes(input) {
    return String(input).replace(/\\/g, '\\\\').replace(/"/g, '\\"');
}





function addTimeStrFormat(str) {
    var t = parseInt(str, 10);
    if (t >= 0) {
        var hours = Math.floor(t/3600)
        var minutes = Math.floor((t%3600)/60)
        var seconds = Math.floor(t%60);
        return pad2(hours) + ":" + pad2(minutes) + ":" + pad2(seconds)
    } else {
        return t
    }
}

function pad2(i) {
    if (i < 10) {
        return "0" + i;
    }
    return String(i);
}

function getPolyByCid(cid, poly) {
    for (var i = 0; i < poly.length; i++) {
        var item = poly[i];
        if (item.cid === cid) {
            return item;
        }
    }
}

function getFlagsByIndex(flag_index, value) {
    var mask = (0x1 << flag_index);
    return ((value & mask) === mask);
}



// Distances of the gates of one category with each leg total kept and spread over its gates.
// A leg ends at a known point (turn point or time gate). The organizer sets a rounded distance
// of the leg; the hidden gates in the leg get their share in proportion to the real length, so
// the times at the hidden gates fit the rounded distance. Returns one distance per conn.
function interpolateLegDistances(trk) {
    var conns = trk.conn;
    var result = [];
    var legStart = 0;
    var usedSum = 0; // distance used by the editor since the start
    var knownSum = 0; // rounded distance of the previous known point

    for (var i = 0; i < conns.length; i++) {
        var c = conns[i];
        result.push(c.distance);
        usedSum += (c.distance < 0) ? c.computed_distance : c.distance;

        var flags = (c.flags < 0) ? trk.default_flags : c.flags;
        var known = getFlagsByIndex(0, flags) || getFlagsByIndex(1, flags);
        if (!known) {
            continue;
        }

        // rounding the sum since the start, not each leg, so the rounding errors do not add up
        var target = Math.round(usedSum) - knownSum;
        knownSum = Math.round(usedSum);

        var real = 0;
        var j;
        for (j = legStart; j <= i; j++) {
            real += conns[j].computed_distance;
        }

        if (i > legStart && real > 0) {
            var assigned = 0;
            for (j = legStart; j < i; j++) {
                result[j] = Math.round(conns[j].computed_distance * target / real);
                assigned += result[j];
            }
            result[i] = target - assigned;
        }
        legStart = i + 1;
    }
    return result;
}
