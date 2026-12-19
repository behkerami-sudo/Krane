#pragma once

#include <QAbstractNativeEventFilter>
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QWindow>
#include <QHash>

#include <xcb/xcb.h>
#include <xcb/xcb_ewmh.h>

namespace krane {

class X11WindowManager : public QObject, public QAbstractNativeEventFilter {
    Q_OBJECT

    Q_PROPERTY(QVariantList windows READ windows NOTIFY windowsChanged)
    Q_PROPERTY(QVariantList workspaces READ workspaces NOTIFY workspacesChanged)
    Q_PROPERTY(int currentWorkspace READ currentWorkspace NOTIFY currentWorkspaceChanged)
    Q_PROPERTY(int workspaceCount READ workspaceCount NOTIFY workspacesChanged)
    Q_PROPERTY(quint64 activeWindowId READ activeWindowId NOTIFY activeWindowChanged)
    Q_PROPERTY(bool compositorActive READ compositorActive NOTIFY compositorActiveChanged)
    Q_PROPERTY(bool x11Available READ x11Available CONSTANT)

public:
    explicit X11WindowManager(QObject *parent = nullptr);
    ~X11WindowManager() override;

    bool x11Available() const { return m_conn != nullptr; }
    bool compositorActive() const { return m_compositorActive; }

    QVariantList windows() const { return m_windows; }
    QVariantList workspaces() const { return m_workspaces; }
    int currentWorkspace() const { return m_currentWorkspace; }
    int workspaceCount() const { return m_workspaceCount; }
    quint64 activeWindowId() const { return m_activeWindowId; }

    // Configure QML shell windows for Openbox/EWMH
    Q_INVOKABLE void configureDockWindow(QWindow *window, int bottomHeight);
    Q_INVOKABLE void configureDesktopWindow(QWindow *window);
    Q_INVOKABLE void configureOverlayWindow(QWindow *window, bool keepAbove = true, bool skipTaskbar = true);
    Q_INVOKABLE void updateDockStrut(QWindow *window, int bottomHeight);

    // Taskbar & workspace actions
    Q_INVOKABLE void activateOrMinimize(quint64 windowId);
    Q_INVOKABLE void closeWindow(quint64 windowId);
    Q_INVOKABLE void switchWorkspace(int index);
    Q_INVOKABLE void cycleWorkspace(int delta);
    Q_INVOKABLE void refresh();

    bool nativeEventFilter(const QByteArray &eventType, void *message, qintptr *result) override;

signals:
    void windowsChanged();
    void workspacesChanged();
    void currentWorkspaceChanged();
    void activeWindowChanged();
    void compositorActiveChanged();

private:
    void initXcb();
    void setWindowType(xcb_window_t win, xcb_atom_t typeAtom);
    void setWindowStateAtoms(xcb_window_t win, const QList<xcb_atom_t> &atoms);
    void setStickyAllDesktops(xcb_window_t win);
    void sendClientMessage(xcb_window_t target, xcb_atom_t type, uint32_t d0, uint32_t d1 = 0, uint32_t d2 = 0);

    void updateCompositorState();
    void updateWorkspaces();
    void updateWindowList();

    QString readWindowTitle(xcb_window_t win);
    QString readWindowClass(xcb_window_t win);
    int readWindowDesktop(xcb_window_t win);
    bool isWindowHiddenOrSkipTaskbar(xcb_window_t win, bool &isMinimized, bool &isUrgent);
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
    int m_currentWorkspace = 0;
    int m_workspaceCount = 4;
    quint64 m_activeWindowId = 0;
    bool m_compositorActive = false;
};

} // namespace krane
