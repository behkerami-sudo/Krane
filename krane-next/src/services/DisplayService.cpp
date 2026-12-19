#include "DisplayService.h"
#include "core/CoreUtils.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusPendingCall>
#include <QDBusReply>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTimer>

namespace krane {

DisplayService::DisplayService(QObject *parent)
    : QObject(parent)
{
    m_xrandrBin = QStandardPaths::findExecutable(QStringLiteral("xrandr"));
    m_xinputBin = QStandardPaths::findExecutable(QStringLiteral("xinput"));
    m_available = !m_xrandrBin.isEmpty();

    checkSensorProxy();
    if (m_available) {
        discoverOutput();
        discoverTouchDevices();
    } else {
        setError(QStringLiteral("xrandr not found; install xorg-xrandr for screen rotation"));
    }
}

DisplayService::~DisplayService()
{
    if (m_sensorClaimed) {
        setSensorClaimed(false);
    }
}

void DisplayService::setError(const QString &msg)
{
    if (m_lastError == msg) return;
    m_lastError = msg;
    emit errorChanged();
}

void DisplayService::refresh()
{
    if (!m_available) return;
    discoverOutput();
    discoverTouchDevices();
    checkSensorProxy();
}

void DisplayService::discoverOutput()
{
    if (m_xrandrBin.isEmpty()) return;

    auto *proc = new QProcess(this);
    connect(proc, &QProcess::errorOccurred, this, [this, proc](QProcess::ProcessError) {
        setError(QStringLiteral("Failed to execute xrandr"));
        proc->deleteLater();
    });
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(proc->readAllStandardOutput());
        proc->deleteLater();
        if (exitCode != 0) {
            return;
        }

        // Prefer connected primary output, otherwise first connected output (e.g. DSI-1 on MT8183 Krane)
        static const QRegularExpression connectedRx(
            QStringLiteral(R"(^(\S+)\s+connected\s+(?:primary\s+)?(?:\d+x\d+\+\d+\+\d+\s+)?(normal|left|right|inverted)?)"),
            QRegularExpression::MultilineOption
        );

        QString firstOutput;
        QString firstRot = QStringLiteral("normal");
        QString primaryOutput;
        QString primaryRot = QStringLiteral("normal");

        auto it = connectedRx.globalMatch(out);
        while (it.hasNext()) {
            const auto m = it.next();
            const QString lineStart = m.captured(0);
            const QString name = m.captured(1);
            const QString rot = m.captured(2).isEmpty() ? QStringLiteral("normal") : m.captured(2);
            if (firstOutput.isEmpty()) {
                firstOutput = name;
                firstRot = rot;
            }
            if (lineStart.contains(QStringLiteral("primary"))) {
                primaryOutput = name;
                primaryRot = rot;
                break;
            }
        }

        const QString chosenOut = primaryOutput.isEmpty() ? firstOutput : primaryOutput;
        const QString chosenRot = primaryOutput.isEmpty() ? firstRot : primaryRot;
        if (!chosenOut.isEmpty() && (chosenOut != m_outputName || chosenRot != m_rotation)) {
            m_outputName = chosenOut;
            m_rotation = chosenRot;
            emit stateChanged();
        }
    });
    proc->start(m_xrandrBin, {QStringLiteral("--query")});
}

void DisplayService::discoverTouchDevices()
{
    if (m_xinputBin.isEmpty()) return;

    auto *proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(proc->readAllStandardOutput());
        proc->deleteLater();
        if (exitCode != 0) return;

        // Match XInput slave pointer touchscreen/stylus devices (e.g. Goodix/ELAN/cros_ec on Krane)
        static const QRegularExpression devRx(QStringLiteral(R"(^(.*)\s+id=(\d+)\s+\[slave\s+pointer)"));
        QStringList ids;
        for (const QString &line : out.split(QLatin1Char('\n'))) {
            const auto m = devRx.match(line);
            if (!m.hasMatch()) continue;
            const QString name = m.captured(1).toLower();
            if (name.contains(QStringLiteral("touch")) ||
                name.contains(QStringLiteral("stylus")) ||
                name.contains(QStringLiteral("pen")) ||
                name.contains(QStringLiteral("goodix")) ||
                name.contains(QStringLiteral("elan"))) {
                if (!name.contains(QStringLiteral("touchpad"))) {
                    ids.append(m.captured(2));
                }
            }
        }
        m_touchDeviceIds = ids;
    });
    proc->start(m_xinputBin, {QStringLiteral("--list")});
}

void DisplayService::applyTouchMatrix(const QString &rotation)
{
    if (m_xinputBin.isEmpty() || m_touchDeviceIds.isEmpty()) return;

    const auto matrix = utils::touchMatrixForRotation(rotation.toStdString());
    QStringList matArgs;
    matArgs.reserve(9);
    for (double v : matrix) {
        matArgs.append(QString::number(v, 'f', 1));
    }

    for (const QString &id : m_touchDeviceIds) {
        auto *proc = new QProcess(this);
        connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
                proc, &QObject::deleteLater);
        connect(proc, &QProcess::errorOccurred, proc, &QObject::deleteLater);
        QStringList args = {QStringLiteral("set-prop"), id, QStringLiteral("Coordinate Transformation Matrix")};
        args.append(matArgs);
        proc->start(m_xinputBin, args);
    }
}

void DisplayService::setRotation(const QString &rotation)
{
    const QString target = rotation.trimmed().toLower();
    if (!utils::isValidRotation(target.toStdString())) {
        setError(QStringLiteral("Invalid rotation: %1").arg(rotation));
        return;
    }
    if (!m_available) {
        setError(QStringLiteral("xrandr is unavailable; install xorg-xrandr"));
        return;
    }
    if (m_outputName.isEmpty()) {
        discoverOutput();
        setError(QStringLiteral("No active X11 display output detected yet"));
        return;
    }

    setError(QString());
    auto *proc = new QProcess(this);
    connect(proc, &QProcess::errorOccurred, this, [this, proc](QProcess::ProcessError) {
        setError(QStringLiteral("Failed to run xrandr rotation command"));
        proc->deleteLater();
    });
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, target](int exitCode, QProcess::ExitStatus) {
        const QString errText = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        if (exitCode != 0) {
            setError(errText.isEmpty() ? QStringLiteral("Display rotation failed") : errText);
            return;
        }
        m_rotation = target;
        applyTouchMatrix(target);
        emit stateChanged();
        emit rotationChanged(target);
        emit osdRequested(QStringLiteral("object-rotate-right"), QStringLiteral("Rotation: %1").arg(target), 1.0);
    });
    proc->start(m_xrandrBin, {QStringLiteral("--output"), m_outputName, QStringLiteral("--rotate"), target});
}

void DisplayService::rotateNext()
{
    static const QStringList order = {
        QStringLiteral("normal"),
        QStringLiteral("right"),
        QStringLiteral("inverted"),
        QStringLiteral("left"),
    };
    const int idx = order.indexOf(m_rotation);
    setRotation(order.at((idx + 1) % order.size()));
}

void DisplayService::checkSensorProxy()
{
    QDBusConnection sys = QDBusConnection::systemBus();
    if (!sys.isConnected()) {
        m_sensorAvailable = false;
        emit stateChanged();
        return;
    }

    QDBusInterface sensor(
        QStringLiteral("net.hadess.SensorProxy"),
        QStringLiteral("/net/hadess/SensorProxy"),
        QStringLiteral("net.hadess.SensorProxy"),
        sys
    );
    const bool avail = sensor.isValid() && sensor.property("HasAccelerometer").toBool();
    if (avail != m_sensorAvailable) {
        m_sensorAvailable = avail;
        emit stateChanged();
    }

    if (m_sensorAvailable) {
        sys.connect(
            QStringLiteral("net.hadess.SensorProxy"),
            QStringLiteral("/net/hadess/SensorProxy"),
            QStringLiteral("org.freedesktop.DBus.Properties"),
            QStringLiteral("PropertiesChanged"),
            this,
            SLOT(onSensorPropertiesChanged(QString,QVariantMap,QStringList))
        );
    }
}

void DisplayService::setSensorClaimed(bool claim)
{
    if (!m_sensorAvailable || m_sensorClaimed == claim) return;
    QDBusInterface sensor(
        QStringLiteral("net.hadess.SensorProxy"),
        QStringLiteral("/net/hadess/SensorProxy"),
        QStringLiteral("net.hadess.SensorProxy"),
        QDBusConnection::systemBus()
    );
    if (!sensor.isValid()) return;
    sensor.asyncCall(claim ? QStringLiteral("ClaimAccelerometer") : QStringLiteral("ReleaseAccelerometer"));
    m_sensorClaimed = claim;
}

void DisplayService::setAutoRotate(bool enabled)
{
    if (m_autoRotate == enabled) return;
    if (enabled && !m_sensorAvailable) {
        checkSensorProxy();
        if (!m_sensorAvailable) {
            setError(QStringLiteral("No accelerometer available (install/enable iio-sensor-proxy)"));
            return;
        }
    }
    m_autoRotate = enabled;
    setSensorClaimed(enabled);
    emit stateChanged();
}

void DisplayService::toggleAutoRotate()
{
    setAutoRotate(!m_autoRotate);
}

QString DisplayService::mapSensorOrientation(const QString &orientation)
{
    if (orientation == QStringLiteral("left-up")) return QStringLiteral("left");
    if (orientation == QStringLiteral("right-up")) return QStringLiteral("right");
    if (orientation == QStringLiteral("bottom-up")) return QStringLiteral("inverted");
    return QStringLiteral("normal");
}

void DisplayService::onSensorPropertiesChanged(const QString &interface, const QVariantMap &changed, const QStringList &)
{
    if (!m_autoRotate || interface != QStringLiteral("net.hadess.SensorProxy")) return;
    if (!changed.contains(QStringLiteral("AccelerometerOrientation"))) return;
    const QString orient = changed.value(QStringLiteral("AccelerometerOrientation")).toString();
    if (orient.isEmpty() || orient == QStringLiteral("undefined")) return;
    const QString mapped = mapSensorOrientation(orient);
    if (mapped != m_rotation) {
        setRotation(mapped);
    }
}

} // namespace krane
