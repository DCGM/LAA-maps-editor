import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQml.Models 2.12
import "./components"
import "functions.js" as F

ApplicationWindow {
    id: window;
    width: 300;
    height: 450;
    modality: Qt.ApplicationModal

    //% "Clone track to other tracks"
    title: qsTrId("clone-window-title")

    property variant cupData

    signal tracksUpdated(variant t);

    onCupDataChanged: {
        if (cupData === undefined) {
            return;
        }
        categories.clear();
        sourceCategoriesSelection.clearSelection();

        var trks = cupData.tracks
        for (var i = 0; i < trks.length; i++) {
            var t = trks[i];
            categories.append({"name" : t.name})
        }
    }


    ItemSelectionModel {
        id: sourceCategoriesSelection
        model: categories
    }

    ItemSelectionModel {
        id: destinationCategoriesSelection
        model: categories
    }

    ListModel {
        id: categories;
    }

    ListView {
        id: sourceTable
        anchors.left: parent.left;
        anchors.right: parent.horizontalCenter;
        anchors.top:parent.top;
        anchors.bottom: includePreferences.top;
        model: categories;
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            height: 30;
            width: parent.width
            property bool selected: sourceCategoriesSelection.hasSelection
                                    && sourceCategoriesSelection.isSelected(categories.index(index, 0))
            color: selected ? "#0077cc" : ((index%2 === 0)? "#eee" : "#fff")

            Text {
                text: model.name
                color: selected  ? "#ffffff" : "#000000"
                anchors.fill: parent;
                horizontalAlignment: "AlignLeft"
                anchors.margins: 5
            }
            MouseArea {
                anchors.fill: parent;
                onClicked: {
                    sourceCategoriesSelection.select(categories.index(index,0), ItemSelectionModel.ClearAndSelect)
                }
            }
        }

        ScrollBar.vertical: ScrollBar {}

    }

    ListView {

        id: destinationTable
        anchors.left: parent.horizontalCenter;
        anchors.right: parent.right;
        anchors.top:parent.top;
        anchors.bottom: includePreferences.top;
        model: categories;
        clip: true
        focus: true;
        boundsBehavior: Flickable.StopAtBounds

        property int selStart: 0

        delegate: Rectangle {
            height: 30;
            width: parent.width
            property bool selected: destinationCategoriesSelection.hasSelection
                                    && destinationCategoriesSelection.isSelected(categories.index(index, 0))
            color: selected ? "#0077cc" : ((index%2 === 0)? "#eee" : "#fff")

            Text {
                text: model.name
                color: selected ? "#ffffff" : "#000000"
                anchors.fill: parent;
                horizontalAlignment: "AlignLeft"
                anchors.margins: 5
            }
            MouseArea {
                anchors.fill: parent;

                id: item_mousearea
                onClicked: (mouse) => {
                    if (mouse.modifiers & Qt.ShiftModifier) {
                        // range from the last clicked category, both ends included
                        var a = Math.min(destinationTable.selStart, index);
                        var b = Math.max(destinationTable.selStart, index);
                        for (var i = a; i <= b; i++) {
                            destinationCategoriesSelection.select(categories.index(i,0), ItemSelectionModel.Select)
                        }
                    } else if (mouse.modifiers & Qt.ControlModifier) {
                        destinationCategoriesSelection.select(categories.index(index, 0), ItemSelectionModel.Toggle)
                    } else {
                        destinationCategoriesSelection.select(categories.index(index, 0), ItemSelectionModel.ClearAndSelect)
                    }
                    destinationTable.selStart = index
                }

            }
        }

        ScrollBar.vertical: ScrollBar {}
    }

    CheckBox {
        id: includePreferences;
        anchors.bottom: buttonsRow.top
        anchors.left: parent.left;
        anchors.leftMargin: 3;
        anchors.right: parent.right;
        //% "Including preferences"
        text: qsTrId("clone-window-include-preferences")
    }

    Row {
        id: buttonsRow;
        anchors.right: parent.right
        anchors.bottom: parent.bottom;
        anchors.margins: 5;
        spacing: 5
        Button {
            //% "Ok"
            text: qsTrId("clone-dialog-ok");
            onClicked: {
                if (!sourceCategoriesSelection.hasSelection) {
                    console.error("Clone source is not selected")
                    window.close();
                    return;
                }
                var si = categories.get(sourceCategoriesSelection.selectedRows(0));
                var si_name = si.name;

                var trks = cupData.tracks

                var found = false;
                var src_obj = [];
                for (var i = 0; i < trks.length; i++) {
                    var t = trks[i];

                    if (t.name === si_name) {
                        found = true;
                        src_obj = t;
                        break;
                    }

                }

                if (!found) {
                    console.log("this shouldn't happen - source object not found")
                    return;
                }

                var result = [];

                for (var i = 0; i < trks.length; i++) {
                    var t = trks[i];
                    var tname = t.name;

                    var found = false;
                    for (var d = 0; d < categories.count; d++) {
                        var di = categories.get(d)
                        if (si_name === di.name) { // do not try to replace own category
                            continue;
                        }

                        if (!destinationCategoriesSelection.isSelected(categories.index(d, 0))) {
                            continue;
                        }
                        if (tname === di.name) {
                            var new_obj = F.cloneCategory(src_obj, t, includePreferences.checked);
                            result.push(new_obj)
                            found = true;
                        }

                    }

                    if (!found) {
                        result.push(t)
                    }

                }
                tracksUpdated(result);

                window.close();
            }
        }

        Button {
            //% "Cancel"
            text: qsTrId("clone-dialog-cancel");
            onClicked: {
                window.close();
            }
        }
    }


}
