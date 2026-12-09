#ifndef SCREENSHOTSTEPS_H
#define SCREENSHOTSTEPS_H

#include <QObject>
#include <QPointF>
#include <QStringList>

class QQuickWindow;

// For tests: runs the steps in a file one after another, then quits the app with 0, or 1 if a step failed.
// One step per line; empty lines and lines starting with # are ignored.
//   size WIDTH HEIGHT  resize the window
//   wait MS            wait before the next step
//   js EXPRESSION      evaluate a QML expression in the context of the root object, for example app.pages.push(...)
//   shot NAME          save the window to OUTPUT_DIR/NAME.png (default: the current directory);
//                      if a modal dialog is open, save the dialog shown last instead
//   shotwindow NAME EXPR  save the window that EXPR gives (a separate ApplicationWindow) to OUTPUT_DIR/NAME.png
//   mouse KIND EXPR    send mouse input to the window; EXPR gives [x, y] in window coordinates, or [x, y, window]
//                      for another window;
//                      KIND: press, move, release, click, dclick (double click), rclick (right click), wheelup, wheeldown
//   key KEY            press and release KEY, as QKeySequence writes it, for example Ctrl+Z
class ScreenshotSteps : public QObject {
    Q_OBJECT

public:
    ScreenshotSteps(QQuickWindow* window, QObject* rootObject, const QString& outputDir);
    bool load(const QString& stepsFile);
    void start();

private:
    void runNextStep();
    void fail(const QString& message);
    void sendMouse(QQuickWindow* window, const QString& kind, const QPointF& position);

    QQuickWindow* m_window;
    QObject* m_rootObject;
    QString m_outputDir;
    QStringList m_steps;
    int m_next = 0;
    bool m_failed = false;
};

#endif // SCREENSHOTSTEPS_H
