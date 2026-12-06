import QtQuick
import QtTest

Item {
    TrackStatistics {
        id: statistics
    }

    TestCase {
        name: "TrackStatistics"

        function collectTexts(item, texts) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                if (child instanceof Text) {
                    texts.push(child.text);
                }
                collectTexts(child, texts);
            }
            return texts;
        }

        function test_twoDecimals() {
            statistics.tp_count = "3";
            statistics.tp_max_score = "1.15";
            statistics.sg_count = "1";
            statistics.sg_max_score = "2";
            var texts = collectTexts(statistics.contentItem, []);
            verify(texts.indexOf("3.45") >= 0, "turn points value: " + texts);
            verify(texts.indexOf("5.45") >= 0, "total: " + texts);
            verify(texts.indexOf("63.3") >= 0, "turn points percent: " + texts);
            verify(texts.indexOf("36.7") >= 0, "space gates percent: " + texts);
        }
    }
}
