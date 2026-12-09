#include "screenshotsteps.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QIcon>
#include <QImage>
#include <QKeyEvent>
#include <QKeySequence>
#include <QMouseEvent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlError>
#include <QQmlExpression>
#include <QQuickWindow>
#include <QTextStream>
#include <QTimer>
#include <QWheelEvent>

ScreenshotSteps::ScreenshotSteps(QQuickWindow* window, QObject* rootObject, const QString& outputDir)
    : QObject(window)
    , m_window(window)
    , m_rootObject(rootObject)
    , m_outputDir(outputDir.isEmpty() ? QDir::currentPath() : outputDir)
{
}

bool ScreenshotSteps::load(const QString& stepsFile)
{
    QFile file(stepsFile);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "Screenshot steps: cannot open" << stepsFile;
        return false;
    }
    QTextStream in(&file);
    while (!in.atEnd()) {
        const QString line = in.readLine().trimmed();
        if (!line.isEmpty() && !line.startsWith(QLatin1Char('#'))) {
            m_steps.append(line);
        }
    }
    return true;
}

void ScreenshotSteps::start()
{
    QDir().mkpath(m_outputDir);

    // Without a desktop session there is no icon theme, and Qt searches only :/icons.
    QIcon::setThemeSearchPaths(QIcon::themeSearchPaths() << QStringLiteral("/usr/share/icons"));
#if QT_VERSION >= QT_VERSION_CHECK(5, 12, 0)
    QIcon::setFallbackThemeName(QStringLiteral("breeze"));
#endif

    QTimer::singleShot(0, this, &ScreenshotSteps::runNextStep);
}

void ScreenshotSteps::runNextStep()
{
    if (m_next >= m_steps.size()) {
        QCoreApplication::exit(m_failed ? 1 : 0);
        return;
    }
    const QString line = m_steps.at(m_next);
    m_next++;

    const QString command = line.section(QLatin1Char(' '), 0, 0);
    const QString argument = line.section(QLatin1Char(' '), 1).trimmed();
    int delay = 0;

    if (command == QLatin1String("size")) {
        const int width = argument.section(QLatin1Char(' '), 0, 0).toInt();
        const int height = argument.section(QLatin1Char(' '), 1, 1).toInt();
        m_window->resize(width, height);
    } else if (command == QLatin1String("wait")) {
        delay = argument.toInt();
    } else if (command == QLatin1String("js")) {
        QQmlExpression expression(qmlContext(m_rootObject), m_rootObject, argument);
        expression.evaluate();
        if (expression.hasError()) {
            fail("js failed: " + argument + " " + expression.error().toString());
        }
    } else if (command == QLatin1String("shot")) {
        const QString path = m_outputDir + QLatin1Char('/') + argument + QLatin1String(".png");
        QQuickWindow* window = qobject_cast<QQuickWindow*>(QGuiApplication::modalWindow());
        if (window == nullptr) {
            window = m_window;
        }
        if (!window->grabWindow().save(path)) {
            fail("cannot save " + path);
        }
    } else if (command == QLatin1String("shotwindow")) {
        const QString name = argument.section(QLatin1Char(' '), 0, 0);
        const QString windowExpression = argument.section(QLatin1Char(' '), 1);
        const QString path = m_outputDir + QLatin1Char('/') + name + QLatin1String(".png");
        QQmlExpression expression(qmlContext(m_rootObject), m_rootObject, windowExpression);
        QQuickWindow* window = qobject_cast<QQuickWindow*>(expression.evaluate().value<QObject*>());
        if (window == nullptr) {
            fail("shotwindow: not a window: " + windowExpression + " " + expression.error().toString());
        } else if (!window->grabWindow().save(path)) {
            fail("cannot save " + path);
        }
    } else if (command == QLatin1String("mouse")) {
        const QString kind = argument.section(QLatin1Char(' '), 0, 0);
        const QString positionExpression = argument.section(QLatin1Char(' '), 1);
        QQmlExpression expression(qmlContext(m_rootObject), m_rootObject, positionExpression);
        const QVariantList xy = expression.evaluate().toList();
        if (expression.hasError() || xy.size() < 2) {
            fail("mouse: bad position: " + positionExpression + " " + expression.error().toString());
        } else {
            // an optional third value is the window to send to (a separate ApplicationWindow)
            QQuickWindow* target = (xy.size() > 2) ? qobject_cast<QQuickWindow*>(xy.at(2).value<QObject*>()) : m_window;
            if (target == nullptr) {
                fail("mouse: the third value is not a window: " + positionExpression);
            } else {
                sendMouse(target, kind, QPointF(xy.at(0).toDouble(), xy.at(1).toDouble()));
            }
        }
    } else if (command == QLatin1String("key")) {
        const QKeySequence sequence = QKeySequence::fromString(argument);
        if (sequence.isEmpty()) {
            fail("key: unknown key: " + argument);
        } else {
            const QKeyCombination key = sequence[0];
            QKeyEvent press(QEvent::KeyPress, key.key(), key.keyboardModifiers());
            QKeyEvent release(QEvent::KeyRelease, key.key(), key.keyboardModifiers());
            QCoreApplication::sendEvent(m_window, &press);
            QCoreApplication::sendEvent(m_window, &release);
        }
    } else {
        fail("unknown step: " + line);
    }

    QTimer::singleShot(delay, this, &ScreenshotSteps::runNextStep);
}

void ScreenshotSteps::sendMouse(QQuickWindow* window, const QString& kind, const QPointF& position)
{
    const QPointF global = window->mapToGlobal(position);
    const Qt::MouseButton button = (kind == QLatin1String("rclick")) ? Qt::RightButton : Qt::LeftButton;

    if (kind == QLatin1String("wheelup") || kind == QLatin1String("wheeldown")) {
        const int delta = (kind == QLatin1String("wheelup")) ? 120 : -120;
        QWheelEvent wheel(position, global, QPoint(), QPoint(0, delta), Qt::NoButton, Qt::NoModifier, Qt::NoScrollPhase,
            false);
        QCoreApplication::sendEvent(window, &wheel);
        return;
    }

    QList<QEvent::Type> events;
    if (kind == QLatin1String("press")) {
        events = { QEvent::MouseButtonPress };
    } else if (kind == QLatin1String("move")) {
        events = { QEvent::MouseMove };
    } else if (kind == QLatin1String("release")) {
        events = { QEvent::MouseButtonRelease };
    } else if (kind == QLatin1String("click") || kind == QLatin1String("rclick")) {
        events = { QEvent::MouseButtonPress, QEvent::MouseButtonRelease };
    } else if (kind == QLatin1String("dclick")) {
        events = { QEvent::MouseButtonPress, QEvent::MouseButtonRelease, QEvent::MouseButtonPress,
            QEvent::MouseButtonDblClick, QEvent::MouseButtonRelease };
    } else {
        fail("mouse: unknown kind: " + kind);
        return;
    }

    for (QEvent::Type type : events) {
        // the button that changes, and the buttons held after the event
        const Qt::MouseButton changed = (type == QEvent::MouseMove) ? Qt::NoButton : button;
        const Qt::MouseButtons held = (type == QEvent::MouseButtonRelease) ? Qt::NoButton : Qt::MouseButtons(button);
        QMouseEvent event(type, position, global, changed, held, Qt::NoModifier);
        QCoreApplication::sendEvent(window, &event);
    }
}

void ScreenshotSteps::fail(const QString& message)
{
    // The ui_screenshots test fails on this text.
    qWarning() << "Screenshot steps:" << message;
    m_failed = true;
}
