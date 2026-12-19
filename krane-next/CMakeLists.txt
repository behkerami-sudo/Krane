cmake_minimum_required(VERSION 3.22)

project(krane-next
    VERSION 0.1.0
    DESCRIPTION "Remix OS-inspired Qt 6/QML desktop shell for Arch Linux ARM (LXQt + Openbox)"
    LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

option(KRANE_WITH_PIPEWIRE "Build with direct libpipewire-0.3 audio backend" ON)
option(KRANE_WITH_DBUSMENU "Build with libdbusmenu-lxqt tray menu support" ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Quick
    QuickControls2
    DBus
    Svg
    Network
)

qt_standard_project_setup(REQUIRES 6.5)

find_package(PkgConfig REQUIRED)
pkg_check_modules(XCB REQUIRED IMPORTED_TARGET
    x11
    x11-xcb
    xcb
    xcb-ewmh
    xcb-icccm
)

if(KRANE_WITH_PIPEWIRE)
    pkg_check_modules(PIPEWIRE IMPORTED_TARGET libpipewire-0.3)
    if(PIPEWIRE_FOUND)
        message(STATUS "Krane Next: PipeWire backend enabled (${PIPEWIRE_VERSION})")
    else()
        message(WARNING "Krane Next: libpipewire-0.3 not found; falling back to wpctl/pactl adapter")
    endif()
endif()

if(KRANE_WITH_DBUSMENU)
    pkg_check_modules(DBUSMENU_LXQT IMPORTED_TARGET dbusmenu-lxqt)
    if(DBUSMENU_LXQT_FOUND)
        message(STATUS "Krane Next: libdbusmenu-lxqt enabled (${DBUSMENU_LXQT_VERSION})")
    else()
        message(STATUS "Krane Next: libdbusmenu-lxqt not found; using direct D-Bus SNI ContextMenu/Activate fallback")
    endif()
endif()

qt_add_executable(krane-next
    src/main.cpp

    src/core/ConfigService.h
    src/core/ConfigService.cpp
    src/core/ShellState.h
    src/core/ShellState.cpp
    src/core/IpcService.h
    src/core/IpcService.cpp
    src/core/IconProvider.h
    src/core/IconProvider.cpp
    src/core/X11WindowManager.h
    src/core/X11WindowManager.cpp
    src/core/AppIndexService.h
    src/core/AppIndexService.cpp
    src/core/SysStatsService.h
    src/core/SysStatsService.cpp

    src/services/NotificationService.h
    src/services/NotificationService.cpp
    src/services/TrayService.h
    src/services/TrayService.cpp
    src/services/MprisService.h
    src/services/MprisService.cpp
    src/services/PowerService.h
    src/services/PowerService.cpp
    src/services/AudioService.h
    src/services/AudioService.cpp
    src/services/BrightnessService.h
    src/services/BrightnessService.cpp
    src/services/NetworkService.h
    src/services/NetworkService.cpp
    src/services/BluetoothService.h
    src/services/BluetoothService.cpp
)

# Register QML files with flat resource aliases inside the KraneNext module
# so loadFromModule("KraneNext", "Main") and singleton access work uniformly.
set_source_files_properties(qml/theme/Theme.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
    QT_RESOURCE_ALIAS Theme.qml
)

set(KRANE_QML_FILES
    qml/Main.qml
    qml/theme/Theme.qml
    qml/components/GlassCard.qml
    qml/components/ActionButton.qml
    qml/components/ToggleTile.qml
    qml/components/StyledSlider.qml
    qml/components/AppIcon.qml
    qml/components/ContextMenu.qml
    qml/windows/DesktopLayer.qml
    qml/windows/BottomPanel.qml
    qml/windows/StartDrawer.qml
    qml/windows/CommandPalette.qml
    qml/windows/ControlCenter.qml
    qml/windows/NotificationSidebar.qml
    qml/windows/ToastOverlay.qml
    qml/windows/OsdPopup.qml
    qml/widgets/ClockWidget.qml
    qml/widgets/SystemMonitorWidget.qml
    qml/widgets/MediaWidget.qml
)

foreach(QML_FILE ${KRANE_QML_FILES})
    if(NOT QML_FILE STREQUAL "qml/theme/Theme.qml")
        get_filename_component(QML_ALIAS ${QML_FILE} NAME)
        set_source_files_properties(${QML_FILE} PROPERTIES QT_RESOURCE_ALIAS ${QML_ALIAS})
    endif()
endforeach()

qt_add_qml_module(krane-next
    URI KraneNext
    VERSION 1.0
    QML_FILES ${KRANE_QML_FILES}
    NO_RESOURCE_TARGET_PATH
)

target_include_directories(krane-next PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

target_link_libraries(krane-next PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::DBus
    Qt6::Svg
    Qt6::Network
    PkgConfig::XCB
)

if(PIPEWIRE_FOUND)
    target_compile_definitions(krane-next PRIVATE KRANE_HAVE_PIPEWIRE=1)
    target_link_libraries(krane-next PRIVATE PkgConfig::PIPEWIRE)
endif()

if(DBUSMENU_LXQT_FOUND)
    target_compile_definitions(krane-next PRIVATE KRANE_HAVE_DBUSMENU_LXQT=1)
    target_link_libraries(krane-next PRIVATE PkgConfig::DBUSMENU_LXQT)
endif()

target_compile_options(krane-next PRIVATE
    -Wall
    -Wextra
    -Wpedantic
    -Wno-unused-parameter
)

# Install rules (Arch Linux ARM friendly paths)
include(GNUInstallDirs)

install(TARGETS krane-next
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

install(FILES config/krane-next.desktop
    DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
)

install(PROGRAMS config/krane-next-autostart.sh
    DESTINATION ${CMAKE_INSTALL_DATADIR}/krane-next
)

install(FILES
    config/openbox-rc-snippet.xml
    config/picom.conf
    DESTINATION ${CMAKE_INSTALL_DATADIR}/krane-next
)
