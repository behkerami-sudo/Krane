#include <QCommandLineParser>
#include <QDir>
#include <QFont>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QSurfaceFormat>
#include <QTextStream>

#include "core/AppIndexService.h"
#include "core/ConfigService.h"
#include "core/IconProvider.h"
#include "core/IpcService.h"
#include "core/ShellState.h"
#include "core/SysStatsService.h"
#include "core/X11WindowManager.h"
#include "services/AudioService.h"
#include "services/BluetoothService.h"
#include "services/BrightnessService.h"
#include "services/DisplayService.h"
#include "services/FileManagerService.h"
#include "services/KeyboardService.h"
#include "services/MprisService.h"
#include "services/NetworkService.h"
#include "services/NotificationService.h"
#include "services/PowerService.h"
#include "services/TrayService.h"
#include "services/WeatherService.h"
#include "updater/UpdateManager.h"

namespace {

void configureFallbackIconTheme()
{
    QIcon::setFallbackThemeName(QStringLiteral("hicolor"));
    if (!QIcon::themeName().isEmpty() && QIcon::themeName() != QStringLiteral("hicolor")) {
        return;
    }

    static const QStringList preferred = {
        QStringLiteral("Papirus-Dark"),
        QStringLiteral("Papirus"),
        QStringLiteral("breeze-dark"),
        QStringLiteral("Adwaita"),
        QStringLiteral("hicolor"),
    };
    const QStringList searchPaths = QIcon::themeSearchPaths();
    for (const QString &theme : preferred) {
        for (const QString &base : searchPaths) {
            if (QDir(base + QLatin1Char('/') + theme).exists()) {
                QIcon::setThemeName(theme);
                return;
            }
        }
    }
}

} // namespace

int main(int argc, char *argv[])
{
    // Favor XCB for LXQt + Openbox X11 session unless overridden by environment.
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "xcb");
    }
    // Use basic render loop on ARM/Mali-G72 X11 to lower RAM usage and prevent threaded GL crashes.
    if (qEnvironmentVariableIsEmpty("QSG_RENDER_LOOP")) {
        qputenv("QSG_RENDER_LOOP", "basic");
    }

    // Favor clean 60Hz vsync pacing with double buffering (avoids runaway swaps & triple-buffer VRAM waste).
    QSurfaceFormat fmt = QSurfaceFormat::defaultFormat();
    fmt.setSwapInterval(1);
    fmt.setSwapBehavior(QSurfaceFormat::DoubleBuffer);
    QSurfaceFormat::setDefaultFormat(fmt);

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("krane-next"));
    app.setApplicationDisplayName(QStringLiteral("Krane Next"));
    app.setApplicationVersion(QStringLiteral("0.2.0"));
    app.setOrganizationName(QStringLiteral("Krane"));
    app.setQuitOnLastWindowClosed(false);

    configureFallbackIconTheme();

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Krane Next — Touch-first Qt 6/QML desktop shell for Arch Linux ARM (LXQt + Openbox)"));
    parser.addHelpOption();
    parser.addVersionOption();

    const QCommandLineOption toggleLauncherOpt(QStringLiteral("toggle-launcher"), QStringLiteral("Toggle Start drawer"));
    const QCommandLineOption togglePaletteOpt(QStringLiteral("toggle-palette"), QStringLiteral("Toggle Command Palette"));
    const QCommandLineOption toggleControlOpt(QStringLiteral("toggle-control-center"), QStringLiteral("Toggle Control Center"));
    const QCommandLineOption toggleNotifsOpt(QStringLiteral("toggle-notifications"), QStringLiteral("Toggle Notification Sidebar"));
    const QCommandLineOption toggleSettingsOpt(QStringLiteral("toggle-settings"), QStringLiteral("Toggle Krane Settings window"));
    const QCommandLineOption toggleFilesOpt(QStringLiteral("toggle-files"), QStringLiteral("Toggle Krane Files window"));
    const QCommandLineOption volUpOpt(QStringLiteral("volume-up"), QStringLiteral("Increase volume by 5%"));
    const QCommandLineOption volDownOpt(QStringLiteral("volume-down"), QStringLiteral("Decrease volume by 5%"));
    const QCommandLineOption volMuteOpt(QStringLiteral("volume-mute"), QStringLiteral("Toggle audio mute"));
    const QCommandLineOption briUpOpt(QStringLiteral("brightness-up"), QStringLiteral("Increase brightness by 5%"));
    const QCommandLineOption briDownOpt(QStringLiteral("brightness-down"), QStringLiteral("Decrease brightness by 5%"));
    const QCommandLineOption rotateNextOpt(QStringLiteral("rotate-next"), QStringLiteral("Cycle screen rotation"));
    const QCommandLineOption rotateNormalOpt(QStringLiteral("rotate-normal"), QStringLiteral("Rotate screen to normal (0 deg)"));
    const QCommandLineOption rotateLeftOpt(QStringLiteral("rotate-left"), QStringLiteral("Rotate screen left (270 deg)"));
    const QCommandLineOption rotateRightOpt(QStringLiteral("rotate-right"), QStringLiteral("Rotate screen right (90 deg)"));
    const QCommandLineOption rotateInvOpt(QStringLiteral("rotate-inverted"), QStringLiteral("Rotate screen inverted (180 deg)"));
    const QCommandLineOption autoRotateOpt(QStringLiteral("toggle-auto-rotate"), QStringLiteral("Toggle accelerometer auto-rotate"));
    const QCommandLineOption keyboardOpt(QStringLiteral("toggle-keyboard"), QStringLiteral("Toggle on-screen keyboard"));
    const QCommandLineOption lockOpt(QStringLiteral("lock-screen"), QStringLiteral("Lock active session"));
    const QCommandLineOption reloadConfigOpt(QStringLiteral("reload-config"), QStringLiteral("Reload configuration file"));

    parser.addOptions({
        toggleLauncherOpt,
        togglePaletteOpt,
        toggleControlOpt,
        toggleNotifsOpt,
        toggleSettingsOpt,
        toggleFilesOpt,
        volUpOpt,
        volDownOpt,
        volMuteOpt,
        briUpOpt,
        briDownOpt,
        rotateNextOpt,
        rotateNormalOpt,
        rotateLeftOpt,
        rotateRightOpt,
        rotateInvOpt,
        autoRotateOpt,
        keyboardOpt,
        lockOpt,
        reloadConfigOpt,
    });
    parser.process(app);

    const QList<QPair<QCommandLineOption, QString>> ipcMap = {
        {toggleLauncherOpt, QStringLiteral("toggle-launcher")},
        {togglePaletteOpt, QStringLiteral("toggle-palette")},
        {toggleControlOpt, QStringLiteral("toggle-control-center")},
        {toggleNotifsOpt, QStringLiteral("toggle-notifications")},
        {toggleSettingsOpt, QStringLiteral("toggle-settings")},
        {toggleFilesOpt, QStringLiteral("toggle-files")},
        {volUpOpt, QStringLiteral("volume-up")},
        {volDownOpt, QStringLiteral("volume-down")},
        {volMuteOpt, QStringLiteral("volume-mute")},
        {briUpOpt, QStringLiteral("brightness-up")},
        {briDownOpt, QStringLiteral("brightness-down")},
        {rotateNextOpt, QStringLiteral("rotate-next")},
        {rotateNormalOpt, QStringLiteral("rotate-normal")},
        {rotateLeftOpt, QStringLiteral("rotate-left")},
        {rotateRightOpt, QStringLiteral("rotate-right")},
        {rotateInvOpt, QStringLiteral("rotate-inverted")},
        {autoRotateOpt, QStringLiteral("toggle-auto-rotate")},
        {keyboardOpt, QStringLiteral("toggle-keyboard")},
        {lockOpt, QStringLiteral("lock-screen")},
        {reloadConfigOpt, QStringLiteral("reload-config")},
    };

    for (const auto &entry : ipcMap) {
        if (parser.isSet(entry.first)) {
            if (!krane::IpcService::sendCommand(entry.second)) {
                QTextStream err(stderr);
                err << "krane-next: no running shell instance responded to --" << entry.second << '\n';
                return 1;
            }
            return 0;
        }
    }

    // Core single-instance IPC check before initializing heavy UI/D-Bus servers
    krane::IpcService ipcService;
    if (!ipcService.startServer()) {
        QTextStream err(stderr);
        err << "krane-next: " << ipcService.lastError() << '\n';
        return 1;
    }

    // Core services (single unified daemon)
    krane::ConfigService configService;
    krane::ShellState shellState;
    krane::X11WindowManager windowManager;
    krane::AppIndexService appIndex;
    krane::SysStatsService sysStats;

    // System integration services
    krane::NotificationService notificationService;
    krane::TrayService trayService;
    krane::MprisService mprisService;
    krane::PowerService powerService;
    krane::AudioService audioService;
    krane::BrightnessService brightnessService;
    krane::NetworkService networkService;
    krane::BluetoothService bluetoothService;
    krane::DisplayService displayService;
    krane::KeyboardService keyboardService;
    krane::WeatherService weatherService;
    krane::FileManagerService fileManager;
    krane::UpdateManager updateManager;

    // Sync dynamic font and icon theme from centralized ConfigService
    auto applyAppFont = [&]() {
        QFont f(configService.fontFamily());
        const int scaledPx = qBound(10, qRound(configService.fontSize() * configService.fontScale()), 30);
        f.setPixelSize(scaledPx);
        QGuiApplication::setFont(f);
    };
    auto applyIconTheme = [&](bool notifyReload) {
        const QString resolved = configService.resolveEffectiveIconTheme();
        if (!resolved.isEmpty()) {
            QIcon::setThemeName(resolved);
        }
        if (notifyReload) {
            windowManager.refresh();
            configService.bumpIconThemeRevision();
        }
    };
    applyAppFont();
    applyIconTheme(false);
    QObject::connect(&configService, &krane::ConfigService::fontFamilyChanged, &app, applyAppFont);
    QObject::connect(&configService, &krane::ConfigService::fontSizeChanged, &app, applyAppFont);
    QObject::connect(&configService, &krane::ConfigService::fontScaleChanged, &app, applyAppFont);
    QObject::connect(&configService, &krane::ConfigService::iconThemeChanged, &app, [&]() {
        applyIconTheme(true);
    });

    // Sync SysStats polling strictly with System Monitor widget visibility
    auto syncSysStatsActive = [&]() {
        sysStats.setActive(configService.showWidgets() && configService.isWidgetEnabled(QStringLiteral("sysmon")));
    };
    syncSysStatsActive();
    QObject::connect(&configService, &krane::ConfigService::showWidgetsChanged, &sysStats, syncSysStatsActive);
    QObject::connect(&configService, &krane::ConfigService::widgetStateChanged, &sysStats, syncSysStatsActive);

    // Sync WeatherService with persistent ConfigService and widget visibility
    auto syncWeatherConfig = [&]() {
        weatherService.configure(
            configService.weatherCity(),
            configService.weatherCountry(),
            configService.weatherLatitude(),
            configService.weatherLongitude(),
            configService.weatherUnit(),
            configService.weatherRefreshMinutes()
        );
        weatherService.setActive(configService.showWidgets() && configService.isWidgetEnabled(QStringLiteral("weather")));
    };
    syncWeatherConfig();
    QObject::connect(&configService, &krane::ConfigService::weatherLocationChanged, &weatherService, syncWeatherConfig);
    QObject::connect(&configService, &krane::ConfigService::weatherUnitChanged, &weatherService, syncWeatherConfig);
    QObject::connect(&configService, &krane::ConfigService::weatherRefreshMinutesChanged, &weatherService, syncWeatherConfig);
    QObject::connect(&configService, &krane::ConfigService::showWidgetsChanged, &weatherService, syncWeatherConfig);
    QObject::connect(&configService, &krane::ConfigService::widgetStateChanged, &weatherService, syncWeatherConfig);

    // Sync Do Not Disturb between persistent config and live daemon
    notificationService.setDoNotDisturb(configService.doNotDisturb());
    QObject::connect(&configService, &krane::ConfigService::doNotDisturbChanged,
                     &notificationService, [&]() {
        notificationService.setDoNotDisturb(configService.doNotDisturb());
    });
    QObject::connect(&notificationService, &krane::NotificationService::doNotDisturbChanged,
                     &configService, [&]() {
        configService.setDoNotDisturb(notificationService.doNotDisturb());
    });

    // Sync keyboard command & display auto-rotate preferences
    keyboardService.setCustomCommand(configService.keyboardCommand());
    QObject::connect(&configService, &krane::ConfigService::keyboardCommandChanged,
                     &keyboardService, [&]() {
        keyboardService.setCustomCommand(configService.keyboardCommand());
    });
    QObject::connect(&displayService, &krane::DisplayService::rotationChanged,
                     &configService, [&](const QString &rot) {
        configService.setRotation(rot);
    });
    QObject::connect(&configService, &krane::ConfigService::autoRotateChanged,
                     &displayService, [&]() {
        displayService.setAutoRotate(configService.autoRotate());
    });
    if (configService.autoRotate()) {
        displayService.setAutoRotate(true);
    }

    // Forward hardware OSD events to ShellState
    QObject::connect(&audioService, &krane::AudioService::osdRequested,
                     &shellState, &krane::ShellState::showOsd);
    QObject::connect(&brightnessService, &krane::BrightnessService::osdRequested,
                     &shellState, &krane::ShellState::showOsd);
    QObject::connect(&displayService, &krane::DisplayService::osdRequested,
                     &shellState, &krane::ShellState::showOsd);

    // Never silently ignore errors: surface critical failures via notification daemon
    QObject::connect(&powerService, &krane::PowerService::actionFailed,
                     &notificationService, [&](const QString &msg) {
        notificationService.pushInternalNotification(QStringLiteral("Power"), QStringLiteral("Action Failed"), msg, QStringLiteral("dialog-error"));
    });
    QObject::connect(&powerService, &krane::PowerService::lowBatteryWarning,
                     &notificationService, [&](int pct) {
        notificationService.handleNotify(
            QStringLiteral("Battery"), 0, QStringLiteral("battery-caution"),
            QStringLiteral("Low Battery (%1%)").arg(pct),
            pct <= 5 ? QStringLiteral("Connect charger immediately.") : QStringLiteral("Consider plugging in your charger."),
            {}, {{QStringLiteral("urgency"), 2}}, 0
        );
    });
    QObject::connect(&appIndex, &krane::AppIndexService::launchFailed,
                     &notificationService, [&](const QString &msg) {
        notificationService.pushInternalNotification(QStringLiteral("Launcher"), QStringLiteral("Launch Failed"), msg, QStringLiteral("dialog-error"));
    });
    QObject::connect(&configService, &krane::ConfigService::errorChanged,
                     &notificationService, [&]() {
        if (!configService.lastError().isEmpty()) {
            notificationService.pushInternalNotification(QStringLiteral("Config"), QStringLiteral("Configuration Error"), configService.lastError(), QStringLiteral("dialog-warning"));
        }
    });
    QObject::connect(&keyboardService, &krane::KeyboardService::errorChanged,
                     &notificationService, [&]() {
        if (!keyboardService.lastError().isEmpty()) {
            notificationService.pushInternalNotification(QStringLiteral("Keyboard"), QStringLiteral("On-Screen Keyboard"), keyboardService.lastError(), QStringLiteral("input-keyboard"));
        }
    });
    QObject::connect(&displayService, &krane::DisplayService::errorChanged,
                     &notificationService, [&]() {
        if (!displayService.lastError().isEmpty() &&
            !displayService.lastError().startsWith(QStringLiteral("xrandr not found"))) {
            notificationService.pushInternalNotification(QStringLiteral("Display"), QStringLiteral("Rotation Error"), displayService.lastError(), QStringLiteral("video-display"));
        }
    });
    QObject::connect(&updateManager, &krane::UpdateManager::notificationRequested,
                     &notificationService, [&](const QString &title, const QString &body, const QString &icon) {
        notificationService.pushInternalNotification(QStringLiteral("Updater"), title, body, icon);
    });

    // Wire IPC commands (from Openbox rc.xml keybindings or CLI invocations)
    QObject::connect(&ipcService, &krane::IpcService::commandReceived,
                     &shellState, [&](const QString &cmd) {
        if (cmd == QStringLiteral("toggle-launcher")) shellState.togglePopup(QStringLiteral("launcher"));
        else if (cmd == QStringLiteral("toggle-palette")) shellState.togglePopup(QStringLiteral("palette"));
        else if (cmd == QStringLiteral("toggle-control-center")) shellState.togglePopup(QStringLiteral("control"));
        else if (cmd == QStringLiteral("toggle-notifications")) shellState.togglePopup(QStringLiteral("notifications"));
        else if (cmd == QStringLiteral("toggle-settings")) shellState.togglePopup(QStringLiteral("settings"));
        else if (cmd == QStringLiteral("toggle-files")) shellState.togglePopup(QStringLiteral("files"));
        else if (cmd == QStringLiteral("volume-up")) audioService.changeVolume(5);
        else if (cmd == QStringLiteral("volume-down")) audioService.changeVolume(-5);
        else if (cmd == QStringLiteral("volume-mute")) audioService.toggleMute();
        else if (cmd == QStringLiteral("brightness-up")) brightnessService.changeBrightness(5);
        else if (cmd == QStringLiteral("brightness-down")) brightnessService.changeBrightness(-5);
        else if (cmd == QStringLiteral("rotate-next")) displayService.rotateNext();
        else if (cmd == QStringLiteral("rotate-normal")) displayService.setRotation(QStringLiteral("normal"));
        else if (cmd == QStringLiteral("rotate-left")) displayService.setRotation(QStringLiteral("left"));
        else if (cmd == QStringLiteral("rotate-right")) displayService.setRotation(QStringLiteral("right"));
        else if (cmd == QStringLiteral("rotate-inverted")) displayService.setRotation(QStringLiteral("inverted"));
        else if (cmd == QStringLiteral("toggle-auto-rotate")) {
            displayService.toggleAutoRotate();
            configService.setAutoRotate(displayService.autoRotate());
        } else if (cmd == QStringLiteral("toggle-keyboard")) keyboardService.toggle();
        else if (cmd == QStringLiteral("lock-screen")) powerService.lockScreen();
        else if (cmd == QStringLiteral("reload-config")) configService.load();
    });

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("icon"), new krane::IconProvider());

    QQmlContext *ctx = engine.rootContext();
    ctx->setContextProperty(QStringLiteral("configService"), &configService);
    ctx->setContextProperty(QStringLiteral("shellState"), &shellState);
    ctx->setContextProperty(QStringLiteral("windowManager"), &windowManager);
    ctx->setContextProperty(QStringLiteral("appIndex"), &appIndex);
    ctx->setContextProperty(QStringLiteral("sysStats"), &sysStats);
    ctx->setContextProperty(QStringLiteral("notificationService"), &notificationService);
    ctx->setContextProperty(QStringLiteral("trayService"), &trayService);
    ctx->setContextProperty(QStringLiteral("mprisService"), &mprisService);
    ctx->setContextProperty(QStringLiteral("powerService"), &powerService);
    ctx->setContextProperty(QStringLiteral("audioService"), &audioService);
    ctx->setContextProperty(QStringLiteral("brightnessService"), &brightnessService);
    ctx->setContextProperty(QStringLiteral("networkService"), &networkService);
    ctx->setContextProperty(QStringLiteral("bluetoothService"), &bluetoothService);
    ctx->setContextProperty(QStringLiteral("displayService"), &displayService);
    ctx->setContextProperty(QStringLiteral("keyboardService"), &keyboardService);
    ctx->setContextProperty(QStringLiteral("weatherService"), &weatherService);
    ctx->setContextProperty(QStringLiteral("fileManager"), &fileManager);
    ctx->setContextProperty(QStringLiteral("updateManager"), &updateManager);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection
    );

    engine.loadFromModule(QStringLiteral("KraneNext"), QStringLiteral("Main"));

    return app.exec();
}
