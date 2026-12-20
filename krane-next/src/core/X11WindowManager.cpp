#include "X11WindowManager.h"

#include <QCoreApplication>
#include <QGuiApplication>
#include <QIcon>
#include <QScreen>
#include <QVariantMap>
#include <cstdlib>
#include <cstring>

#include <X11/Xlib-xcb.h>
#include <xcb/xcb_icccm.h>

namespace krane {

X11WindowManager::X11WindowManager(QObject *parent)
    : WindowBackend(parent)
{
    m_refreshTimer.setSingleShot(true);
    m_refreshTimer.setInterval(50);
    connect(&m_refreshTimer, &QTimer::timeout, this, [this]() {
        if (m_pendingWorkspaces) {
            m_pendingWorkspaces = false;
            updateWorkspaces();
        }
        updateWindowList();
    });

    initXcb();
    if (m_conn) {
        QCoreApplication::instance()->installNativeEventFilter(this);
        refresh();
    }
}

X11WindowManager::~X11WindowManager()
{
    if (m_conn) {
        QCoreApplication::instance()->removeNativeEventFilter(this);
    }
    if (m_ewmhReady) {
        xcb_ewmh_connection_wipe(&m_ewmh);
        m_ewmhReady = false;
    }
}

void X11WindowManager::ensureWindowPropertyMask(xcb_window_t win)
{
    if (!m_conn || win == XCB_WINDOW_NONE) return;
    // Preserve any existing event mask already set by Qt/XCB on this window
    uint32_t mask = XCB_EVENT_MASK_PROPERTY_CHANGE;
    const xcb_get_window_attributes_cookie_t cookie = xcb_get_window_attributes(m_conn, win);
    if (auto *reply = xcb_get_window_attributes_reply(m_conn, cookie, nullptr)) {
        mask |= reply->your_event_mask;
        std::free(reply);
    }
    xcb_change_window_attributes(m_conn, win, XCB_CW_EVENT_MASK, &mask);
}

void X11WindowManager::initXcb()
{
    if (!qGuiApp) {
        return;
    }
    auto *x11App = qGuiApp->nativeInterface<QNativeInterface::QX11Application>();
    if (!x11App) {
        return;
    }

    Display *display = x11App->display();
    if (!display) {
        return;
    }

    m_conn = XGetXCBConnection(display);
    if (!m_conn) {
        return;
    }

    const int defaultScreen = DefaultScreen(display);
    xcb_screen_iterator_t iter = xcb_setup_roots_iterator(xcb_get_setup(m_conn));
    for (int i = 0; i < defaultScreen && iter.rem > 0; ++i) {
        xcb_screen_next(&iter);
    }
    m_screen = iter.data;
    if (!m_screen) {
        return;
    }

    xcb_intern_atom_cookie_t *cookies = xcb_ewmh_init_atoms(m_conn, &m_ewmh);
    if (xcb_ewmh_init_atoms_replies(&m_ewmh, cookies, nullptr)) {
        m_ewmhReady = true;
    }

    const QByteArray cmName = QByteArray("_NET_WM_CM_S") + QByteArray::number(defaultScreen);
    xcb_intern_atom_cookie_t cmCookie = xcb_intern_atom(m_conn, 0, static_cast<uint16_t>(cmName.size()), cmName.constData());
    if (auto *reply = xcb_intern_atom_reply(m_conn, cmCookie, nullptr)) {
        m_cmAtom = reply->atom;
        std::free(reply);
    }

    static const char *changeStateName = "WM_CHANGE_STATE";
    xcb_intern_atom_cookie_t csCookie = xcb_intern_atom(m_conn, 0, static_cast<uint16_t>(std::strlen(changeStateName)), changeStateName);
    if (auto *reply = xcb_intern_atom_reply(m_conn, csCookie, nullptr)) {
        m_wmChangeStateAtom = reply->atom;
        std::free(reply);
    }

    ensureWindowPropertyMask(m_screen->root);
    xcb_flush(m_conn);
}

void X11WindowManager::setWindowType(xcb_window_t win, xcb_atom_t typeAtom)
{
    if (!m_ewmhReady || win == XCB_WINDOW_NONE) return;
    xcb_ewmh_set_wm_window_type(&m_ewmh, win, 1, &typeAtom);
}

void X11WindowManager::setWindowStateAtoms(xcb_window_t win, const QList<xcb_atom_t> &atoms)
{
    if (!m_ewmhReady || win == XCB_WINDOW_NONE || atoms.isEmpty()) return;
    xcb_ewmh_set_wm_state(&m_ewmh, win, static_cast<uint32_t>(atoms.size()), const_cast<xcb_atom_t *>(atoms.constData()));
}

void X11WindowManager::setStickyAllDesktops(xcb_window_t win)
{
    if (!m_ewmhReady || win == XCB_WINDOW_NONE) return;
    constexpr uint32_t allDesktops = 0xFFFFFFFFu;
    xcb_change_property(
        m_conn,
        XCB_PROP_MODE_REPLACE,
        win,
        m_ewmh._NET_WM_DESKTOP,
        XCB_ATOM_CARDINAL,
        32,
        1,
        &allDesktops
    );
}

void X11WindowManager::setNoFocusHint(xcb_window_t win)
{
    if (!m_conn || win == XCB_WINDOW_NONE) return;
    xcb_icccm_wm_hints_t hints{};
    xcb_icccm_wm_hints_set_input(&hints, 0);
    xcb_icccm_set_wm_hints(m_conn, win, &hints);
}

void X11WindowManager::configureDockWindow(QWindow *window, int strutSize, const QString &edge)
{
    if (!m_ewmhReady || !window) return;
    m_dockWindow = window;
    m_lastStrutSize = strutSize;
    m_lastDockEdge = edge;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());

    setWindowType(win, m_ewmh._NET_WM_WINDOW_TYPE_DOCK);
    setStickyAllDesktops(win);
    setNoFocusHint(win);

    // Pre-map property hints for Openbox before initial mapping
    setWindowStateAtoms(win, {
        m_ewmh._NET_WM_STATE_STICKY,
        m_ewmh._NET_WM_STATE_ABOVE,
        m_ewmh._NET_WM_STATE_SKIP_TASKBAR,
        m_ewmh._NET_WM_STATE_SKIP_PAGER,
    });

    // Post-map EWMH ClientMessages: Openbox ignores direct property changes on mapped windows
    if (window->isVisible()) {
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_STICKY);
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_ABOVE);
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_SKIP_TASKBAR, m_ewmh._NET_WM_STATE_SKIP_PAGER);
        raiseWindow(window);
    }

    updateDockStrut(window, strutSize, edge);
}

void X11WindowManager::raiseWindowInternal(QWindow *window, bool flush)
{
    if (!m_conn || !window) return;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());
    if (win == XCB_WINDOW_NONE) return;
    const uint32_t values[] = { XCB_STACK_MODE_ABOVE };
    xcb_configure_window(m_conn, win, XCB_CONFIG_WINDOW_STACK_MODE, values);
    if (flush) xcb_flush(m_conn);
}

void X11WindowManager::lowerWindowInternal(QWindow *window, bool flush)
{
    if (!m_conn || !window) return;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());
    if (win == XCB_WINDOW_NONE) return;
    const uint32_t values[] = { XCB_STACK_MODE_BELOW };
    xcb_configure_window(m_conn, win, XCB_CONFIG_WINDOW_STACK_MODE, values);
    if (flush) xcb_flush(m_conn);
}

void X11WindowManager::raiseWindow(QWindow *window)
{
    raiseWindowInternal(window, true);
}

void X11WindowManager::lowerWindow(QWindow *window)
{
    lowerWindowInternal(window, true);
}

void X11WindowManager::enforceShellStacking(bool dockShouldBeVisible)
{
    if (!m_ewmhReady) return;
    bool didWork = false;
    if (m_desktopWindow && m_desktopWindow->isVisible()) {
        const xcb_window_t dwin = static_cast<xcb_window_t>(m_desktopWindow->winId());
        setWindowType(dwin, m_ewmh._NET_WM_WINDOW_TYPE_DESKTOP);
        sendWindowStateClientMessage(dwin, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_BELOW, m_ewmh._NET_WM_STATE_STICKY, false);
        lowerWindowInternal(m_desktopWindow, false);
        didWork = true;
    }
    if (dockShouldBeVisible && m_dockWindow && m_dockWindow->isVisible()) {
        const xcb_window_t pwin = static_cast<xcb_window_t>(m_dockWindow->winId());
        setWindowType(pwin, m_ewmh._NET_WM_WINDOW_TYPE_DOCK);
        sendWindowStateClientMessage(pwin, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_ABOVE, m_ewmh._NET_WM_STATE_STICKY, false);
        raiseWindowInternal(m_dockWindow, false);
        updateDockStrut(m_dockWindow, m_lastStrutSize, m_lastDockEdge);
        didWork = false; // updateDockStrut already flushes if strut changed
        xcb_flush(m_conn);
    } else if (didWork && m_conn) {
        xcb_flush(m_conn);
    }
}

void X11WindowManager::updateDockStrut(QWindow *window, int strutSize, const QString &edge)
{
    if (!m_ewmhReady || !m_screen || !window) return;
    m_lastStrutSize = strutSize;
    m_lastDockEdge = edge;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());

    QScreen *screen = window->screen() ? window->screen() : QGuiApplication::primaryScreen();
    const QRect geom = screen ? screen->geometry() : QRect(0, 0, 1920, 1200);
    const qreal dpr = screen ? screen->devicePixelRatio() : 1.0;

    const uint32_t startX = static_cast<uint32_t>(qMax(0, qRound(geom.x() * dpr)));
    const uint32_t endX = static_cast<uint32_t>(qMax(0, qRound((geom.x() + geom.width() - 1) * dpr)));

    uint32_t partial[12] = {};
    uint32_t legacy[4] = {};

    if (edge == QStringLiteral("top")) {
        const int screenTopPx = qRound(geom.y() * dpr);
        const uint32_t topStrut = (strutSize <= 0)
            ? 0u
            : static_cast<uint32_t>(qMax(0, screenTopPx + qRound(strutSize * dpr)));
        partial[2] = topStrut;
        partial[8] = startX;
        partial[9] = endX;
        legacy[2] = topStrut;
    } else {
        // EWMH bottom strut is measured from the bottom edge of the root window
        const int rootHeight = static_cast<int>(m_screen->height_in_pixels);
        const int screenBottomPx = qRound((geom.y() + geom.height()) * dpr);
        const int offsetBelow = qMax(0, rootHeight - screenBottomPx);
        const uint32_t bottomStrut = (strutSize <= 0)
            ? 0u
            : static_cast<uint32_t>(qMax(0, offsetBelow + qRound(strutSize * dpr)));
        partial[3] = bottomStrut;
        partial[10] = startX;
        partial[11] = endX;
        legacy[3] = bottomStrut;
    }

    const uint32_t activeStrut = (edge == QStringLiteral("top")) ? partial[2] : partial[3];
    if (m_hasLastStrut && m_lastStrutWin == win && m_lastStrutValue == activeStrut &&
        m_lastStrutStartX == startX && m_lastStrutEndX == endX && m_lastDockEdge == edge) {
        return;
    }
    m_hasLastStrut = true;
    m_lastStrutWin = win;
    m_lastStrutValue = activeStrut;
    m_lastStrutStartX = startX;
    m_lastStrutEndX = endX;

    xcb_change_property(
        m_conn,
        XCB_PROP_MODE_REPLACE,
        win,
        m_ewmh._NET_WM_STRUT_PARTIAL,
        XCB_ATOM_CARDINAL,
        32,
        12,
        partial
    );

    xcb_change_property(
        m_conn,
        XCB_PROP_MODE_REPLACE,
        win,
        m_ewmh._NET_WM_STRUT,
        XCB_ATOM_CARDINAL,
        32,
        4,
        legacy
    );

    xcb_flush(m_conn);
}

void X11WindowManager::configureDesktopWindow(QWindow *window)
{
    if (!m_ewmhReady || !window) return;
    m_desktopWindow = window;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());

    setWindowType(win, m_ewmh._NET_WM_WINDOW_TYPE_DESKTOP);
    setStickyAllDesktops(win);
    setWindowStateAtoms(win, {
        m_ewmh._NET_WM_STATE_STICKY,
        m_ewmh._NET_WM_STATE_BELOW,
        m_ewmh._NET_WM_STATE_SKIP_TASKBAR,
        m_ewmh._NET_WM_STATE_SKIP_PAGER,
    });

    // Crucial X11/Openbox fix: send post-map BELOW ClientMessage and lower the desktop window
    // so it can never cover the bottom panel or normal windows after boot or click.
    if (window->isVisible()) {
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_STICKY);
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_BELOW);
        sendWindowStateClientMessage(win, 1 /* _NET_WM_STATE_ADD */, m_ewmh._NET_WM_STATE_SKIP_TASKBAR, m_ewmh._NET_WM_STATE_SKIP_PAGER);
        lowerWindow(window);
    }

    xcb_flush(m_conn);
}

void X11WindowManager::configureOverlayWindow(QWindow *window, bool keepAbove, bool skipTaskbar, const QString &role)
{
    if (!m_ewmhReady || !window) return;
    const xcb_window_t win = static_cast<xcb_window_t>(window->winId());

    xcb_atom_t typeAtom = m_ewmh._NET_WM_WINDOW_TYPE_UTILITY;
    if (role == QStringLiteral("notification") || role == QStringLiteral("osd")) {
        typeAtom = m_ewmh._NET_WM_WINDOW_TYPE_NOTIFICATION;
    } else if (role == QStringLiteral("dock") || role == QStringLiteral("sidebar")) {
        typeAtom = m_ewmh._NET_WM_WINDOW_TYPE_DOCK;
    } else if (role == QStringLiteral("dialog")) {
        typeAtom = m_ewmh._NET_WM_WINDOW_TYPE_DIALOG;
    }

    setWindowType(win, typeAtom);
    setStickyAllDesktops(win);

    QList<xcb_atom_t> states = {m_ewmh._NET_WM_STATE_STICKY};
    if (keepAbove) states.append(m_ewmh._NET_WM_STATE_ABOVE);
    if (skipTaskbar) {
        states.append(m_ewmh._NET_WM_STATE_SKIP_TASKBAR);
        states.append(m_ewmh._NET_WM_STATE_SKIP_PAGER);
    }
    setWindowStateAtoms(win, states);

    xcb_flush(m_conn);
}

void X11WindowManager::sendWindowStateClientMessage(xcb_window_t win, uint32_t action, xcb_atom_t prop1, xcb_atom_t prop2, bool flush)
{
    if (!m_ewmhReady || win == XCB_WINDOW_NONE) return;
    sendClientMessage(win, m_ewmh._NET_WM_STATE, action, prop1, prop2, 2, flush);
}

void X11WindowManager::sendClientMessage(xcb_window_t target, xcb_atom_t type, uint32_t d0, uint32_t d1, uint32_t d2, uint32_t d3, bool flush)
{
    if (!m_conn || !m_screen) return;

    xcb_client_message_event_t ev{};
    ev.response_type = XCB_CLIENT_MESSAGE;
    ev.window = target;
    ev.type = type;
    ev.format = 32;
    ev.data.data32[0] = d0;
    ev.data.data32[1] = d1;
    ev.data.data32[2] = d2;
    ev.data.data32[3] = d3;

    xcb_send_event(
        m_conn,
        0,
        m_screen->root,
        XCB_EVENT_MASK_SUBSTRUCTURE_REDIRECT | XCB_EVENT_MASK_SUBSTRUCTURE_NOTIFY,
        reinterpret_cast<const char *>(&ev)
    );
    if (flush) xcb_flush(m_conn);
}

void X11WindowManager::activateOrMinimize(quint64 windowId)
{
    if (!m_ewmhReady || windowId == 0) return;
    const auto win = static_cast<xcb_window_t>(windowId);

    bool isMinimized = false;
    bool isUrgent = false;
    bool isMaximized = false;
    isWindowHiddenOrSkipTaskbar(win, isMinimized, isUrgent, isMaximized);

    if (!isMinimized && m_activeWindowId == windowId && m_wmChangeStateAtom != XCB_ATOM_NONE) {
        sendClientMessage(win, m_wmChangeStateAtom, XCB_ICCCM_WM_STATE_ICONIC);
        return;
    }

    const int winDesktop = readWindowDesktop(win);
    if (winDesktop >= 0 && winDesktop != m_currentWorkspace) {
        switchWorkspace(winDesktop);
    }

    sendClientMessage(win, m_ewmh._NET_ACTIVE_WINDOW, 2, XCB_CURRENT_TIME, static_cast<uint32_t>(m_activeWindowId));
}

void X11WindowManager::minimizeWindow(quint64 windowId)
{
    if (!m_ewmhReady || windowId == 0 || m_wmChangeStateAtom == XCB_ATOM_NONE) return;
    sendClientMessage(static_cast<xcb_window_t>(windowId), m_wmChangeStateAtom, XCB_ICCCM_WM_STATE_ICONIC);
}

void X11WindowManager::maximizeOrRestoreWindow(quint64 windowId)
{
    if (!m_ewmhReady || windowId == 0) return;
    const auto win = static_cast<xcb_window_t>(windowId);
    sendWindowStateClientMessage(
        win,
        2 /* _NET_WM_STATE_TOGGLE */,
        m_ewmh._NET_WM_STATE_MAXIMIZED_VERT,
        m_ewmh._NET_WM_STATE_MAXIMIZED_HORZ
    );
}

void X11WindowManager::closeWindow(quint64 windowId)
{
    if (!m_ewmhReady || windowId == 0) return;
    sendClientMessage(static_cast<xcb_window_t>(windowId), m_ewmh._NET_CLOSE_WINDOW, XCB_CURRENT_TIME, 2);
}

void X11WindowManager::switchWorkspace(int index)
{
    if (!m_ewmhReady || !m_screen) return;
    const int clamped = qBound(0, index, qMax(0, m_workspaceCount - 1));
    sendClientMessage(m_screen->root, m_ewmh._NET_CURRENT_DESKTOP, static_cast<uint32_t>(clamped), XCB_CURRENT_TIME);
}

void X11WindowManager::cycleWorkspace(int delta)
{
    if (m_workspaceCount <= 1) return;
    int next = (m_currentWorkspace + delta) % m_workspaceCount;
    if (next < 0) next += m_workspaceCount;
    switchWorkspace(next);
}

void X11WindowManager::scheduleRefresh(bool includeWorkspaces)
{
    if (includeWorkspaces) {
        m_pendingWorkspaces = true;
    }
    if (!m_refreshTimer.isActive()) {
        m_refreshTimer.start();
    }
}

void X11WindowManager::refresh()
{
    if (!m_ewmhReady) return;
    m_iconNameCache.clear();
    updateCompositorState();
    updateWorkspaces();
    updateWindowList();
}

void X11WindowManager::updateCompositorState()
{
    if (!m_conn || m_cmAtom == XCB_ATOM_NONE) return;
    bool active = false;
    xcb_get_selection_owner_cookie_t cookie = xcb_get_selection_owner(m_conn, m_cmAtom);
    if (auto *reply = xcb_get_selection_owner_reply(m_conn, cookie, nullptr)) {
        active = (reply->owner != XCB_WINDOW_NONE);
        std::free(reply);
    }
    if (active != m_compositorActive) {
        m_compositorActive = active;
        emit compositorActiveChanged();
    }
}

void X11WindowManager::updateWorkspaces()
{
    uint32_t count = 1;
    if (!xcb_ewmh_get_number_of_desktops_reply(&m_ewmh, xcb_ewmh_get_number_of_desktops(&m_ewmh, 0), &count, nullptr)) {
        count = static_cast<uint32_t>(qMax(1, m_workspaceCount));
    }
    m_workspaceCount = qMax(1, static_cast<int>(count));

    uint32_t current = 0;
    if (!xcb_ewmh_get_current_desktop_reply(&m_ewmh, xcb_ewmh_get_current_desktop(&m_ewmh, 0), &current, nullptr)) {
        current = static_cast<uint32_t>(m_currentWorkspace);
    }
    const int newCurrent = qBound(0, static_cast<int>(current), m_workspaceCount - 1);
    const bool currentChanged = (newCurrent != m_currentWorkspace);
    m_currentWorkspace = newCurrent;

    QStringList names;
    xcb_ewmh_get_utf8_strings_reply_t namesReply{};
    if (xcb_ewmh_get_desktop_names_reply(&m_ewmh, xcb_ewmh_get_desktop_names(&m_ewmh, 0), &namesReply, nullptr)) {
        const char *ptr = namesReply.strings;
        const char *end = namesReply.strings + namesReply.strings_len;
        while (ptr < end) {
            const size_t len = ::strnlen(ptr, static_cast<size_t>(end - ptr));
            names.append(QString::fromUtf8(ptr, static_cast<qsizetype>(len)));
            ptr += len + 1;
        }
        xcb_ewmh_get_utf8_strings_reply_wipe(&namesReply);
    }

    QVariantList list;
    for (int i = 0; i < m_workspaceCount; ++i) {
        const QString label = (i < names.size() && !names.at(i).isEmpty())
            ? names.at(i)
            : QString::number(i + 1);
        list.append(QVariantMap{
            {QStringLiteral("index"), i},
            {QStringLiteral("name"), label},
            {QStringLiteral("active"), i == m_currentWorkspace},
            {QStringLiteral("windowCount"), 0},
        });
    }

    if (list != m_workspaces) {
        m_workspaces = list;
        emit workspacesChanged();
    }
    if (currentChanged) {
        emit currentWorkspaceChanged();
    }
}

void X11WindowManager::updateWindowList()
{
    xcb_window_t activeWin = XCB_WINDOW_NONE;
    if (xcb_ewmh_get_active_window_reply(&m_ewmh, xcb_ewmh_get_active_window(&m_ewmh, 0), &activeWin, nullptr)) {
        const quint64 newActive = static_cast<quint64>(activeWin);
        if (newActive != m_activeWindowId) {
            m_activeWindowId = newActive;
            emit activeWindowChanged();
        }
    }

    xcb_ewmh_get_windows_reply_t listReply{};
    const xcb_get_property_cookie_t listCookie = xcb_ewmh_get_client_list(&m_ewmh, 0);
    if (!xcb_ewmh_get_client_list_reply(&m_ewmh, listCookie, &listReply, nullptr)) {
        return;
    }

    QVariantList out;
    QHash<xcb_window_t, bool> seen;
    QHash<int, int> workspaceCounts;

    for (uint32_t i = 0; i < listReply.windows_len; ++i) {
        const xcb_window_t win = listReply.windows[i];
        seen.insert(win, true);

        if (!m_trackedWindows.contains(win)) {
            ensureWindowPropertyMask(win);
            m_trackedWindows.insert(win, true);
        }

        bool isMinimized = false;
        bool isUrgent = false;
        bool isMaximized = false;
        if (isWindowHiddenOrSkipTaskbar(win, isMinimized, isUrgent, isMaximized)) {
            continue;
        }

        const int desktop = readWindowDesktop(win);
        if (desktop >= 0) {
            workspaceCounts[desktop] += 1;
        }

        const QString wmClass = readWindowClass(win);
        const QString title = readWindowTitle(win);

        out.append(QVariantMap{
            {QStringLiteral("windowId"), static_cast<quint64>(win)},
            {QStringLiteral("title"), title.isEmpty() ? wmClass : title},
            {QStringLiteral("wmClass"), wmClass},
            {QStringLiteral("iconName"), resolveIconNameForClass(wmClass)},
            {QStringLiteral("desktop"), desktop},
            {QStringLiteral("active"), static_cast<quint64>(win) == m_activeWindowId},
            {QStringLiteral("minimized"), isMinimized},
            {QStringLiteral("maximized"), isMaximized},
            {QStringLiteral("urgent"), isUrgent},
        });
    }

    xcb_ewmh_get_windows_reply_wipe(&listReply);

    for (auto it = m_trackedWindows.begin(); it != m_trackedWindows.end();) {
        if (!seen.contains(it.key())) {
            it = m_trackedWindows.erase(it);
        } else {
            ++it;
        }
    }

    bool wsCountChanged = false;
    for (int i = 0; i < m_workspaces.size(); ++i) {
        QVariantMap ws = m_workspaces.at(i).toMap();
        const int newCount = workspaceCounts.value(i, 0);
        if (ws.value(QStringLiteral("windowCount")).toInt() != newCount) {
            ws.insert(QStringLiteral("windowCount"), newCount);
            m_workspaces[i] = ws;
            wsCountChanged = true;
        }
    }

    if (wsCountChanged) {
        emit workspacesChanged();
    }
    bool hasMax = false;
    for (const QVariant &v : out) {
        const QVariantMap wm = v.toMap();
        const int ws = wm.value(QStringLiteral("desktop")).toInt();
        if ((ws == -1 || ws == m_currentWorkspace) &&
            !wm.value(QStringLiteral("minimized")).toBool() &&
            wm.value(QStringLiteral("maximized")).toBool()) {
            hasMax = true;
            break;
        }
    }
    const bool maxChanged = (hasMax != m_hasMaximizedWindow);
    m_hasMaximizedWindow = hasMax;

    if (out != m_windows || maxChanged) {
        m_windows = out;
        emit windowsChanged();
    }
}

QString X11WindowManager::readWindowTitle(xcb_window_t win)
{
    xcb_ewmh_get_utf8_strings_reply_t nameReply{};
    if (xcb_ewmh_get_wm_name_reply(&m_ewmh, xcb_ewmh_get_wm_name(&m_ewmh, win), &nameReply, nullptr)) {
        const QString s = QString::fromUtf8(nameReply.strings, static_cast<qsizetype>(nameReply.strings_len));
        xcb_ewmh_get_utf8_strings_reply_wipe(&nameReply);
        if (!s.isEmpty()) return s;
    }

    xcb_icccm_get_text_property_reply_t prop{};
    if (xcb_icccm_get_wm_name_reply(m_conn, xcb_icccm_get_wm_name(m_conn, win), &prop, nullptr)) {
        const QString s = QString::fromLocal8Bit(prop.name, static_cast<qsizetype>(prop.name_len));
        xcb_icccm_get_text_property_reply_wipe(&prop);
        return s;
    }
    return {};
}

QString X11WindowManager::readWindowClass(xcb_window_t win)
{
    xcb_icccm_get_wm_class_reply_t prop{};
    if (xcb_icccm_get_wm_class_reply(m_conn, xcb_icccm_get_wm_class(m_conn, win), &prop, nullptr)) {
        QString cls;
        if (prop.class_name && prop.class_name[0] != '\0') {
            cls = QString::fromLocal8Bit(prop.class_name);
        } else if (prop.instance_name && prop.instance_name[0] != '\0') {
            cls = QString::fromLocal8Bit(prop.instance_name);
        }
        xcb_icccm_get_wm_class_reply_wipe(&prop);
        return cls;
    }
    return {};
}

int X11WindowManager::readWindowDesktop(xcb_window_t win)
{
    uint32_t desktop = 0;
    if (xcb_ewmh_get_wm_desktop_reply(&m_ewmh, xcb_ewmh_get_wm_desktop(&m_ewmh, win), &desktop, nullptr)) {
        if (desktop == 0xFFFFFFFFu) return -1;
        return static_cast<int>(desktop);
    }
    return 0;
}

bool X11WindowManager::isWindowHiddenOrSkipTaskbar(xcb_window_t win, bool &isMinimized, bool &isUrgent, bool &isMaximized)
{
    isMinimized = false;
    isUrgent = false;
    isMaximized = false;

    xcb_ewmh_get_atoms_reply_t types{};
    if (xcb_ewmh_get_wm_window_type_reply(&m_ewmh, xcb_ewmh_get_wm_window_type(&m_ewmh, win), &types, nullptr)) {
        for (uint32_t i = 0; i < types.atoms_len; ++i) {
            const xcb_atom_t atom = types.atoms[i];
            if (atom == m_ewmh._NET_WM_WINDOW_TYPE_DOCK ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_DESKTOP ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_SPLASH ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_NOTIFICATION ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_MENU ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_POPUP_MENU ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_TOOLTIP ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_TOOLBAR ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_COMBO ||
                atom == m_ewmh._NET_WM_WINDOW_TYPE_DND) {
                xcb_ewmh_get_atoms_reply_wipe(&types);
                return true;
            }
        }
        xcb_ewmh_get_atoms_reply_wipe(&types);
    }

    bool maxV = false;
    bool maxH = false;
    xcb_ewmh_get_atoms_reply_t states{};
    if (xcb_ewmh_get_wm_state_reply(&m_ewmh, xcb_ewmh_get_wm_state(&m_ewmh, win), &states, nullptr)) {
        for (uint32_t i = 0; i < states.atoms_len; ++i) {
            const xcb_atom_t atom = states.atoms[i];
            if (atom == m_ewmh._NET_WM_STATE_SKIP_TASKBAR) {
                xcb_ewmh_get_atoms_reply_wipe(&states);
                return true;
            }
            if (atom == m_ewmh._NET_WM_STATE_HIDDEN) {
                isMinimized = true;
            }
            if (atom == m_ewmh._NET_WM_STATE_DEMANDS_ATTENTION) {
                isUrgent = true;
            }
            if (atom == m_ewmh._NET_WM_STATE_MAXIMIZED_VERT) {
                maxV = true;
            }
            if (atom == m_ewmh._NET_WM_STATE_MAXIMIZED_HORZ) {
                maxH = true;
            }
        }
        xcb_ewmh_get_atoms_reply_wipe(&states);
    }
    isMaximized = maxV && maxH;

    return false;
}

QString X11WindowManager::resolveIconNameForClass(const QString &wmClass) const
{
    if (wmClass.isEmpty()) {
        return QStringLiteral("application-x-executable");
    }
    const QString lower = wmClass.toLower();
    const auto it = m_iconNameCache.constFind(lower);
    if (it != m_iconNameCache.constEnd()) {
        return it.value();
    }

    QString resolved;
    if (QIcon::hasThemeIcon(lower)) resolved = lower;
    else if (lower.contains(QStringLiteral("terminal"))) resolved = QStringLiteral("utilities-terminal");
    else if (lower.contains(QStringLiteral("pcmanfm"))) resolved = QStringLiteral("system-file-manager");
    else if (lower.contains(QStringLiteral("firefox"))) resolved = QStringLiteral("firefox");
    else if (lower.contains(QStringLiteral("chromium"))) resolved = QStringLiteral("chromium");
    else if (lower.contains(QStringLiteral("code"))) resolved = QStringLiteral("vscode");
    else if (lower.contains(QStringLiteral("featherpad"))) resolved = QStringLiteral("accessories-text-editor");
    else if (lower.contains(QStringLiteral("onboard"))) resolved = QStringLiteral("input-keyboard");
    else resolved = lower;

    m_iconNameCache.insert(lower, resolved);
    return resolved;
}

bool X11WindowManager::nativeEventFilter(const QByteArray &eventType, void *message, qintptr *)
{
    if (!m_ewmhReady || eventType != "xcb_generic_event_t" || !message || !m_screen) {
        return false;
    }

    auto *ev = static_cast<xcb_generic_event_t *>(message);
    const uint8_t responseType = ev->response_type & ~0x80;
    if (responseType != XCB_PROPERTY_NOTIFY) {
        return false;
    }

    auto *prop = reinterpret_cast<xcb_property_notify_event_t *>(ev);
    const xcb_atom_t a = prop->atom;

    if (prop->window == m_screen->root) {
        if (a == m_ewmh._NET_CURRENT_DESKTOP ||
            a == m_ewmh._NET_NUMBER_OF_DESKTOPS ||
            a == m_ewmh._NET_DESKTOP_NAMES) {
            scheduleRefresh(true);
        } else if (a == m_ewmh._NET_CLIENT_LIST ||
                   a == m_ewmh._NET_ACTIVE_WINDOW) {
            scheduleRefresh(false);
        } else if (a == m_cmAtom) {
            updateCompositorState();
        }
    } else if (m_trackedWindows.contains(prop->window)) {
        if (a == m_ewmh._NET_WM_NAME ||
            a == XCB_ATOM_WM_NAME ||
            a == m_ewmh._NET_WM_STATE ||
            a == m_ewmh._NET_WM_DESKTOP) {
            scheduleRefresh(false);
        }
    }

    return false;
}

} // namespace krane
