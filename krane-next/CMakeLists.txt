cmake_minimum_required(VERSION 3.22)

project(krane-next
    VERSION 0.2.0
    DESCRIPTION "Lightweight touch-first Qt 6/QML desktop shell for Arch Linux ARM (LXQt 2 + Openbox)"
    LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

option(KRANE_BUILD_TESTS "Build unit tests" ON)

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

qt_add_executable(krane-next
    src/main.cpp

    src/core/CoreUtils.h
    src/core/WindowBackend.h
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
    src/services/DisplayService.h
    src/services/DisplayService.cpp
    src/services/KeyboardService.h
    src/services/KeyboardService.cpp
    src/services/WeatherService.h
    src/services/WeatherService.cpp
    src/services/FileManagerService.h
    src/services/FileManagerService.cpp

    src/updater/GitHubClient.h
    src/updater/GitHubClient.cpp
    src/updater/UpdateWorker.h
    src/updater/UpdateWorker.cpp
    src/updater/UpdateInstaller.h
    src/updater/UpdateInstaller.cpp
    src/updater/UpdateManager.h
    src/updater/UpdateManager.cpp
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
    qml/components/WidgetCard.qml
    qml/components/ActionButton.qml
    qml/components/ToggleTile.qml
    qml/components/StyledSlider.qml
    qml/components/AppIcon.qml
    qml/components/ContextMenu.qml
    qml/components/SettingSwitch.qml
    qml/components/SettingDropdown.qml
    qml/components/SegmentedControl.qml
    qml/components/WeatherIcon.qml
    qml/components/ProgramIconTile.qml
    qml/components/WindowTitleBar.qml
    qml/components/SystemUpdatePage.qml
    qml/components/DotMatrixText.qml
    qml/components/GlyphIcon.qml
    qml/components/DotMatrixGlyph.qml
    qml/components/RefTile.qml
    qml/windows/DesktopLayer.qml
    qml/windows/BottomPanel.qml
    qml/windows/StartDrawer.qml
    qml/windows/CommandPalette.qml
    qml/windows/ControlCenter.qml
    qml/windows/NotificationSidebar.qml
    qml/windows/SettingsWindow.qml
    qml/windows/FilesWindow.qml
    qml/windows/ToastOverlay.qml
    qml/windows/OsdPopup.qml
    qml/widgets/ClockWidget.qml
    qml/widgets/CalendarWidget.qml
    qml/widgets/SystemMonitorWidget.qml
    qml/widgets/BatteryWidget.qml
    qml/widgets/QuickSettingsWidget.qml
    qml/widgets/MediaWidget.qml
    qml/widgets/WeatherWidget.qml
    qml/widgets/WeatherHiLoCircleWidget.qml
    qml/widgets/WeatherForecastWideWidget.qml
    qml/widgets/WeatherDotCloudWidget.qml
    qml/widgets/WeatherMiniClusterWidget.qml
    qml/widgets/AnalogClockLightWidget.qml
    qml/widgets/AnalogClockDarkWidget.qml
    qml/widgets/VerticalDotClockWidget.qml
    qml/widgets/DayTimezoneWidget.qml
    qml/widgets/DateSerifWidget.qml
    qml/widgets/CoordinatesWidget.qml
    qml/widgets/StepsStreakWidget.qml
    qml/widgets/ScreenTimeDotsWidget.qml
    qml/widgets/ScreenTimeOverLimitWidget.qml
    qml/widgets/AppLimitCounterWidget.qml
    qml/widgets/WeeklyScreenTimeWidget.qml
    qml/widgets/ActivityDotGridWidget.qml
    qml/widgets/MusicDotWidget.qml
    qml/widgets/AlbumArtWidget.qml
    qml/widgets/PairDeviceWidget.qml
    qml/widgets/EarbudsConnectWidget.qml
    qml/widgets/FlightCardWidget.qml
    qml/widgets/VoiceRecorderWidget.qml
    qml/widgets/TimerCircleWidget.qml
    qml/widgets/AutoRotateCircleWidget.qml
    qml/widgets/CompassWidget.qml
    qml/widgets/ScreenRecorderWidget.qml
    qml/widgets/LocationAccessWidget.qml
    qml/widgets/MicAccessWidget.qml
    qml/widgets/AeroplaneCircleWidget.qml
    qml/widgets/PowerProfileWidget.qml
    qml/widgets/DotMascotWidget.qml
    qml/widgets/DotBurstWidget.qml
    qml/widgets/DotRingWidget.qml
    qml/widgets/PhotoFrameWidget.qml
    qml/widgets/QuickPillClusterWidget.qml
)

set(KRANE_WEATHER_SVGS
    qml/assets/weather/cloud-outline.svg
    qml/assets/weather/cloud-filled.svg
    qml/assets/weather/sun-center.svg
    qml/assets/weather/sun-small.svg
    qml/assets/weather/drop.svg
    qml/assets/weather/flake-x.svg
    qml/assets/weather/flake-plus.svg
    qml/assets/weather/bolt.svg
    qml/assets/weather/mist.svg
)

foreach(QML_FILE ${KRANE_QML_FILES})
    if(NOT QML_FILE STREQUAL "qml/theme/Theme.qml")
        get_filename_component(QML_ALIAS ${QML_FILE} NAME)
        set_source_files_properties(${QML_FILE} PROPERTIES QT_RESOURCE_ALIAS ${QML_ALIAS})
    endif()
endforeach()

foreach(SVG_FILE ${KRANE_WEATHER_SVGS})
    get_filename_component(SVG_NAME ${SVG_FILE} NAME)
    set_source_files_properties(${SVG_FILE} PROPERTIES QT_RESOURCE_ALIAS "weather/${SVG_NAME}")
endforeach()

qt_add_qml_module(krane-next
    URI KraneNext
    VERSION 1.0
    QML_FILES ${KRANE_QML_FILES}
    RESOURCES ${KRANE_WEATHER_SVGS}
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

target_compile_options(krane-next PRIVATE
    -Wall
    -Wextra
    -Wpedantic
    -Wno-unused-parameter
)

if(KRANE_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

# Install rules (Arch Linux ARM friendly paths, zero impact on KDE Plasma 6)
include(GNUInstallDirs)

install(TARGETS krane-next
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

install(FILES config/krane-next.desktop
    DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
)

install(FILES config/krane-next-session.desktop
    DESTINATION ${CMAKE_INSTALL_DATADIR}/xsessions
    RENAME krane-next.desktop
)

install(PROGRAMS
    config/krane-next-autostart.sh
    config/krane-next-session.sh
    config/apply-krane-theme.sh
    DESTINATION ${CMAKE_INSTALL_DATADIR}/krane-next
)

install(FILES
    config/openbox-rc-snippet.xml
    config/picom.conf
    config/default-config.json
    config/krane-next-qt.qss
    config/krane-next-qt-dark.qss
    DESTINATION ${CMAKE_INSTALL_DATADIR}/krane-next
)

install(DIRECTORY config/openbox-theme/KraneNext
    DESTINATION ${CMAKE_INSTALL_DATADIR}/themes
)

install(DIRECTORY config/openbox-theme/KraneNext-Dark
    DESTINATION ${CMAKE_INSTALL_DATADIR}/themes
)

install(DIRECTORY config/lxqt-theme/KraneNext
    DESTINATION ${CMAKE_INSTALL_DATADIR}/lxqt/themes
)

install(FILES config/krane-next.service
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/systemd/user
)

install(FILES config/90-krane-backlight.rules
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/udev/rules.d
)

install(PROGRAMS config/krane-update-helper
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/krane-next
)

install(FILES config/org.krane.next.update.policy
    DESTINATION ${CMAKE_INSTALL_DATADIR}/polkit-1/actions
)
