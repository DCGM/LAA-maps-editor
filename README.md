# LAA-maps-editor


[![Copr build status](https://copr.fedorainfracloud.org/coprs/jmlich/laa/package/editor/status_image/last_build.png)](https://copr.fedorainfracloud.org/coprs/jmlich/laa/package/editor/)

Application for designing of navigation competition tasks for purposes of [ppt.laacr.cz](https://ppt.laacr.cz).

![](docs/screenshot.jpg)

The editor creates the track file (`.json`) for a navigation competition: the turn points, the gates of each
category, the prohibited areas, and the scoring values. The viewer evaluates the crews' logger files against
this file.

## The window

- **Map** (left): shows the points, polygons, and the track of the selected category.
- **Tabs** (right):
  - **Points**: all turn points and gates of the competition, shared by every category.
  - **Polygons**: areas and lines, such as prohibited areas or a drawn track.
  - **Tracks**: the track of one category: which points it uses, in which order, and how each is scored.

Points and polygons are shared. A category's track only refers to them, so moving a point moves it in every
category that uses it.

## Start a competition

To start from the default categories, click **File > New**. The defaults come from `editor_defaults.json`.

To start from an earlier competition, which is usually faster:

1. Click **File > Load** (`Ctrl+O`) or **File > Recently opened**, and choose the old file.
2. Click **File > Save as** (`Ctrl+Shift+S`) and save it under a new name.
3. Change the points and tracks.

## Choose a map

Use the **Map** menu:

| Item | Use |
|---|---|
| **OSM Mapnik** | OpenStreetMap, needs internet |
| **Google Roadmap**, **Terrain**, **Satellite**, **Hybrid** | Google maps, need internet |
| **Local** (`Ctrl+2`) | tiles stored on the disk, for work without internet |
| **Custom tile layer** | your own tile server URL with `%(zoom)d`, `%(x)d`, `%(y)d` |
| **Airspace** | airspace overlay, online (skylines.aero) or local |

To lay the official competition map over the base map:

1. Click **File > Load GFW**.
2. Click **Add** and choose the scanned map images. Each image needs a world file (`.gfw`) with the same name
   next to it.
3. Set the **UTM Zone** and **North hemisphere** of the map, then click **Accept**.
4. To show or hide the scanned map, use **Map > Show gfw image**.

## Create points

On the **Points** tab, right-click the table for these actions. They work with the row you right-click, or with all
selected rows if it is one of them:

| Action | What it does |
|---|---|
| **Add point** | adds a point in the center of the map |
| **Add circle** | adds points on a circle around the selected point (radius and count) |
| **Add points (in line)** | adds points in a line from the selected point (distance, angle, count) |
| **Snap to..** | moves the selected point onto the nearest place of the drawn track |
| **Transform to polygon** | makes a polygon from the selected points |
| **Retrieve local name** | names the point after the nearest place, needs internet |
| **Remove points** | removes the selected points |

To change a point, edit **Point name**, **Latitude**, or **Longitude** in the table.

To move a point on the map:

1. Double-click the point on the map to select it.
2. Drag it. A click without a drag doesn't move it.

To import points from another program, click **File > Import** and choose a SeeYou (`.cup`), GPX, or KML file.
The points are added to the current file.

A point that a category's track uses can't be removed. The editor lists the categories; remove the point from
their tracks first.

## Create polygons

Use polygons for prohibited areas, the task area boundary, or a leg drawn as a curve.

- To import a polygon, click **File > Import** and choose a KML or GPX file. A KML `Polygon` becomes a
  closed polygon, a `LineString` an open one.
- To import a flown track as a line, import an IGC file. If the file cannot be read or has no valid GPS fixes, an error is shown and nothing is imported.
- To make a polygon from points, select the points on the **Points** tab and click **Transform to polygon**.

On the **Polygons** tab you can rename a polygon, change its **Color**, and set **Closed**. **Transform to
points** makes points from a polygon.

## Build the track of a category

1. On the **Tracks** tab, choose the category.
2. Right-click the gate table and add points: **Add point**, **Add point before selected**, **Add point after
   selected**, **Append 10 points after selected**, or **Append all points**.
3. For each row, set the columns:

   | Column | Meaning |
   |---|---|
   | **Point** | which point the gate is |
   | **Type** | how the leg from the previous gate is drawn: **Line**, **Mid-point Arc A** or **B** (an arc around the point in **Arc/Poly**), **Polyline** (follows the polygon in **Arc/Poly**), or **None** |
   | **Angle [deg]** | direction of the gate line; -1 means computed from the track |
   | **Time to next point [s]** | extra time added to the leg, for example for a procedure turn |
   | **Radius [m]** | half the gate width, and the turn point circle radius; -1 means the category default |
   | **Flags** | what is scored at this gate (see the next table) |
   | **Min Alt [m]**, **Max Alt [m]** | altitude limits |

   The table also shows **Distance to previous point** and **Distance to start point**.

4. To set the flags, select the rows, right-click them, and choose the flag in the menu. **Reset flags** returns
   the rows to the category default:

   | Flag | Short | Meaning |
   |---|---|---|
   | **Turn Point** | TP | scored when the crew flies through the circle |
   | **Time Gate** | TG | the crossing time is scored |
   | **Space gate** | SG | crossing the gate is scored |
   | **Secret Turn Point**, **Time Gate**, **Space Gate** | sec_tp, sec_tg, sec_sg | the secret version of each type |
   | **Section speed start** / **end** | sss / sse | start and end of a speed section |
   | **Section alt start** / **end** | sas / sae | start and end of an altitude section |
   | **Section space start** / **end** | sws / swe | start and end of a corridor the crew must stay in; its width is the gate radius |

   A gate with only **Space gate** set is a hidden gate. The navigation table leaves it out.

5. To score an area for this category, add it in the polygon table below the gates.

### Category settings

Click **Preferences** above the gate table. It sets the scoring values of the category: points for
time gates, space gates, turn points, markers, and photos, the time gate tolerance, the penalties, the
preparation time, and the defaults for **Radius**, altitudes, and flags.

Check these values against the Sporting Code of the year. The default **Radius** is 225 m for class A and
525 m for classes B and C.

To see how the points of the task add up, click **Statistics** next to it.

### Copy a track to other categories

1. Click **Edit > Clone**.
2. In **Source**, choose the category with the finished track.
3. In **Destination**, choose the categories to copy it to. Shift-click selects a range.
4. To copy the scoring values too, select **Including preferences**.
5. Click **Ok**.

The gates and polygons of the destination categories are replaced. Their names stay.

## Check the track

- **Edit > Show track always** (`Ctrl+T`): shows the track on the map on every tab.
- **Edit > Zoom to points** (`Ctrl+0`): fits all points on the map.
- **Ruler**: right-click the map to turn the ruler on, then drag. It shows the distance in meters and the
  bearing. Right-click again to turn it off.
- Mouse wheel or `Ctrl++` and `Ctrl+-`: zoom. Drag the map to pan.

## Save

- **File > Save** (`Ctrl+S`) writes the `.json` file. If the folder of the file has a `results` subfolder, it
  also writes `results/tucek-settings.csv` with the category settings for the viewer.
- If saving fails, the editor shows an error and keeps your changes as unsaved.
- **Undo** (`Ctrl+Z`) and **Redo** (`Ctrl+Shift+Z`) are in the **Edit** menu. Loading a file clears them.

## Export

Click **File > Export** and choose the format:

| Format | Use |
|---|---|
| **HTML Table** | the navigation table for the task sheet: waypoint, direction, distance, cumulative distance, and extra time. Hidden gates are left out; their distance goes to the next row |
| **KML** | Google Earth |
| **GPX**, **GPX Route** | GPS devices and other programs |
| **See You cup** | SeeYou |

A name typed without the extension gets the extension of the chosen format, also in **Save as**. If a file with
that name exists, the editor asks before it replaces the file.

## Hand the track to the viewer

Copy the `.json` file and its `results` folder to the computer that runs the viewer. The viewer reads the
gates, the polygons, and the category settings from them.

## Keyboard shortcuts

| Keys | Action |
|---|---|
| `Ctrl+O` | Load |
| `Ctrl+S` | Save |
| `Ctrl+Shift+S` | Save as |
| `Ctrl+Z` / `Ctrl+Shift+Z` | Undo / Redo |
| `Ctrl+0` | Zoom to points |
| `Ctrl++` / `Ctrl+-` | Zoom in / out |
| `Ctrl+T` | Show track always |
| `Ctrl+1` / `Ctrl+2` | Map: none / local |
| `Up` / `Down` | In a table, after a click on a row: select the previous / next row |

## Problems

- The log is in `editor.log`: on Linux in `~/.local/share/Brno University of Technology/LAA Maps Editor/`, on
  Windows in the folder you start the editor from. It lists the files you opened and saved, and each change of the
  document. Attach it to a bug report.
- A file that can't be opened shows an error; the document stays as it is. A recent file that can't be opened is
  removed from **File > Recently opened**.
- If the map stays empty, choose another map in the **Map** menu, or **Local** without internet.

## Video tutorials (older version)

* [English](https://www.youtube.com/watch?v=TZaBztunyz8&list=PLiYNqAc3ASPypZ2GrPKNAxaCRBkP3FXtl)
* [Czech](https://www.youtube.com/watch?v=h3TNF4oj7sI&list=PLiYNqAc3ASPzsGdlEkPKGLEHutjCugcvc)

## Translate

Translate with [Transifex](https://explore.transifex.com/dcgm/laa-maps-editor/) into your language.
