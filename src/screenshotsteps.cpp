#include "screenshotsteps.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QIcon>
#include <QImage>
#include <QJSEngine>
#include <QJSValue>
#include <QKeyEvent>
#include <QKeySequence>
#include <QMouseEvent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlError>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTimer>
#include <QWheelEvent>

static const int pollInterval = 50;
static const int defaultTimeout = 5000;
static const int defaultHoldTime = 1500;
static const int dragSteps = 10;

ScreenshotSteps::ScreenshotSteps(QQuickWindow* window, QObject* rootObject, const QString& outputDir)
    : QObject(window)
    , m_window(window)
    , m_rootObject(rootObject)
    , m_outputDir(outputDir.isEmpty() ? QDir::currentPath() : outputDir)
    , m_out(stdout)
{
}

bool ScreenshotSteps::load(const QString& stepsFile)
{
    QFile file(stepsFile);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "Screenshot steps: cannot open" << stepsFile;
        return false;
    }
    m_lines = QString::fromUtf8(file.readAll()).split(QLatin1Char('\n'));
    m_out << "test steps: " << stepsFile << ", screenshots in " << m_outputDir << Qt::endl;
    return true;
}

void ScreenshotSteps::start()
{
    QDir().mkpath(m_outputDir);
    qmlEngine(m_rootObject)->rootContext()->setContextProperty(QStringLiteral("__steps"), this);

    // Without a desktop session there is no icon theme, and Qt searches only :/icons.
    QIcon::setThemeSearchPaths(QIcon::themeSearchPaths() << QStringLiteral("/usr/share/icons"));
    QIcon::setFallbackThemeName(QStringLiteral("breeze"));

    QTimer::singleShot(0, this, &ScreenshotSteps::runNextStep);
}

QQuickItem* ScreenshotSteps::item(const QString& name)
{
    return findVisibleItem(m_window->contentItem(), name);
}

void ScreenshotSteps::runNextStep()
{
    while (m_index < m_lines.size()) {
        const QString line = m_lines.at(m_index).trimmed();
        m_index++;
        if (line.isEmpty() || line.startsWith(QLatin1Char('#'))) {
            continue;
        }
        m_out << "step " << m_index << ": " << line.left(200) << Qt::endl;
        const QString command = line.section(QLatin1Char(' '), 0, 0);
        const QString argument = line.section(QLatin1Char(' '), 1).trimmed();
        runStep(command, argument);
        return;
    }
    m_out << "test steps: PASS" << Qt::endl;
    QCoreApplication::exit(0);
}

void ScreenshotSteps::runStep(const QString& command, const QString& argument)
{
    QVariant value;
    QString error;
    m_stepTimer.start();
    m_lastError.clear();

    if (command == QLatin1String("size")) {
        QList<int> numbers;
        if (!readNumbers(argument, 2, &numbers)) {
            fail("size needs WIDTH HEIGHT");
            return;
        }
        m_window->resize(numbers.at(0), numbers.at(1));
        stepDone();
    } else if (command == QLatin1String("wait")) {
        QTimer::singleShot(argument.toInt(), this, &ScreenshotSteps::runNextStep);
    } else if (command == QLatin1String("waitfor") || command == QLatin1String("click")) {
        poll(command, argument);
    } else if (command == QLatin1String("expect")) {
        if (!evaluate(argument, &value, &error)) {
            fail(error);
        } else if (!isTrue(value)) {
            fail("expected true: " + argument + " is " + valueText(value));
        } else {
            stepDone();
        }
    } else if (command == QLatin1String("js")) {
        if (evaluate(argument, &value, &error)) {
            stepDone();
        } else {
            fail("js failed: " + argument + " " + error);
        }
    } else if (command == QLatin1String("tap")) {
        QList<int> numbers;
        if (!readNumbers(argument, 2, &numbers)) {
            fail("tap needs X Y");
            return;
        }
        sendMouse(m_window, QStringLiteral("click"), QPointF(numbers.at(0), numbers.at(1)));
        stepDone();
    } else if (command == QLatin1String("hold")) {
        QList<int> numbers;
        if (!readNumbers(argument, 2, &numbers) && !readNumbers(argument, 3, &numbers)) {
            fail("hold needs X Y [MS]");
            return;
        }
        const QPointF position(numbers.at(0), numbers.at(1));
        const int duration = numbers.size() > 2 ? numbers.at(2) : defaultHoldTime;
        sendMouse(m_window, QStringLiteral("press"), position);
        QTimer::singleShot(duration, this, [this, position, duration]() {
            m_timestamp += duration;
            sendMouse(m_window, QStringLiteral("release"), position);
            stepDone();
        });
    } else if (command == QLatin1String("drag")) {
        QList<int> numbers;
        if (!readNumbers(argument, 4, &numbers)) {
            fail("drag needs X1 Y1 X2 Y2");
            return;
        }
        const QPointF from(numbers.at(0), numbers.at(1));
        const QPointF to(numbers.at(2), numbers.at(3));
        sendMouse(m_window, QStringLiteral("press"), from);
        for (int i = 1; i <= dragSteps; i++) {
            sendMouseEvent(m_window, QEvent::MouseMove, from + (to - from) * i / dragSteps, Qt::NoButton, Qt::LeftButton);
        }
        sendMouse(m_window, QStringLiteral("release"), to);
        stepDone();
    } else if (command == QLatin1String("type")) {
        if (!m_window->activeFocusItem()) {
            fail("type: no item has active focus");
            return;
        }
        for (const QChar character : argument) {
            sendKey(character.toUpper().unicode(), Qt::NoModifier, QString(character));
        }
        stepDone();
    } else if (command == QLatin1String("key")) {
        const QKeySequence sequence = QKeySequence::fromString(argument);
        if (sequence.isEmpty()) {
            fail("key: unknown key: " + argument);
            return;
        }
        const QKeyCombination key = sequence[0];
        QString text;
        if (key.key() == Qt::Key_Return) {
            text = QStringLiteral("\r");
        } else if (key.key() == Qt::Key_Backspace) {
            text = QStringLiteral("\b");
        } else if (key.key() == Qt::Key_Escape) {
            text = QStringLiteral("\x1b");
        }
        sendKey(key.key(), key.keyboardModifiers(), text);
        stepDone();
    } else if (command == QLatin1String("shot")) {
        const QString path = m_outputDir + QLatin1Char('/') + argument + QLatin1String(".png");
        QQuickWindow* window = qobject_cast<QQuickWindow*>(QGuiApplication::modalWindow());
        if (window == nullptr) {
            window = m_window;
        }
        if (window->grabWindow().save(path)) {
            m_out << "  saved " << path << Qt::endl;
            stepDone();
        } else {
            fail("cannot save " + path);
        }
    } else if (command == QLatin1String("shotwindow")) {
        const QString name = argument.section(QLatin1Char(' '), 0, 0);
        const QString windowExpression = argument.section(QLatin1Char(' '), 1);
        const QString path = m_outputDir + QLatin1Char('/') + name + QLatin1String(".png");
        QQuickWindow* window = nullptr;
        if (evaluate(windowExpression, &value, &error)) {
            window = qobject_cast<QQuickWindow*>(value.value<QObject*>());
        }
        if (window == nullptr) {
            fail("shotwindow: not a window: " + windowExpression + " " + error);
        } else if (window->grabWindow().save(path)) {
            m_out << "  saved " << path << Qt::endl;
            stepDone();
        } else {
            fail("cannot save " + path);
        }
    } else if (command == QLatin1String("mouse")) {
        const QString kind = argument.section(QLatin1Char(' '), 0, 0);
        const QString positionExpression = argument.section(QLatin1Char(' '), 1);
        if (!evaluate(positionExpression, &value, &error) || value.toList().size() < 2) {
            fail("mouse: bad position: " + positionExpression + " " + error);
            return;
        }
        const QVariantList xy = value.toList();
        // an optional third value is the window to send to (a separate ApplicationWindow)
        QQuickWindow* target = (xy.size() > 2) ? qobject_cast<QQuickWindow*>(xy.at(2).value<QObject*>()) : m_window;
        if (target == nullptr) {
            fail("mouse: the third value is not a window: " + positionExpression);
            return;
        }
        sendMouse(target, kind, QPointF(xy.at(0).toDouble(), xy.at(1).toDouble()));
        stepDone();
    } else {
        fail("unknown step: " + command);
    }
}

void ScreenshotSteps::stepDone()
{
    QTimer::singleShot(0, this, &ScreenshotSteps::runNextStep);
}

void ScreenshotSteps::fail(const QString& message)
{
    // The UI tests also fail on this text in the log.
    qWarning().noquote() << "Screenshot steps: step" << m_index << "FAILED:" << message;
    m_out << "test steps: FAIL" << Qt::endl;
    QCoreApplication::exit(1);
}

// Checks the condition of waitfor or click again every pollInterval until it holds or the timeout runs out.
void ScreenshotSteps::poll(const QString& command, const QString& argument)
{
    // A number at the end is the timeout, unless an operator stands before it: "count === 1" has no timeout.
    QString expression = argument;
    int timeout = defaultTimeout;
    bool isNumber = false;
    const int lastNumber = argument.section(QLatin1Char(' '), -1).toInt(&isNumber);
    const QString beforeNumber = argument.section(QLatin1Char(' '), 0, -2).trimmed();
    if (command == QLatin1String("waitfor") && isNumber && !beforeNumber.isEmpty()
        && !QStringLiteral("=<>!+-*/%&|?:,(").contains(beforeNumber.back())) {
        timeout = lastNumber;
        expression = beforeNumber;
    }

    if (command == QLatin1String("click")) {
        QQuickItem* found = item(argument);
        if (found) {
            sendMouse(m_window, QStringLiteral("click"), found->mapToScene(QPointF(found->width() / 2, found->height() / 2)));
            stepDone();
            return;
        }
        m_lastError = "no visible item with the id or objectName " + argument;
    } else {
        QVariant value;
        QString error;
        if (evaluate(expression, &value, &error)) {
            if (isTrue(value)) {
                stepDone();
                return;
            }
            m_lastError = expression + " is " + valueText(value);
        } else {
            m_lastError = error;
        }
    }

    if (m_stepTimer.elapsed() > timeout) {
        fail("timeout after " + QString::number(timeout) + " ms: " + m_lastError);
        return;
    }
    QTimer::singleShot(pollInterval, this, [this, command, argument]() {
        poll(command, argument);
    });
}

bool ScreenshotSteps::evaluate(const QString& expression, QVariant* value, QString* error)
{
    QQmlExpression qmlExpression(qmlContext(m_rootObject), m_rootObject, expression);
    *value = qmlExpression.evaluate();
    if (qmlExpression.hasError()) {
        *error = qmlExpression.error().toString();
        return false;
    }
    return true;
}

// The truth value of JavaScript, so that waitfor and expect accept numbers, strings and objects too.
bool ScreenshotSteps::isTrue(const QVariant& value)
{
    return qmlEngine(m_rootObject)->toScriptValue(value).toBool();
}

QString ScreenshotSteps::valueText(const QVariant& value)
{
    return qmlEngine(m_rootObject)->toScriptValue(value).toString();
}

// The objectName of the item, or its id in the QML file where the item is created. An id is found also inside
// another component, where the expressions of the steps cannot see it.
static bool hasName(QQuickItem* item, const QString& name)
{
    if (item->objectName() == name) {
        return true;
    }
    QQmlContext* context = qmlContext(item);
    return context && context->nameForObject(item) == name;
}

QQuickItem* ScreenshotSteps::findVisibleItem(QQuickItem* parent, const QString& name)
{
    const QList<QQuickItem*> children = parent->childItems();
    for (QQuickItem* child : children) {
        if (!child->isVisible()) {
            continue;
        }
        if (hasName(child, name) && child->width() > 0 && child->height() > 0) {
            return child;
        }
        QQuickItem* found = findVisibleItem(child, name);
        if (found) {
            return found;
        }
    }
    return nullptr;
}

// Reads exactly count whole numbers separated by spaces.
bool ScreenshotSteps::readNumbers(const QString& argument, int count, QList<int>* numbers)
{
    const QStringList words = argument.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    numbers->clear();
    if (words.size() != count) {
        return false;
    }
    for (const QString& word : words) {
        bool ok = false;
        numbers->append(word.toInt(&ok));
        if (!ok) {
            return false;
        }
    }
    return true;
}

void ScreenshotSteps::sendMouse(QQuickWindow* window, const QString& kind, const QPointF& position)
{
    const Qt::MouseButton button = (kind == QLatin1String("rclick")) ? Qt::RightButton : Qt::LeftButton;

    if (kind == QLatin1String("wheelup") || kind == QLatin1String("wheeldown")) {
        const int delta = (kind == QLatin1String("wheelup")) ? 120 : -120;
        QWheelEvent wheel(position, window->mapToGlobal(position), QPoint(), QPoint(0, delta), Qt::NoButton,
            Qt::NoModifier, Qt::NoScrollPhase, false);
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

    // A press comes one second after the previous event, so that two clicks in a row are not a double click.
    if (events.first() == QEvent::MouseButtonPress) {
        m_timestamp += 1000;
    }
    for (QEvent::Type type : events) {
        // the button that changes, and the buttons held after the event
        const Qt::MouseButton changed = (type == QEvent::MouseMove) ? Qt::NoButton : button;
        const Qt::MouseButtons held = (type == QEvent::MouseButtonRelease) ? Qt::NoButton : Qt::MouseButtons(button);
        sendMouseEvent(window, type, position, changed, held);
    }
}

// One mouse event at a window position; each event is 50 ms after the previous one.
void ScreenshotSteps::sendMouseEvent(QQuickWindow* window, QEvent::Type type, const QPointF& position,
    Qt::MouseButton button, Qt::MouseButtons held)
{
    m_timestamp += 50;
    QMouseEvent event(type, position, position, window->mapToGlobal(position), button, held, Qt::NoModifier);
    event.setTimestamp(m_timestamp);
    QCoreApplication::sendEvent(window, &event);
}

// Sends a key press and release to the window, which passes them to the item with active focus.
void ScreenshotSteps::sendKey(int key, Qt::KeyboardModifiers modifiers, const QString& text)
{
    QKeyEvent press(QEvent::KeyPress, key, modifiers, text);
    QCoreApplication::sendEvent(m_window, &press);
    QKeyEvent release(QEvent::KeyRelease, key, modifiers, text);
    QCoreApplication::sendEvent(m_window, &release);
}
