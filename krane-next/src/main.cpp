#include <QCommandLineParser>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QIcon>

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
#include "services/MprisService.h"
#include "services/NetworkService.h"
#include "services/NotificationService.h"
#include "services/PowerService.h"
#include "services/TrayService.h"

int main(int argc, char *argv[])
{
    // Favor XCB for LXQt + Openbox X11 session unless overridden by environment.
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "xcb");
    }

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("krane-next"));
    app.setApplicationDisplayName(QStringLiteral("Krane Next"));
    app.setApplicationVersion(QStringLiteral("0.1.0"));
    app.setOrganizationName(QStringLiteral("Krane"));
    app.setQuitOnLastWindowClosed(false);

    if (QIcon::themeName().isEmpty()) {
        QIcon::setThemeName(QStringLiteral("Papirus-Dark"));
    }

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Krane Next — Remix OS-inspired desktop shell for LXQt + Openbox"));
    parser.addHelpOption();
    parser.addVersionOption();

    const QCommandLineOption toggleLauncherOpt(QStringLiteral("toggle-launcher"), QStringLiteral("Toggle Start drawer"));
    const QCommandLineOption togglePaletteOpt(QStringLiteral("toggle-palette"), QStringLiteral("Toggle Command Palette"));
    const QCommandLineOption toggleControlOpt(QStringLiteral("toggle-control-center"), QStringLiteral("Toggle Control Center"));
    const QCommandLineOption toggleNotifsOpt(QStringLiteral("toggle-notifications"), QStringLiteral("Toggle Notification Sidebar"));
    const QCommandLineOption volUpOpt(QStringLiteral("volume-up"), QStringLiteral("Increase volume by 5%"));
    const QCommandLineOption volDownOpt(QStringLiteral("volume-down"), QStringLiteral("Decrease volume by 5%"));
    const QCommandLineOption volMuteOpt(QStringLiteral("volume-mute"), QStringLiteral("Toggle audio mute"));
    const QCommandLineOption briUpOpt(QStringLiteral("brightness-up"), QStringLiteral("Increase brightness by 5%"));
    const QCommandLineOption briDownOpt(QStringLiteral("brightness-down"), QStringLiteral("Decrease brightness by 5%"));
    const QCommandLineOption reloadConfigOpt(QStringLiteral("reload-config"), QStringLiteral("Reload configuration file"));

    parser.addOptions({
        toggleLauncherOpt,
        togglePaletteOpt,
        toggleControlOpt,
        toggleNotifsOpt,
        volUpOpt,
        volDownOpt,
        volMuteOpt,
        briUpOpt,
        briDownOpt,
        reloadConfigOpt,
    });
    parser.process(app);

    // If launched with an IPC flag, forward to the running shell instance and exit.
    auto forwardIfSet = [&](const QCommandLineOption &opt, const QString &cmd) -> bool {
        if (parser.isSet(opt)) {
            krane::IpcService::sendCommand(cmd);
            return true;
        }
        return false;
    };
    if (forwardIfSet(toggleLauncherOpt, QStringLiteral("toggle-launcher")) ||
        forwardIfSet(togglePaletteOpt, QStringLiteral("toggle-palette")) ||
        forwardIfSet(toggleControlOpt, QStringLiteral("toggle-control-center")) ||
        forwardIfSet(toggleNotifsOpt, QStringLiteral("toggle-notifications")) ||
        forwardIfSet(volUpOpt, QStringLiteral("volume-up")) ||
        forwardIfSet(volDownOpt, QStringLiteral("volume-down")) ||
        forwardIfSet(volMuteOpt, QStringLiteral("volume-mute")) ||
        forwardIfSet(briUpOpt, QStringLiteral("brightness-up")) ||
        forwardIfSet(briDownOpt, QStringLiteral("brightness-down")) ||
        forwardIfSet(reloadConfigOpt, QStringLiteral("reload-config"))) {
        return 0;
    }

    // Core services (single unified daemon)
    krane::ConfigService configService;
    krane::ShellState shellState;
    krane::IpcService ipcService;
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

    // Keep Do Not Disturb synchronized between persistent config and live daemon
    notificationService.setDoNotDisturb(configService.doNotDisturb());
    QObject::connect(&configService, &krane::ConfigService::doNotDisturbChanged,
                     &notificationService, [&]() {
        notificationService.setDoNotDisturb(configService.doNotDisturb());
    });
    QObject::connect(&notificationService, &krane::NotificationService::doNotDisturbChanged,
                     &configService, [&]() {
        configService.setDoNotDisturb(notificationService.doNotDisturb());
    });

    // Forward hardware volume / brightness OSD events to ShellState
    QObject::connect(&audioService, &krane::AudioService::osdRequested,
                     &shellState, &krane::ShellState::showOsd);
    QObject::connect(&brightnessService, &krane::BrightnessService::osdRequested,
                     &shellState, &krane::ShellState::showOsd);

    // Wire IPC commands (from Openbox rc.xml keybindings or CLI invocations)
    QObject::connect(&ipcService, &krane::IpcService::commandReceived,
                     &shellState, [&](const QString &cmd) {
        if (cmd == QStringLiteral("toggle-launcher")) shellState.togglePopup(QStringLiteral("launcher"));
        else if (cmd == QStringLiteral("toggle-palette")) shellState.togglePopup(QStringLiteral("palette"));
        else if (cmd == QStringLiteral("toggle-control-center")) shellState.togglePopup(QStringLiteral("control"));
        else if (cmd == QStringLiteral("toggle-notifications")) shellState.togglePopup(QStringLiteral("notifications"));
        else if (cmd == QStringLiteral("volume-up")) audioService.changeVolume(5);
        else if (cmd == QStringLiteral("volume-down")) audioService.changeVolume(-5);
        else if (cmd == QStringLiteral("volume-mute")) audioService.toggleMute();
        else if (cmd == QStringLiteral("brightness-up")) brightnessService.changeBrightness(5);
        else if (cmd == QStringLiteral("brightness-down")) brightnessService.changeBrightness(-5);
        else if (cmd == QStringLiteral("reload-config")) configService.load();
    });

    ipcService.startServer();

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
