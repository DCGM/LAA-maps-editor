import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import cz.mlich
import "parseCup.js" as Cup
import "parser_fn.js" as Parser
import "functions.js" as F
import "geom.js" as G
import "trackcalc.js" as T
import "changelog.js" as ChangeLog
import "./components"

ApplicationWindow {
    id: mainWindow
    // title + filename + modified
    //% "Trajectory Editor"
    title: qsTrId("main-window-title") + " " + ((opened_track_filename.length > 0) ? ("- " + F.basename(opened_track_filename)) : "") + (document_changed ? "*" : "")
    width: 800
    height: 600
    property variant tracks

    // computed_angle and computed_distance are derived from the track, store them when the track changes
    onTracksChanged: {
        if ((tracks === undefined) || (tracks.tracks === undefined)) {
            return;
        }
        var values = T.computeAll(tracks);
        if (T.applyComputed(tracks, values)) {
            cupTextDataTabs.computedData = values;
        }
    }

    // Writes to editor.log what the user did.
    function logChanges(action, before, after) {
        ChangeLog.changes(before, after).forEach(function(line) {
            console.log(action + ": " + line);
        });
    }

    // Every edit of the document goes through here, so it can be undone.
    function setTracks(newTracks) {
        logChanges("Edit", tracks, newTracks);
        history.record(tracks);
        tracks = newTracks;
        document_changed = true;
        map.requestUpdate()
    }

    DocumentHistory {
        id: history
    }

    property string opened_track_filename: "";
    property bool document_changed: false;
    property string tucekSettingsDIR: "results"
    property string tucekSettingsCSV: "tucek-settings.csv"

    onClosing: (close) => {
        if (document_changed) {
            close.accepted = false;
            app_before_close();
        } else {
            config.set("recentFiles", recentlyOpenedFiles.jsonGet())
            close.accepted = true;
        }
    }

    function app_before_close() {

        if (document_changed) {
            confirmUnsavedDialog.action = function() {
                document_changed = false;
                config.set("recentFiles", recentlyOpenedFiles.jsonGet())
                console.log("Quit")
                Qt.quit();
            }

            confirmUnsavedDialog.open();
            return;
        }

        document_changed = false;
        config.set("recentFiles", recentlyOpenedFiles.jsonGet())
        console.log("Quit")
        Qt.quit();

    }

    menuBar: MenuBar {
        Menu {
            //% "&File"
            title: qsTrId("main-file-menu")
            Action {
                //% "&New"
                text: qsTrId("main-file-menu-new")
                onTriggered: {
                    console.log("New")
                    if (document_changed) {
                        confirmUnsavedDialog.action = function() {
                            opened_track_filename = "";
                            loadDefaults();
                        }

                        confirmUnsavedDialog.open();
                        return;
                    }
                    opened_track_filename = "";
                    loadDefaults();
                }

            }
            Action {
                //% "&Load"
                text: qsTrId("main-file-menu-load")
                shortcut: "Ctrl+O";
                onTriggered: {
                    console.log("Load")
                    if (document_changed) {
                        confirmUnsavedDialog.action = function() {
                            loadFileDialog.open();
                        }

                        confirmUnsavedDialog.open();
                        return;
                    }

                    loadFileDialog.open();
                }
            }


            Menu {
                id: recentFilesMenu
                //% "&Recently opened"
                title: qsTrId("main-file-load-recent");
                enabled: recentlyOpenedFiles.count > 0

                Instantiator {
                    model: recentlyOpenedFiles
                    delegate: Action {
                        text: "&"+index + " " + model.file
                        onTriggered: {
                            console.log("Loading " + file)

                            if (document_changed) {
                                confirmUnsavedDialog.action = function() {
                                    console.log("Loading " + file)
                                    loadRecentFile(file);
                                }

                                confirmUnsavedDialog.open();
                                return;
                            }

                            loadRecentFile(file);



                        }
                    }
                    onObjectAdded: (index, object) => recentFilesMenu.insertAction(index, object)
                    onObjectRemoved: (index, object) => recentFilesMenu.removeAction(object)
                }


            }




            Action {
                //% "&Save"
                text: qsTrId("main-file-menu-save")
                shortcut: "Ctrl+S";
                onTriggered: {
                    if (opened_track_filename === "") {
                        saveFileDialog.action = function() {};
                        saveFileDialog.open()
                        return;
                    }

                    console.log("writting " + opened_track_filename)
                    console.log("Save " + opened_track_filename);
                    if (!file_reader.write(Qt.resolvedUrl(opened_track_filename), JSON.stringify(tracks))) {
                        saveErrorDialog.fileName = opened_track_filename;
                        saveErrorDialog.open();
                        return;
                    }
                    document_changed = false;
                    storeTrackSettings_with_dir_check(opened_track_filename);

                }

            }

            Action {
                //% "Save &as..."
                text: qsTrId("main-file-menu-save-as")
                shortcut: "Ctrl+Shift+S";
                onTriggered: {
                    saveFileDialog.action = function() {};
                    saveFileDialog.open()
                }
            }

            Action {
                //% "Load &GFW"
                text: qsTrId("main-file-menu-load-gfw");
                onTriggered: {
                    gfwDialog.show();
                    loadGfwMenuItem.checked = true;
                }
            }

            Action {
                //% "&Import"
                text: qsTrId("main-file-menu-import")
                onTriggered: {
                    console.log("import kml, gpx, cup")
                    importFileDialog.open()
                }
            }

            Action {
                //% "E&xport"
                text: qsTrId("main-file-menu-export")
                onTriggered: {
//                    exportKml("file:///var/www/html/tucek2/export.kml")
//                    exportGpx("file:///var/www/html/tucek2/export.gpx");
                    exportFileDialog.open()
                }

            }
            Action {
                //% "E&xit"
                text: qsTrId("main-file-menu-exit")
                onTriggered: {
                    app_before_close();
                }
            }


        }
        Menu {
            //% "&Edit"
            title: qsTrId("main-edit-menu")
            Action {
                id: undoAction
                //% "Undo"
                text: qsTrId("main-menu-edit-undo")
                shortcut: "Ctrl+Z"
                enabled: history.canUndo
                onTriggered: {
                    var before = tracks;
                    tracks = history.undo(tracks);
                    logChanges("Undo", before, tracks);
                    document_changed = true;
                    map.requestUpdate()
                }
            }
            Action {
                id: redoAction
                //% "Redo"
                text: qsTrId("main-menu-edit-redo")
                shortcut: "Ctrl+Shift+Z"
                enabled: history.canRedo
                onTriggered: {
                    var before = tracks;
                    tracks = history.redo(tracks);
                    logChanges("Redo", before, tracks);
                    document_changed = true;
                    map.requestUpdate()
                }
            }
            Action {
                //% "Clone"
                text: qsTrId("main-menu-edit-clone")
                onTriggered: {
                    cloneDialog.show();
                }
            }
            Action {
                //% "Zoom to points"
                text: qsTrId("main-menu-edit-zoom-to-points")
                onTriggered: {
                    map.pointsInBounds();
                }
                shortcut: "Ctrl+0"
            }
            Action {
                //% "Zoom in"
                text: qsTrId("main-menu-edit-zoom-in")
                shortcut: "Ctrl++";
                onTriggered: {
                    map.zoomIn();
                }
            }
            Action {
                //% "Zoom out"
                text: qsTrId("main-menu-edit-zoom-out")
                shortcut: "Ctrl+-";
                onTriggered: {
                    map.zoomOut();
                }
            }

            Action {
                id: main_menu_edit_show_track_always
                //% "Show track always"
                text: qsTrId("main-menu-edit-show-track-always");
                shortcut: "Ctrl+t"
                checkable: true;

            }

            Action {
                id: main_menu_edit_show_ruler
                //% "Ruler"
                text: qsTrId("main-menu-edit-ruler")
                checkable: true;
                checked: map.showRuler;
                onCheckedChanged: (checked) => {
                  map.showRuler = checked;
                }
            }

            Action {
                id: main_menu_edit_autocenter_point
                //% "Automaticaly snap to center"
                text: qsTrId("main-menu-edit-autocenter")
                checkable: true;
                checked: true;
                onCheckedChanged: (checked) => {
                    map.autocenter = checked;
                }
            }

        }

        Menu {
            //% "&Map"
            title: qsTrId("main-map-menu")
            ActionGroup {
                id: mapTypeExclusive
            }
            ActionGroup {
                id: mapTypeSecondaryExclusive
            }

            Action {
                //% "&None"
                text: qsTrId("main-map-menu-none")
                checkable: true;
                ActionGroup.group: mapTypeExclusive
                onTriggered: {
                    map.url = "";
                    map.url_subdomains = [];
                    map.maxZoomLevel = 19
                    map.attribution = ""
                }
                shortcut: "Ctrl+1"

            }
            Action {
                //% "&Local"
                text: qsTrId("main-map-menu-local")
                checkable: true;
                ActionGroup.group: mapTypeExclusive
                onTriggered: {
                    setLocalPath();
                }
                Component.onCompleted: { // default value
                    checked = true;
                    setLocalPath();

                }
                shortcut: "Ctrl+2"
                function setLocalPath() {
                    var homepath = QStandardPathsHomeLocation+"/Maps/OSM/"
                    var binpath = QStandardPathsApplicationFilePath +"/../Maps/OSM/";
                    map.url_subdomains = [];
                    map.maxZoomLevel = 19
                    map.attribution = ""
                    if (file_reader.is_dir_and_exists_local(binpath)) {
                        console.log("local map " + binpath)
                        map.url = Qt.resolvedUrl("file:///"+binpath) + "%(zoom)d/%(x)d/%(y)d.png"
                    } else if (file_reader.is_dir_and_exists_local(homepath)) {
                        console.log("local map " + homepath)
                        map.url = Qt.resolvedUrl("file:///"+homepath) + "%(zoom)d/%(x)d/%(y)d.png"
                    } else {
                        map.url = "";
                        console.warn("local map not found")
                    }
                }

            }
            Action {
                //% "&OSM Mapnik"
                text: qsTrId("main-map-menu-osm")
                checkable: true;
                ActionGroup.group: mapTypeExclusive
                onTriggered: {
                    map.url = "https://tile.openstreetmap.org/%(zoom)d/%(x)d/%(y)d.png";
                    map.url_subdomains = [];
                    map.maxZoomLevel = 19
                    map.attribution = "&copy; <a href=\"https://www.openstreetmap.org/copyright\">" +
                    "OpenStreetMap</a> contributors"

                }
                shortcut: "Ctrl+3"

            }
            Action {
                //% "Google &Roadmap"
                text: qsTrId("main-map-menu-google-roadmap")
                checkable: true;
                ActionGroup.group: mapTypeExclusive
                onTriggered: {
                    map.url = "https://%(s)d.google.com/vt/lyrs=m@248407269&hl=x-local&x=%(x)d&y=%(y)d&z=%(zoom)d&s=Galileo"
                    map.url_subdomains = ['mt0','mt1','mt2','mt3']
                    map.maxZoomLevel = 19
                    map.attribution = "data &copy; Google"
                }
                shortcut: "Ctrl+4"
            }

            Action {
                //% "Google &Terrain"
                text: qsTrId("main-map-menu-google-terrain")
                checkable: true;
                ActionGroup.group: mapTypeExclusive
                onTriggered: {
                    map.url = "https://%(s)d.google.com/vt/lyrs=t,r&x=%(x)d&y=%(y)d&z=%(zoom)d"
                    map.url_subdomains = ['mt0','mt1','mt2','mt3']
                    map.maxZoomLevel = 19
                    map.attribution = "data &copy; Google"
                }
                shortcut: "Ctrl+5"
            }

            Action {
                //% "Google &Satellite"
                text: qsTrId("main-map-menu-google-satellite")
                ActionGroup.group: mapTypeExclusive
                checkable: true;
                onTriggered: {
                    map.url = 'https://%(s)d.google.com/vt/lyrs=s&x=%(x)d&y=%(y)d&z=%(zoom)d';
                    map.url_subdomains = ['mt0','mt1','mt2','mt3']
                    map.maxZoomLevel = 19
                    map.attribution = "data &copy; Google"
                }
                shortcut: "Ctrl+6"
            }

            Action {
                //% "Google &Hybrid"
                text: qsTrId("main-map-menu-google-hybrid-tile-layer")
                ActionGroup.group: mapTypeExclusive
                checkable: true;
                onTriggered: {
                    map.url = 'https://%(s)d.google.com/vt/lyrs=s,h&x=%(x)d&y=%(y)d&z=%(zoom)d';
                    map.url_subdomains = ['mt0','mt1','mt2','mt3']
                    map.maxZoomLevel = 19
                    map.attribution = "data &copy; Google"
                }
                shortcut: "Ctrl+7"
            }

            Action {
                //% "Custom tile layer"
                text: qsTrId("main-map-menu-custom-tile-layer")
                ActionGroup.group: mapTypeExclusive
                checkable: true;
                onTriggered: {
                    mapurl_dialog.open();
                    map.url_subdomains = [];
                    map.maxZoomLevel = 19
                    map.attribution = ""
                }
                shortcut: "Ctrl+8"
            }

            Action {
                //% "Databáze letišť"
                text: qsTrId("main-map-menu-dl-map")
                ActionGroup.group: mapTypeExclusive
                checkable: true;
                property string homePath: QStandardPathsHomeLocation+"/Maps/DL/"
                property string binPath: QStandardPathsApplicationFilePath +"/../Maps/DL/"
                enabled: file_reader.is_dir_and_exists_local(binPath) || file_reader.is_dir_and_exists_local(homePath)
                onTriggered: {

                    map.url_subdomains = [];
                    map.maxZoomLevel = 19
                    if (file_reader.is_dir_and_exists_local(binPath)) {
                        console.log("local map " + binPath)
                        map.url = Qt.resolvedUrl("file:///"+binPath) + "%(zoom)d/%(x)d/%(y)d.png"
                    } else if (file_reader.is_dir_and_exists_local(homePath)) {
                        console.log("local map " + homePath)
                        map.url = Qt.resolvedUrl("file:///"+homePath) + "%(zoom)d/%(x)d/%(y)d.png"
                    } else {
                        map.url = "";
                        console.warn("local map not found")
                    }

                    map.url_subdomains = []
                    map.maxZoomLevel = 13
                    map.attribution = "&copy; Databáze Letišť"
                }
                shortcut: "Ctrl+9"
            }


            Action {
                //% "Airspace Off"
                text: qsTrId("main-map-menu-airspace-off")
                ActionGroup.group: mapTypeSecondaryExclusive
                checkable: true;
                checked: true;
                onTriggered: {
                    map.airspaceUrl = ""
                    map.mapAirspaceVisible = false;
                    map.airspaceAttribution = ""
                }
            }

            Action {
                //% "Airspace (skylines.aero)"
                text: qsTrId("main-map-menu-airspace-prosoar")
                ActionGroup.group: mapTypeSecondaryExclusive
                checkable: true;
                onTriggered: {
                    map.airspaceUrl = "https://skylines.aero/mapproxy/tiles/1.0.0/airspace+airports/EPSG3857/%(zoom)d/%(x)d/%(y)d.png"
                    map.mapAirspaceVisible = true;
                    map.airspaceAttribution = "&copy; skylines.aero"
                }
            }

            Action {
                //% "Airspace (local)"
                text: qsTrId("main-map-menu-airspace-local")
                ActionGroup.group: mapTypeSecondaryExclusive
                checkable: true;
                onTriggered: {
                    setLocalPath();
                }
                function setLocalPath() {
                    var homepath = QStandardPathsHomeLocation+"/Maps/airspace/tiles/"
                    var binpath = QStandardPathsApplicationFilePath +"/../Maps/airspace/tiles/";
                    map.url_subdomains = [];
                    if (file_reader.is_dir_and_exists_local(binpath)) {
                        map.airspaceUrl = Qt.resolvedUrl("file:///"+binpath) + "%(zoom)d/%(x)d/%(y)d.png"
                        map.mapAirspaceVisible = true;

                    } else if (file_reader.is_dir_and_exists_local(homepath)) {
                        map.airspaceUrl = Qt.resolvedUrl("file:///"+homepath) + "%(zoom)d/%(x)d/%(y)d.png"
                        map.mapAirspaceVisible = true;
                    } else {
                        map.airspaceUrl = "";
                        map.mapAirspaceVisible = false;
                        console.warn("local map not found")
                    }
                    map.airspaceAttribution = ""

                    console.log(map.airspaceUrl)
                }

            }


            Action {
                id: loadGfwMenuItem
                //% "Show &gfw image"
                text: qsTrId("main-map-menu-gfw")
                checkable:  true;
                onTriggered: {
                    if (checked && gfwDialog.wffiles.count == 0) {
                        gfwDialog.show();

                    }

                    console.log("gfw + gif")
                }

            }


        }


        Menu {
            //% "&Help"
            title: qsTrId("main-help-menu")
            Action {
                //% "&About"
                text: qsTrId("main-help-menu-about")
                onTriggered: {
                    aboutDialog.show();
                }
                shortcut: "F1"

            }

        }
    }



    SplitView {
        anchors.fill: parent;

        Rectangle {
            clip:true;
            SplitView.preferredWidth: parent.width/2

            PinchMap {
                id: map;
                anchors.fill: parent;
                wfVisible: loadGfwMenuItem.checked && (!gfwDialog.visible);
                trackModel: tracks
                filterCupData: cupTextDataTabs.currentIndex;
                filterCupCategory: cupTextDataTabs.selectedCategoryIndex;
                showTrackAnyway: main_menu_edit_show_track_always.checked
                onPointselectedFromMap: (pid) => {
                    cupTextDataTabs.pointPidSelectedFromMap = pid;
                }

                onPointMovedFromMap: (new_point) => {
                    document_changed = true;
                    cupTextDataTabs.newPointPosition = new_point;
                }
            }


        }

        CupTextData {
            id: cupTextDataTabs;
            tracksData: tracks
            SplitView.preferredWidth: parent.width/2
            height: parent.height
            mapCenterLat: map.latitude
            mapCenterLon: map.longitude
            showTrackAlways: main_menu_edit_show_track_always.checked
            onPointsUpdated: (p) => {
                var tmp = {
                    "points" : p,
                    "tracks": tracks.tracks,
                    "poly" : tracks.poly,

                }
                setTracks(tmp);
            }
            onPolygonsUpdated: (p) => {
                var tmp = {
                    "points" : tracks.points,
                    "tracks": tracks.tracks,
                    "poly" : p,

                }
                setTracks(tmp);

            }

            onTracksUpdated: (t) => {
                var tmp = {
                    "points" : tracks.points,
                    "tracks": t,
                    "poly" : tracks.poly,

                }
                setTracks(tmp);

            }

            onPointListItemSelected: (pid) => {
                map.pointsSelectedPid = pid;
            }
            onTrackListItemSelected: (tid) => {
                map.tracksSelectedTid = tid;
            }
            onPolyListItemSelected: (cid) => {
                map.polySelectedCid = cid;
            }

            onPointSnap: (pid) => {
                map.snapPoint(pid);
            }

        }

/*
        TracksList {
            tracksData: tracks
            width: 300;
            height: parent.height
        }
*/

    }

    AboutDialog {
        id: aboutDialog;
    }


    GFWDialog {
        id: gfwDialog
        onAccepted: (list) => {
            map.worldfiles = list

        }
        onCanceled: {
            loadGfwMenuItem.checked = false;
        }
    }


    FileReader {
        id: file_reader
    }

    ImageSaver {
        id: image_saver
    }

    TextDialog {
        id: mapurl_dialog;

        //% "Custom map tile configuration"
        title: qsTrId("main-map-dialog-title")

        //% "Enter URL"
        question: qsTrId("main-map-dialog-question")

        text: "https://m3.mapserver.mapy.cz/ophoto-m/%(zoom)d-%(x)d-%(y)d"
        onAccepted: {
            map.url = text;
        }

    }

    MessageDialog {
        id: errorDialog;
        //% "Error"
        title: qsTrId("error-dialog")
        
        onAccepted: {
            Qt.quit();
        }
    }

    FileDialog {
        id: loadFileDialog;
        nameFilters: [
            "Laa Editor data file (*.json)"
        ]
        onAccepted: {
            if (loadRecentFile(String(selectedFile))) {
                recentlyOpenedFiles.tryAppend(String(selectedFile))
            }
        }
    }

    FileDialog {
        id: saveFileDialog;
        nameFilters: [
            "Laa Editor data file (*.json)",
            "All files (*)"
        ]
        defaultSuffix: "json"

        fileMode: FileDialog.SaveFile
        property var action; // function called

        onAccepted: {
            var fileName = selectedFile;
            if (saveFileDialog.selectedNameFilter.index === 0) {
                fileName = F.addExtension(selectedFile, "json");
            }
            confirmOverwrite(selectedFile, fileName, function() {
                saveFileDialog.save(fileName);
            });
        }

        function save(fileName) {
            opened_track_filename = fileName;
            console.log("writting " + opened_track_filename)
            console.log("Save " + opened_track_filename);
            if (!file_reader.write(Qt.resolvedUrl(opened_track_filename), JSON.stringify(tracks))) {
                saveErrorDialog.fileName = opened_track_filename;
                saveErrorDialog.open();
                return;
            }
            document_changed = false;
            recentlyOpenedFiles.tryAppend(String(opened_track_filename))
            storeTrackSettings_with_dir_check(opened_track_filename);

            action();
        }
    }

    // Not a MessageDialog: its Qt Quick implementation leaves the 40 px margins of its buttons out of its width.
    Dialog {
        id: confirmUnsavedDialog;
        //% "Are you sure?"
        title: qsTrId("confirm-unsaved-title")
        anchors.centerIn: Overlay.overlay
        modal: true

        Label {
            //% "Your changes have not been saved."
            text: qsTrId("confirm-usaved-text")
        }

        property var action; // function called on discard and after save (i.e. exit or new)

        standardButtons: Dialog.Save | Dialog.Discard | Dialog.Cancel;
        onAccepted: {
            if (opened_track_filename === "") {
                saveFileDialog.action = action;
                saveFileDialog.open()
                return;
            }
            console.log("writting " + opened_track_filename)
            console.log("Save " + opened_track_filename);
            if (!file_reader.write(Qt.resolvedUrl(opened_track_filename), JSON.stringify(tracks))) {
                saveErrorDialog.fileName = opened_track_filename;
                saveErrorDialog.open();
                return;
            }
            document_changed = false;
            storeTrackSettings_with_dir_check(opened_track_filename);

            action();
        }
        onDiscarded: {
            action();
        }
    }



    // Not a MessageDialog, for the same reason as confirmUnsavedDialog.
    Dialog {
        id: confirmOverwriteDialog
        //% "Replace the file?"
        title: qsTrId("confirm-overwrite-title")
        anchors.centerIn: Overlay.overlay
        width: Math.min(500, Overlay.overlay.width - 40)
        modal: true

        property string fileName
        property var action; // function called when the user agrees

        Label {
            //% "The file %1 already exists. Do you want to replace it?"
            text: qsTrId("confirm-overwrite-text").arg(confirmOverwriteDialog.fileName)
            width: confirmOverwriteDialog.availableWidth
            wrapMode: Text.Wrap
        }

        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: {
            action();
        }
    }

    MessageDialog {
        id: loadErrorDialog
        property string fileName
        //% "Error"
        title: qsTrId("error-dialog")
        //% "Cannot open the file %1. It has been removed from the recently opened files."
        text: qsTrId("load-error-text").arg(fileName)
        buttons: MessageDialog.Ok
    }

    MessageDialog {
        id: importErrorDialog
        //% "Error"
        title: qsTrId("error-dialog")
        buttons: MessageDialog.Ok
    }

    MessageDialog {
        id: saveErrorDialog
        property string fileName
        //% "Error"
        title: qsTrId("error-dialog")
        //% "Cannot save the file %1. Your changes have not been saved."
        text: qsTrId("save-error-text").arg(fileName)
        buttons: MessageDialog.Ok
    }

    FileDialog {
        id: importFileDialog
        nameFilters: [
            "Any supported format (*.cup *.gpx *.kml *.igc)",
            "SeeYou Waypoint file (*.cup)",
            "GPS exchange Format (*.gpx)",
            "Keyhole Markup Language (*.kml)",
            "IGC (*.igc)",
            "All files (*)",
        ]

        onAccepted: {
            var str = String(selectedFile);
            if (str.match(/\.cup$/i)) {
                importCup(selectedFile);
            } else if (str.match(/\.kml$/i)) {
                importKml(selectedFile)
            } else if (str.match(/\.gpx$/i)) {
                importGpx(selectedFile)
            } else if (str.match(/\.igc$/i)) {
                importIgc(selectedFile)
            } else {
                console.error("unsupported file format (please rename file): " + selectedFile)
            }
        }

    }

    FileDialog {
        id: exportFileDialog;
        fileMode: FileDialog.SaveFile

        nameFilters: [
            "Keyhole Markup Language (*.kml)",
            "GPS exchange Format (*.gpx)",
            "GPS exchange Format Route (*.gpx)",
            "See You cup (*.cup)",
            "HTML Table (*.html)",
        ]
        onAccepted: {
            console.log("Export: " + exportFileDialog.selectedNameFilter.index + " "
                        + exportFileDialog.selectedNameFilter.name + " " + selectedFile)
            var exportFunctions = [exportKml, exportGpx, exportGpxRoute, exportCup, exportHtmlTable];
            var extensions = ["kml", "gpx", "gpx", "cup", "html"];
            var index = exportFileDialog.selectedNameFilter.index;
            if (index < 0 || index >= exportFunctions.length) {
                console.error("unsupported file format (please add file extension)"
                              + exportFileDialog.selectedNameFilter.name)
                return;
            }
            var fileName = F.addExtension(selectedFile, extensions[index]);
            confirmOverwrite(selectedFile, fileName, function() {
                exportFunctions[index](fileName);
            });
        }
    }

    CloneDialog {
        id: cloneDialog;
        cupData: tracks
        onTracksUpdated: (t) => {
            var tmp = {
                "points" : tracks.points,
                "tracks": t,
                "poly" : tracks.poly,

            }
            setTracks(tmp);

        }

    }

    ListModel {
        id: recentlyOpenedFiles
        function tryAppend(url) {
            for (var i = 0; i < count; i++) {
                var item = get(i);
                if (item.file === url) {
                    remove(i);
                }
            }
            if (count > 5) {
                remove(0);
            }

            recentlyOpenedFiles.append({"file": url})
        }

        function jsonGet() {
            var arr = []

            for (var i = 0; i < count; i++) {
                var item = get(i);
                arr.push(item.file)
            }

            return JSON.stringify(arr);

        }

        function jsonSet(str) {
            var data = JSON.parse(str);
            for (var i = 0; i < data.length; i++) {
                var fn = data[i];
                if (file_reader.file_exists(fn)) {
                    recentlyOpenedFiles.append({"file": fn})
                }
            }
        }

    }

    ConfigFile {
        id: config
    }


    Component.onCompleted: {
        loadDefaults()

        recentlyOpenedFiles.jsonSet(config.get("recentFiles", "[]"))


//        var default_data_file = "file:///home/jmlich/workspace/tucek/testovaci_data/track.json";
//        var default_data = file_reader.read(Qt.resolvedUrl(default_data_file))
//        tracks = JSON.parse(default_data);

//        var cupFilename = "file:///home/jmlich/Desktop/x.cup"
//        exportCup(cupFilename);

//        var kmlFilename = "file:///home/jmlich/workspace/tucek/data/kml/2013_skutec_final.kml"
//        importKml(kmlFilename);
//        var gpxFilename = "file:///home/imlich/workspace/tucek/docs/2013/soutěže/skutec pro import.gpx"
//        var gpxFilename = "file:///var/www/html/tucek2/x.gpx"
//        importGpx(gpxFilename);

//        map.worldfiles = [{"image":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_0.gif","gfw":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_0.gfw","utmZone":33,"northHemisphere":true},{"image":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_1.gif","gfw":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_1.gfw","utmZone":33,"northHemisphere":true},{"image":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_2.gif","gfw":"file:///home/jmlich/workspace/tucek/data/rokycany/rokycan.Rokycany 2013_dlazdice_0_2.gfw","utmZone":33,"northHemisphere":true}]
//        map.wfVisible = true;

        map.requestUpdate()

    }

    function loadDefaults() {
        document_changed = false;
        var defaults_files = [
                    "file:///" + QStandardPathsApplicationFilePath + "/editor_defaults.json",
                    "file:///" + QStandardPathsApplicationFilePath + "/../share/editor/editor_defaults.json",
                    "qrc:/editor_defaults.json",
                ];

        var selected_default;
        defaults_files.forEach(function(defaults_file) {
            if (file_reader.file_exists(Qt.resolvedUrl(defaults_file))) {
                selected_default = Qt.resolvedUrl(defaults_file)
            }
        })

        if (selected_default === undefined) {
            console.log("Error: cannot load defaults");
            //% "Cannot load defaults"
            errorDialog.text = qsTrId("error-defaults-file") + "\neditor_defaults.json";
            errorDialog.open();
            return;
        }
        tracks = JSON.parse(file_reader.read(Qt.resolvedUrl(selected_default)))
        history.clear();

        map.requestUpdate()

    }

    // A file that cannot be read or parsed is removed from the recently opened files; the document stays as it is.
    // Returns false then.
    function loadRecentFile(file) {
        var loaded;
        try {
            loaded = JSON.parse(file_reader.read(Qt.resolvedUrl(file)));
        } catch (e) {
            console.warn("Cannot load " + file + ": " + e.message);
            for (var i = recentlyOpenedFiles.count - 1; i >= 0; i--) {
                if (recentlyOpenedFiles.get(i).file === file) {
                    recentlyOpenedFiles.remove(i);
                }
            }
            config.set("recentFiles", recentlyOpenedFiles.jsonGet())
            loadErrorDialog.fileName = file;
            loadErrorDialog.open();
            return false;
        }
        document_changed = false;
        opened_track_filename = file;
        console.log("Open " + file);
        tracks = loaded;
        history.clear();
        map.requestUpdate()
        return true;
    }

    function importCup(filename) {
        if (!file_reader.file_exists(Qt.resolvedUrl(filename))) {
            console.log("file not exists "+ filename);
            return;
        }

        var cupData = Cup.parse(file_reader.read(Qt.resolvedUrl(filename)));

        var wpts = cupData.waypoints;

        var newArr = tracks.points.slice();
        var maxPid = 0;
        var i = 0;
        for (i = 0; i < newArr.length; i++) {
            var item = newArr[i];
            maxPid = Math.max(item.pid, maxPid);
        }

        for (i = 0; i < wpts.length; i++) {
            var wpt = wpts[i];
            newArr.push({
                            "pid": maxPid+ 1 +i,
                            "name": wpt.Name,
                            "lat": wpt.Latitude,
                            "lon": wpt.Longitude,
                        })
        }

        var tmp = {
            "points" : newArr,
            "tracks": tracks.tracks,
            "poly" : tracks.poly,

        }
        setTracks(tmp);

    }

    function importKml(filename) {
        if (!file_reader.file_exists(Qt.resolvedUrl(filename))) {
            console.log("file not exists "+ filename);
            return;
        }

        var json = kmlConv.kmlToJSONString(Qt.resolvedUrl(filename))
        var kml = JSON.parse(json);

        var kmlpts = kml.points;


        var newPoints = tracks.points.slice();
        var maxPid = 0;
        var i = 0;
        var item;
        for (i = 0; i < newPoints.length; i++) {
            item = newPoints[i];
            maxPid = Math.max(item.pid, maxPid);
        }


        for (i = 0; i < kmlpts.length; i++) {
            item = kmlpts[i];
            newPoints.push({
                            "pid": maxPid+ 1 +i,
                            "name": item.name,
                            "lat": item.lat,
                            "lon": item.lon,
                        })
        }

        var newPoly = tracks.poly.slice();
        var maxCid = 0;
        for (i = 0; i < newPoly.length; i++) {
            item = newPoly[i];
            maxCid = Math.max(item.cid, maxCid);
        }

        var kmlpoly = kml.poly;
        for (i = 0; i < kmlpoly.length; i++) {
            var kmlPolyItem = kmlpoly[i];
            var newPolyItem = {"cid": maxCid+1+i,
                        "name": kmlPolyItem.name,
                        "color": kmlPolyItem.color,
                        "points" : kmlPolyItem.points,
                        "closed": (kmlPolyItem.closed === true),
                    }
            newPoly.push(newPolyItem)

        }

        var tmp = {
            "points" : newPoints,
            "poly" : newPoly,
            "tracks": tracks.tracks,
        }
        setTracks(tmp);

    }

    function importGpx(filename) {
        if (!file_reader.file_exists(Qt.resolvedUrl(filename))) {
            console.log("file not exists "+ filename);
            return;
        }

        var json = gpxConv.gpxToJSONString(Qt.resolvedUrl(filename))
        var gpx= JSON.parse(json);


        var kmlpts = gpx.points;

        var newPoints = tracks.points.slice();
        var maxPid = 0;
        var i = 0;
        var item;
        for (i = 0; i < newPoints.length; i++) {
            item = newPoints[i];
            maxPid = Math.max(item.pid, maxPid);
        }


        for (i = 0; i < kmlpts.length; i++) {
            item = kmlpts[i];
            newPoints.push({
                            "pid": maxPid+ 1 +i,
                            "name": item.name,
                            "lat": item.lat,
                            "lon": item.lon,
                        })
        }

        var newPoly = tracks.poly.slice();
        var maxCid = 0;
        for (i = 0; i < newPoly.length; i++) {
            item = newPoly[i];
            maxCid = Math.max(item.cid, maxCid);
        }

        var kmlpoly = gpx.poly;
        for (i = 0; i < kmlpoly.length; i++) {
            var kmlPolyItem = kmlpoly[i];
            var newPolyItem = {"cid": maxCid+1+i,
                        "name": kmlPolyItem.name,
                        "color": kmlPolyItem.color,
                        "points" : kmlPolyItem.points,
                        "closed": false,
                    }
            newPoly.push(newPolyItem)

        }

        var tmp = {
            "points" : newPoints,
            "poly" : newPoly,
            "tracks": tracks.tracks,
        }
        setTracks(tmp);



    }


    function exportKml(filename) {
        var str;
        str="<?xml version=\"1.0\" encoding=\"UTF-8\"?> <!-- Generator: LAA Editor--> <kml xmlns='http://earth.google.com/kml/2.1'><Document><Folder><name>"+F.basename(filename)+"</name><open>1</open>";


        var points = tracks.points;
        var item;

        if (points.length > 0) {
            item = points[0]
            str += "<LookAt><longitude>"+item.lon+"</longitude> <latitude>"+item.lat+"</latitude> <altitude>0</altitude><range>3000,000000000000000000</range> <tilt>45</tilt> <heading>0</heading> </LookAt>"
        }
        for (var i = 0; i < points.length; i++) {
            item = points[i];
            str += "<Placemark>
  <name>"+item.name+"</name>
  <Point>
    <extrude>0</extrude>
    <altitudeMode>clampToGround</altitudeMode>
    <coordinates>"+item.lon+","+item.lat+"</coordinates>
  </Point>
</Placemark>"


        }

        var poly = tracks.poly;
        for (var i = 0; i< poly.length; i++) {
            item = poly[i];
            var coordStr = "";
            var color = item.color;
            if (color.length === 6) {
                color = "FF" + color;
            }

            var polyPoints = item.points;
            for (var j = 0; j < polyPoints.length; j++) {
                var polyPoint = polyPoints[j];
                coordStr += polyPoint.lon + "," + polyPoint.lat + "
"
            }

            str += "<Placemark>
  <name>"+item.name+"</name>
  <Style>
    <LineStyle>
      <color>"+color+"</color>
      <width> 4 </width>
    </LineStyle>
  </Style>
  <LinearRing>
    <extrude>0</extrude>
    <tessellate>0</tessellate>
    <coordinates>"+coordStr+"</coordinates>
  </LinearRing>
</Placemark>
"

        }

        var poly = map.polygonCache;
        for (var i = 0; i< poly.length; i++) {
            item = poly[i];
            var coordStr = "";
            var color = item.color;
            if (color.length === 6) {
                color = "FF" + color;
            }

            var polyPoints = item.points;
            for (var j = 0; j < polyPoints.length; j++) {
                var polyPoint = polyPoints[j];
                coordStr += polyPoint.lon + "," + polyPoint.lat + "
"
            }

            str += "<Placemark>
  <name>"+item.name+"</name>
  <Style>
    <LineStyle>
      <color>"+color+"</color>
      <width> 4 </width>
    </LineStyle>
  </Style>
  <LineString>
    <extrude>0</extrude>
    <tessellate>0</tessellate>
    <coordinates>"+coordStr+"</coordinates>
  </LineString>
</Placemark>
"

        }


        str += "</Folder></Document></kml>";

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);



    }

    function exportGpx(filename) {
        var str ="";
        str += "<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<gpx
  version=\"1.0\"
  creator=\"LAA Editor - http://www.laa.cz\"
  xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\"
  xmlns=\"http://www.topografix.com/GPX/1/0\"
  xsi:schemaLocation=\"http://www.topografix.com/GPX/1/0 http://www.topografix.com/GPX/1/0/gpx.xsd\">
"
        var points = tracks.points;

        for (var i = 0; i < points.length; i++) {
            var item = points[i];
            str += "<wpt lat=\""+item.lat+"\" lon=\""+item.lon+"\">
  <ele>0.000000</ele>
  <name>"+item.name+"</name>
  <cmt>"+item.name+"</cmt>
  <desc>"+item.name+"</desc>
</wpt>
"
        }


        var poly = tracks.poly;
        for (var i = 0; i< poly.length; i++) {
            var item = poly[i];

            str += "<trk><name>"+item.name+"</name><trkseg>"


            var polyPoints = item.points;
            for (var j = 0; j < polyPoints.length; j++) {
                var polyPoint = polyPoints[j];
                str +="<trkpt lat=\"" + polyPoint.lat + "\" lon=\""+polyPoint.lon+"\">
  <ele>0</ele>
  <time>1970-01-01T00:00:01Z</time>
</trkpt>"
            }
            str += "</trkseg></trk>"
        }

        var poly = map.polygonCache;
        for (var i = 0; i< poly.length; i++) {
            var item = poly[i];
            str += "<trk><name>"+item.name+"</name><trkseg>"

            var polyPoints = item.points;
            for (var j = 0; j < polyPoints.length; j++) {
                var polyPoint = polyPoints[j];
                str +="<trkpt lat=\"" + polyPoint.lat + "\" lon=\""+polyPoint.lon+"\">
  <ele>0</ele>
  <time>1970-01-01T00:00:01Z</time>
</trkpt>"
            }
            str += "</trkseg></trk>"

        }

        str += "</gpx>"

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);

    }

    function exportGpxRoute(filename) {
        var str ="";
        str += "<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<gpx>
<rte xmlns=\"http://www.topografix.com/GPX/1/1\">
"
        var points = tracks.points;

        for (var tidx = 0; tidx < tracks.tracks.length; tidx++) {
            var trk = tracks.tracks[tidx];
            var conn = trk.conn
            var point;

            if (conn.length > 0) { // export first non empty track
                for (var i = 0; i < conn.length; i++) {
                    point = F.getPtByPid(conn[i].pid , points);
                    if (point === undefined) {
                        continue;
                    }

                    str += "<rtept lat=\""+point.lat+"\" lon=\""+point.lon+"\">"
                    str += "<name>"+point.name+"</name>"
                    str += "<cmt>"+point.name+"</cmt>"
                    str += "<desc>"+point.name+"</desc>"
                    str += "</rtept>\n"
                }
                break;
            }
        }


        str += "</rte></gpx>"

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);

    }


    function exportCup(filename) {
        var str ="";
        var i = 0;
        str += "name,code,country,lat,lon,elev,style,rwdir,rwlen,freq,desc\r\n"

        var points = tracks.points;

        for (i = 0; i < points.length; i++) {
            var item = points[i];

            str += "\"" + F.addSlashes(item.name) + "\",PT" + item.pid + ",,"
                    + G.getLat(item.lat,{coordinateFormat: "DM"}) + ","
                    + G.getLon(item.lon,{coordinateFormat: "DM"}) + ",-100000000.0m,1,,,,\""+F.addSlashes(item.name)+"\"\r\n";
        }

        str += "-----Related Tasks-----\r\n"

        for (var tidx = 0; tidx < tracks.tracks.length; tidx++) {
            var trk = tracks.tracks[tidx];
            var conn = trk.conn
            var point;

            if (conn.length > 0) {

                str += "\""+F.addSlashes(trk.name)+"\"";
                point = F.getPtByPid(conn[0].pid , points);
                if (point !== undefined) {
                    str += ",\"" + F.addSlashes(point.name) + "\""
                }

                for (i = 0; i < conn.length; i++) {
                    point = F.getPtByPid(conn[i].pid , points)
                    if (point !== undefined) {
                        str += ",\"" + F.addSlashes(point.name) + "\""
                    }
                }
                point = F.getPtByPid(conn[conn.length-1].pid , points);
                if (point !== undefined) {
                    str += ",\"" + F.addSlashes(point.name) + "\""
                }
                str += "\r\n";

                for (i = 0; i < conn.length; i++) {
                    var c = conn[i]
                    str += "ObsZone="+(i+1)+",Style=2,R1=" + ((c.radius < 0) ? trk.default_radius : c.radius) +"m,A1=180,Line=1\r\n"
                }
            }
        }

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);

    }

    function exportHtmlTable(filename) {
        var str ="";
        str += "<!DOCTYPE html>\n<html>\n<head>\n<meta charset=\"utf-8\">\n<title>" + qsTr("Navigation Table") + "</title>\n";
        str += "<style>\n";
        str += "body { font-family: sans-serif; }\n";
        str += "table { border-collapse: collapse; width: 100%; margin-bottom: 20px; }\n";
        str += "th, td { border: 1px solid black; padding: 8px; text-align: left; }\n";
        str += "th { background-color: #f2f2f2; }\n";
        str += "th:nth-child(2), td:nth-child(2),\n";
        str += "th:nth-child(3), td:nth-child(3),\n";
        str += "th:nth-child(4), td:nth-child(4),\n";
        str += "th:nth-child(5), td:nth-child(5) {\n";
        str += "    width: 1%; white-space: nowrap;\n";
        str += "}\n";
        str += "</style>\n";
        str += "</head>\n<body>\n";

        var points = tracks.points;

        for (var tidx = 0; tidx < tracks.tracks.length; tidx++) {
            var trk = tracks.tracks[tidx];
            var conns = trk.conn;

            if (conns.length > 0) {
                str += "<h2>" + F.addSlashes(trk.name) + "</h2>\n";
                str += "<table>\n";
                str += "<tr><th>" + qsTr("Waypoint") + "</th><th>" + qsTr("Direction") + "</th><th>" + qsTr("Distance") + "</th><th>" + qsTr("Cumulative Dist.") + "</th><th>" + qsTr("Extra Time") + "</th><th>" + qsTr("Notes") + "</th></tr>\n";

                var rows = F.navigationTableRows(trk, points, T.computeTrack(trk, points, tracks.poly).legs);
                for (var i = 0; i < rows.length; i++) {
                    var row = rows[i];
                    var displayDirection = (row.direction < 0) ? "" : Math.round(row.direction) + "°";
                    var displayAddTime = row.addTime > 0 ? F.addTimeStrFormat(row.addTime) : "";

                    str += "<tr>";
                    str += "<td>" + F.addSlashes(row.name) + "</td>";
                    str += "<td>" + displayDirection + "</td>";
                    str += "<td>" + Math.round(row.distance) + "</td>";
                    str += "<td>" + Math.round(row.cumulativeDistance) + "</td>";
                    str += "<td>" + displayAddTime + "</td>";
                    str += "<td></td>";
                    str += "</tr>\n";
                }
                str += "</table>\n";
            }
        }

        str += "</body>\n</html>";

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);
    }



    function importIgc(filename) {
        if (!igcFile.load(file_reader.toLocal(filename))) {
            //% "Cannot open the file %1. Nothing was imported."
            importErrorDialog.text = qsTrId("import-igc-open-error-text").arg(file_reader.toLocal(filename));
            importErrorDialog.open();
            return;
        }

        var newArr = tracks.poly.slice();
        var maxCid = 0;
        for (var i = 0; i < newArr.length; i++) {
            var item = newArr[i];
            maxCid = Math.max(item.cid, maxCid);
        }

        var newPoints = [];
        var count = igcFile.count;
        for (var i = 0; i < count; i++) {
            var item = igcFile.get(i)
            if (item.valid === "true") {
                newPoints.push({"lat": parseFloat(item.lat), "lon": parseFloat(item.lon)})
            }
        }
        if (newPoints.length === 0) {
            //% "The file %1 has no valid GPS fixes. Nothing was imported."
            importErrorDialog.text = qsTrId("import-igc-no-fixes-text").arg(file_reader.toLocal(filename));
            importErrorDialog.open();
            return;
        }

        var newPoly = {
            "cid": maxCid+1,
            "name": F.basename(filename),
            "color": "0000FF",
            "points" : newPoints,
            "closed": false,
        }

        newArr.push(newPoly)


        var tmp = {
            "points" : tracks.points,
            "tracks": tracks.tracks,
            "poly" : newArr,

        }
        setTracks(tmp);


    }

    IgcFile {
        id: igcFile;
    }

    KmlJsonConvertor {
        id: kmlConv
    }
    GpxJsonConvertor {
        id: gpxConv
    }


    // The file dialog asks before it replaces the file it returns, but not the file with the added extension.
    function confirmOverwrite(dialogFile, fileName, write) {
        if (String(fileName) !== String(dialogFile) && file_reader.file_exists(fileName)) {
            confirmOverwriteDialog.fileName = file_reader.toLocal(fileName);
            confirmOverwriteDialog.action = write;
            confirmOverwriteDialog.open();
            return;
        }
        write();
    }

    function storeTrackSettings_with_dir_check(opened_track_filename) {
        var tucekDir = file_reader.dirname_local(opened_track_filename) + "/" + tucekSettingsDIR;
        var tucekFile = "file://" + tucekDir + "/" + tucekSettingsCSV;
        if (file_reader.is_dir_and_exists_local(tucekDir)) {
            console.log("writing "+ tucekFile);
            storeTrackSettings(Qt.resolvedUrl(tucekFile));
        } else {
            console.log("Directory "+ tucekDir+" not exists")
        }
    }

    function storeTrackSettings(filename) {
        var str = "";
        var trks = tracks.tracks
        var points = tracks.points;
        var polys = tracks.poly;
        for (var i = 0; i < trks.length; i++) {
            var trk = trks[i]
            var category_name = F.addSlashes(trk.name)
            str += "\"" + category_name + "\";";
            str += "\"" + trk.alt_penalty + "\";";
            str += "\"" + trk.gyre_penalty + "\";";
            str += "\"" + trk.marker_max_score + "\";";
            str += "\"" + trk.oposite_direction_penalty + "\";";
            str += "\"" + trk.out_of_sector_penalty + "\";";
            str += "\"" + trk.photos_max_score + "\";";
            str += "\"" + trk.speed_penalty + "\";";
            str += "\"" + trk.tg_max_score + "\";";
            str += "\"" + trk.tg_penalty + "\";";
            str += "\"" + trk.tg_tolerance + "\";";
            str += "\"" + trk.time_window_penalty + "\";";
            str += "\"" + trk.time_window_size + "\";";
            str += "\"" + trk.tp_max_score + "\";";
            str += "\"" + trk.speed_tolerance + "\";";
            str += "\"" + trk.sg_max_score + "\";";
            str += "\"" + ((trk.preparation_time !== undefined) ? trk.preparation_time : 0) + "\";";
            str += "\"" + trk.speed_max_score + "\";";

            //            str += "\n";
            //            str += "\"" + category_name + "___PART2" +"\";";

            var conns = trk.conn;


            for (var j = 0; (j < conns.length); j++) {
                var c = conns[j];

                var pt = F.getPtByPid(c.pid, points)

                //                console.log(JSON.stringify(pt))
                str += "\"" + ((c.flags < 0) ? trk.default_flags : c.flags ) + "\";";
                str += "\"" + ((c.angle < 0) ? c.computed_angle : c.angle) + "\";";
                str += "\"" + ((c.distance < 0) ? c.computed_distance : c.distance) + "\";";
                str += "\"" + ((c.addTime < 0) ? trk.default_addTime : c.addTime) + "\";";
                str += "\"" + ((c.radius < 0) ? trk.default_radius : c.radius) + "\";";
                str += "\"" + ((c.alt_max < 0) ? trk.default_alt_max : c.alt_max) + "\";";
                str += "\"" + ((c.alt_min < 0) ? trk.default_alt_min : c.alt_min) + "\";";
                str += "\"" + ((pt !== undefined) ? F.addSlashes(pt.name) : "") + "\";";
            }



            var section_speed_start_pid = -1;
            var section_alt_start_pid = -1;
            var section_space_start_pid = -1;
            var sections = [];

            for (var j = 0; j < conns.length; j++) {
                var c = conns[j];

                var flags = ((c.flags < 0) ? trk.default_flags : c.flags );
                var section_speed_start = F.getFlagsByIndex(7, flags)
                var section_speed_end   = F.getFlagsByIndex(8, flags)
                var section_alt_start   = F.getFlagsByIndex(9, flags)
                var section_alt_end     = F.getFlagsByIndex(10, flags)
                var section_space_start = F.getFlagsByIndex(11, flags)
                var section_space_end   = F.getFlagsByIndex(12, flags)

                if (section_speed_end && (section_speed_start_pid >= 0)) {
                    var item = {
                        "start": section_speed_start_pid,
                        "end": c.pid,
                        "type":
                        //% "speed"
                        qsTrId("section-type-speed")
                    }
                    sections.push(item);
                    section_speed_start_pid = -1;
                }

                if (section_alt_end && (section_alt_start_pid >= 0)) {
                    var item = {
                        "start": section_alt_start_pid,
                        "end": c.pid,
                        "type":
                        //% "altitude"
                        qsTrId("section-type-altitude")
                    }
                    sections.push(item);
                    section_alt_start_pid = -1;
                }

                if (section_space_end && (section_space_start_pid >= 0)) {
                    var item = {
                        "start": section_space_start_pid,
                        "end": c.pid,
                        "type":
                        //% "space"
                        qsTrId("section-type-space")
                    }
                    sections.push(item);
                    section_space_start_pid = -1;
                }

                if (section_speed_start) {
                    section_speed_start_pid = c.pid;
                }
                if (section_alt_start) {
                    section_alt_start_pid = c.pid;
                }
                if (section_space_start) {
                    section_space_start_pid = c.pid;
                }


            }

            str += "\n";
            str += "\"" + category_name + "___sections" +"\";";


            for (var j = 0; j < sections.length; j++) {
                var section = sections[j];
                var pt_start = F.getPtByPid(section.start, points)
                var pt_end = F.getPtByPid(section.end, points)

                var start_name = (pt_start !== undefined) ? F.addSlashes(pt_start.name) : "";
                var end_name = (pt_end !== undefined) ? F.addSlashes(pt_end.name) : "";
                str += "\"" + section.type + "\";\"" + section.start + "\";\"" + start_name + "\";";
                str += "\"" + section.end + "\";\"" + end_name + "\";"
            }


            var poly = trk.poly;

            str += "\n";
            str += "\"" + category_name + "___polygons" +"\";";
            for (var j = 0; j < poly.length; j++) {
                var poly_info = poly[j];
                var poly_data = F.getPolyByCid(poly_info.cid, polys);
                if (poly_data === undefined) {
                    continue;
                }
                str += "\"" + poly_data.name +"\";"
                str += "\"" + poly_info.score +"\";"
            }


            str += "\n";

        }
        str += ""

        console.log("writing " + filename)
        file_reader.write(Qt.resolvedUrl(filename), str);

    }





}
