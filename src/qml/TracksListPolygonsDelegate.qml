import QtQuick
import QtQuick.Controls
import "functions.js" as F
import "./components"


Item {
    id: cell // not "item": inside the Loader below that name is Loader.item
    height: parent ? parent.height : 30
    property variant comboModel
    property variant typeModel
    signal changeModel(int row, string role, variant value);

    property int row
    property string role
    property variant value
    property bool selected: false
    property color textColor: selected ? "white" : "black"
    property int elideMode: Text.ElideRight


    Text {
        width: parent.width
        anchors.margins: 4
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        elide: cell.elideMode
        text: cell.value;
        color: cell.textColor
        visible: (cell.role === "did") || ((cell.role === "score") && !cell.selected)
    }

    Loader { // Initialize text editor lazily to improve performance
        id: cidComboLoader
        //            anchors.fill: parent
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        anchors.margins: 4
        Connections {
            target: cidComboLoader.item
            function onNewCid(cid) {
                changeModel(cell.row, cell.role, cid)
            }
        }

        Connections {
            target: cidComboLoader.item
            function onNewScore(value) {
                changeModel(cell.row, cell.role, value)
            }
        }

        sourceComponent: (cell.role === "cid") ? polygonSelection : ((cell.selected && cell.role === "score") ? polygonScoreText : null)
        Component {
            id: polygonSelection
            ComboBox {
                id: combo
                width: 130;
                textRole: "name"
                model: comboModel

                signal newCid(int cid);
                signal newScore(int value);

                function updateIndex() {
                    for (var i = 0; i < count; i++) {
                        if (model.get(i).cid == cell.value) {
                            currentIndex = i;
                            return;
                        }
                    }
                }

                // the value is already set when the Loader creates the combo box, so there is no change signal
                Component.onCompleted: updateIndex()
                Connections {
                    target: cell
                    function onValueChanged() { combo.updateIndex(); }
                }
                onCountChanged: updateIndex()

                // only a choice of the user changes the data, not setting the index above
                onActivated: (index) => {
                    var it = model.get(index);
                    if (it.cid != cell.value) {
                        newCid(it.cid);
                    }
                }
            }
        }

        Component {
            id: polygonScoreText
            TextInput {
                id: textinput

                signal newCid();
                signal newScore(int value);
                color: cell.textColor
                text: cell.value
                onAccepted: {
                    newScore(parseInt(textinput.text, 10))
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: textinput.forceActiveFocus();
                }
            }

        }
    }



}

