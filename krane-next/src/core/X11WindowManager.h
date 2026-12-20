#pragma once

#include "WindowBackend.h"

#include <QAbstractNativeEventFilter>
#include <QHash>
#include <QList>
#include <QPointer>
#include <QTimer>

#include <xcb/xcb.h>
#include <xcb/xcb_ewmh.h>

namespace krane {

class X11WindowManager : public WindowBackend, public QAbstractNativeEventFilter {
    Q_OBJECT

public:
    explicit X11WindowManager(QObject *parent = nullptr);
    ~X11WindowManager() override;

    bool x11Available() const override { return m_conn != nullptr; }
    QString backendName() const override { return QStringLiteral("X11 / EWMH (Openbox)"); }
    bool compositorActive() const override { return m_compositorActive; }

    QVariantList windows() const override { return m_windows; }
    int openAppWindowCount() const override { return static_cast<int>(m_windows.size()); }
    QVariantList workspaces() const override { return m_workspaces; }
    int currentWorkspace() const override { return m_currentWorkspace; }
    int workspaceCount() const override { return m_workspaceCount; }
    quint64 activeWindowId() const override { return m_activeWindowId; }
    bool hasMaximizedWindow() const override { return m_hasMaximizedWindow; }

    Q_INVOKABLE void configureDockWindow(QWindow *window, int strutSize, const QString &edge = QStringLiteral("bottom")) override;
    Q_INVOKABLE void configureDesktopWindow(QWindow *window) override;
    Q_INVOKABLE void configureOverlayWindow(QWindow *window, bool keepAbove = true, bool skipTaskbar = true,
                                            const QString &role = QStringLiteral("popup")) override;
    Q_INVOKABLE void updateDockStrut(QWindow *window, int strutSize, const QString &edge = QStringLiteral("bottom")) override;
    Q_INVOKABLE void raiseWindow(QWindow *window) override;
    Q_INVOKABLE void lowerWindow(QWindow *window) override;
    Q_INVOKABLE void enforceShellStacking(bool dockShouldBeVisible) override;

    Q_INVOKABLE void activateOrMinimize(quint64 windowId) override;
    Q_INVOKABLE void minimizeWindow(quint64 windowId) override;
    Q_INVOKABLE void maximizeOrRestoreWindow(quint64 windowId) override;
    Q_INVOKABLE void closeWindow(quint64 windowId) override;
    Q_INVOKABLE void switchWorkspace(int index) override;
    Q_INVOKABLE void cycleWorkspace(int delta) override;
    Q_INVOKABLE void refresh() override;

    bool nativeEventFilter(const QByteArray &eventType, void *message, qintptr *result) override;

private:
    void initXcb();
    void setWindowType(xcb_window_t win, xcb_atom_t typeAtom);
    void setWindowStateAtoms(xcb_window_t win, const QList<xcb_atom_t> &atoms);
    void setStickyAllDesktops(xcb_window_t win);
    void setNoFocusHint(xcb_window_t win);
    void sendWindowStateClientMessage(xcb_window_t win, uint32_t action, xcb_atom_t prop1, xcb_atom_t prop2 = XCB_ATOM_NONE, bool flush = true);
    void sendClientMessage(xcb_window_t target, xcb_atom_t type, uint32_t d0, uint32_t d1 = 0, uint32_t d2 = 0, uint32_t d3 = 0, bool flush = true);
    void raiseWindowInternal(QWindow *window, bool flush);
    void lowerWindowInternal(QWindow *window, bool flush);
    void ensureWindowPropertyMask(xcb_window_t win);
    void scheduleRefresh(bool includeWorkspaces);

    void updateCompositorState();
    void updateWorkspaces();
    void updateWindowList();

    QString readWindowTitle(xcb_window_t win);
    QString readWindowClass(xcb_window_t win);
    int readWindowDesktop(xcb_window_t win);
    bool isWindowHiddenOrSkipTaskbar(xcb_window_t win, bool &isMinimized, bool &isUrgent, bool &isMaximized);
    QString resolveIconNameForClass(const QString &wmClass) const;

    xcb_connection_t *m_conn = nullptr;
    xcb_screen_t *m_screen = nullptr;
    xcb_ewmh_connection_t m_ewmh{};
    bool m_ewmhReady = false;
    xcb_atom_t m_cmAtom = XCB_ATOM_NONE;
    xcb_atom_t m_wmChangeStateAtom = XCB_ATOM_NONE;

    QVariantList m_windows;
    QVariantList m_workspaces;
    QHash<xcb_window_t, bool> m_trackedWindows;
    mutable QHash<QString, QString> m_iconNameCache;
    int m_currentWorkspace = 0;
    int m_workspaceCount = 4;
    quint64 m_activeWindowId = 0;
    bool m_hasMaximizedWindow = false;
    bool m_compositorActive = false;

    QPointer<QWindow> m_dockWindow;
    QPointer<QWindow> m_desktopWindow;
    int m_lastStrutSize = 0;
    QString m_lastDockEdge = QStringLiteral("bottom");
    xcb_window_t m_lastStrutWin = XCB_WINDOW_NONE;
    uint32_t m_lastStrutValue = 0;
    uint32_t m_lastStrutStartX = 0;
    uint32_t m_lastStrutEndX = 0;
    bool m_hasLastStrut = false;

    QTimer m_refreshTimer;
    bool m_pendingWorkspaces = false;
};

} // namespace krane
