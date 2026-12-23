#ifndef SCREENSHOTSTEPS_H
#define SCREENSHOTSTEPS_H

#include <QElapsedTimer>
#include <QEvent>
#include <QList>
#include <QObject>
#include <QPointF>
#include <QStringList>
#include <QTextStream>
#include <QVariant>

class QQuickItem;
class QQuickWindow;

// For tests: runs the steps in a file one after another, then quits the app with 0, or with 1 at the first failed
// step. The steps of libglacierapp (src/teststeps.h) plus size, shotwindow, mouse and key with modifiers.
// One step per line; empty lines and lines starting with # are ignored. Expressions are QML expressions evaluated
// in the context of the root object. __steps.item(NAME) in an expression gives the first visible item with this id
// or objectName, also inside other QML files, e.g. expect __steps.item("nameField").text === "A".
//   size WIDTH HEIGHT           resize the window
//   wait MS                     wait MS milliseconds
//   waitfor EXPR [TIMEOUT_MS]   wait until EXPR is true; fail after TIMEOUT_MS (default 5000). A number at the end
//                               is the timeout unless an operator stands before it: "count > 5" has none
//   expect EXPR                 fail when EXPR is false; prints the value
//   js EXPR                     evaluate EXPR, for example app.pages.push(...)
//   click NAME                  wait until the item with this id or objectName is visible, then click its center
//   tap X Y                     click at window coordinates
//   hold X Y [MS]               press at window coordinates and release after MS (default 1500)
//   drag X1 Y1 X2 Y2            press at X1 Y1, move to X2 Y2 in ten steps, release
//   type TEXT                   send the key presses of TEXT to the focused item
//   key KEY                     press and release KEY, as QKeySequence writes it, for example Down or Ctrl+Z
//   shot NAME                   save the window to OUTPUT_DIR/NAME.png (default: the current directory);
//                               if a modal dialog is open, save the dialog shown last instead
//   shotwindow NAME EXPR        save the window that EXPR gives (a separate ApplicationWindow) to OUTPUT_DIR/NAME.png
//   mouse KIND EXPR             send mouse input to the window; EXPR gives [x, y] in window coordinates, or
//                               [x, y, window] for another window;
//                               KIND: press, move, release, click, dclick (double click), rclick (right click),
//                               wheelup, wheeldown
class ScreenshotSteps : public QObject {
    Q_OBJECT

public:
    ScreenshotSteps(QQuickWindow* window, QObject* rootObject, const QString& outputDir);
    bool load(const QString& stepsFile);
    void start();

    Q_INVOKABLE QQuickItem* item(const QString& name);

private:
    void runNextStep();
    void runStep(const QString& command, const QString& argument);
    void stepDone();
    void fail(const QString& message);
    void poll(const QString& command, const QString& argument);
    bool evaluate(const QString& expression, QVariant* value, QString* error);
    bool isTrue(const QVariant& value);
    QString valueText(const QVariant& value);
    QQuickItem* findVisibleItem(QQuickItem* parent, const QString& name);
    bool readNumbers(const QString& argument, int count, QList<int>* numbers);
    void sendMouse(QQuickWindow* window, const QString& kind, const QPointF& position);
    void sendMouseEvent(QQuickWindow* window, QEvent::Type type, const QPointF& position, Qt::MouseButton button,
        Qt::MouseButtons held);
    void sendKey(int key, Qt::KeyboardModifiers modifiers, const QString& text);

    QQuickWindow* m_window;
    QObject* m_rootObject;
    QString m_outputDir;
    QStringList m_lines;
    int m_index = 0;
    QElapsedTimer m_stepTimer;
    QString m_lastError;
    ulong m_timestamp = 0;
    QTextStream m_out;
};

#endif // SCREENSHOTSTEPS_H
