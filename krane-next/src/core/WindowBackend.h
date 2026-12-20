#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QWindow>

namespace krane {

// Window manager abstraction so the X11/Openbox implementation can be joined
// later by a Wayland backend (e.g. wlr-layer-shell / ext-workspace) without
// modifying QML views or system services.
class WindowBackend : public QObject {
    Q_OBJECT

    Q_PROPERTY(QVariantList windows READ windows NOTIFY windowsChanged)
    Q_PROPERTY(int openAppWindowCount READ openAppWindowCount NOTIFY windowsChanged)
    Q_PROPERTY(QVariantList workspaces READ workspaces NOTIFY workspacesChanged)
    Q_PROPERTY(int currentWorkspace READ currentWorkspace NOTIFY currentWorkspaceChanged)
    Q_PROPERTY(int workspaceCount READ workspaceCount NOTIFY workspacesChanged)
    Q_PROPERTY(quint64 activeWindowId READ activeWindowId NOTIFY activeWindowChanged)
    Q_PROPERTY(bool hasMaximizedWindow READ hasMaximizedWindow NOTIFY windowsChanged)
    Q_PROPERTY(bool compositorActive READ compositorActive NOTIFY compositorActiveChanged)
    Q_PROPERTY(bool x11Available READ x11Available CONSTANT)
    Q_PROPERTY(QString backendName READ backendName CONSTANT)

public:
    explicit WindowBackend(QObject *parent = nullptr) : QObject(parent) {}
    ~WindowBackend() override = default;

    virtual bool x11Available() const = 0;
    virtual QString backendName() const = 0;
    virtual bool compositorActive() const = 0;

    virtual QVariantList windows() const = 0;
    virtual int openAppWindowCount() const { return windows().size(); }
    virtual QVariantList workspaces() const = 0;
    virtual int currentWorkspace() const = 0;
    virtual int workspaceCount() const = 0;
    virtual quint64 activeWindowId() const = 0;
    virtual bool hasMaximizedWindow() const { return false; }

    Q_INVOKABLE virtual void configureDockWindow(QWindow *window, int strutSize, const QString &edge = QStringLiteral("bottom")) = 0;
    Q_INVOKABLE virtual void configureDesktopWindow(QWindow *window) = 0;
    Q_INVOKABLE virtual void configureOverlayWindow(QWindow *window, bool keepAbove = true, bool skipTaskbar = true,
                                                    const QString &role = QStringLiteral("popup")) = 0;
    Q_INVOKABLE virtual void updateDockStrut(QWindow *window, int strutSize, const QString &edge = QStringLiteral("bottom")) = 0;
    Q_INVOKABLE virtual void raiseWindow(QWindow *window) = 0;
    Q_INVOKABLE virtual void lowerWindow(QWindow *window) = 0;
    Q_INVOKABLE virtual void enforceShellStacking(bool dockShouldBeVisible) = 0;

    Q_INVOKABLE virtual void activateOrMinimize(quint64 windowId) = 0;
    Q_INVOKABLE virtual void minimizeWindow(quint64 windowId) = 0;
    Q_INVOKABLE virtual void maximizeOrRestoreWindow(quint64 windowId) = 0;
    Q_INVOKABLE virtual void closeWindow(quint64 windowId) = 0;
    Q_INVOKABLE virtual void switchWorkspace(int index) = 0;
    Q_INVOKABLE virtual void cycleWorkspace(int delta) = 0;
    Q_INVOKABLE virtual void refresh() = 0;

signals:
    void windowsChanged();
    void workspacesChanged();
    void currentWorkspaceChanged();
    void activeWindowChanged();
    void compositorActiveChanged();
};

} // namespace krane
