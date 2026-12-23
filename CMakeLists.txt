cmake_minimum_required(VERSION 3.16)

project(editor LANGUAGES CXX)

set(CMAKE_INCLUDE_CURRENT_DIR ON)

set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_VERBOSE_MAKEFILE ON)
set(CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

include(GNUInstallDirs)
include(FeatureSummary)

enable_testing()

find_package(Git QUIET REQUIRED)
find_package(Qt6 COMPONENTS QuickTest REQUIRED)

execute_process(COMMAND
  "${GIT_EXECUTABLE}" describe --dirty --broken --always --tags
  WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}"
  OUTPUT_VARIABLE GIT_VERSION
  ERROR_QUIET OUTPUT_STRIP_TRAILING_WHITESPACE
)

add_definitions( -DGIT_VERSION="${GIT_VERSION}" )

find_package(Qt6 COMPONENTS Core Quick Xml LinguistTools REQUIRED)

SET(RESOURCES editor.qrc)

file(GLOB TS_FILES i18n/*.ts)

add_executable(editor WIN32
  src/customnetworkaccessmanager.cpp
  src/filereader.cpp
  src/gpxjsonconvertor.cpp
  src/igc.cpp
  src/imagesaver.cpp
  src/kmljsonconvertor.cpp
  src/networkaccessmanagerfactory.cpp
  src/main.cpp
  src/screenshotsteps.cpp
  src/worldfileimageprovider.cpp
  editor.rc
  ${RESOURCES}
  ${TS_FILES}
)

add_executable(atest-editor WIN32
  src/customnetworkaccessmanager.cpp
  src/filereader.cpp
  src/gpxjsonconvertor.cpp
  src/igc.cpp
  src/imagesaver.cpp
  src/kmljsonconvertor.cpp
  src/networkaccessmanagerfactory.cpp
  src/main.cpp
  editor.rc
  ${RESOURCES}
  ${TS_FILES}
)

add_definitions(-DQUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")
add_test(NAME atest-editor COMMAND atest-editor)

find_package(Qt6 COMPONENTS Test REQUIRED)
add_executable(tst_import
  tests/tst_import.cpp
  src/gpxjsonconvertor.cpp
  src/kmljsonconvertor.cpp
)
target_include_directories(tst_import PRIVATE src)
target_link_libraries(tst_import PRIVATE Qt6::Core Qt6::Xml Qt6::Test)
add_test(NAME tst_import COMMAND tst_import)

add_executable(tst_igc
  tests/tst_igc.cpp
  src/igc.cpp
)
target_include_directories(tst_igc PRIVATE src)
target_link_libraries(tst_igc PRIVATE Qt6::Core Qt6::Test)
add_test(NAME tst_igc COMMAND tst_igc)

# UI screenshots: the editor opens a track, shows each tab and dialog and saves it to screenshots/NAME.png.
# A QML error fails the test.
configure_file(tests/screenshots.steps.in screenshots.steps @ONLY)
add_test(NAME ui_screenshots COMMAND editor)
set_tests_properties(ui_screenshots PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/screenshots.steps;EDITOR_SCREENSHOT_DIR=${CMAKE_CURRENT_BINARY_DIR}/screenshots"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:")

# File menu: New, Load, Recently opened, Save (with results/tucek-settings.csv), Save as, unsaved changes.
configure_file(tests/file-menu.steps.in file-menu.steps @ONLY)
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/file-menu/results)
add_test(NAME ui_file_menu COMMAND editor)
set_tests_properties(ui_file_menu PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-file-menu;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-file-menu/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-file-menu/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/file-menu.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;Binding loop")

configure_file(tests/recent-invalid.steps.in recent-invalid.steps @ONLY)
add_test(NAME ui_recent_invalid COMMAND editor)
set_tests_properties(ui_recent_invalid PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-recent;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-recent/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-recent/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/recent-invalid.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:")

# File > Export in each format; KML, GPX and CUP are imported back.
configure_file(tests/exports.steps.in exports.steps @ONLY)
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/exports)
add_test(NAME ui_exports COMMAND editor)
set_tests_properties(ui_exports PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-exports;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-exports/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-exports/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/exports.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;Binding loop")

configure_file(tests/text-dialog.steps.in text-dialog.steps @ONLY)
add_test(NAME ui_text_dialog COMMAND editor)
set_tests_properties(ui_text_dialog PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-text-dialog;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-text-dialog/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-text-dialog/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/text-dialog.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:")

# A failed step stops the run with the step number (the line in the file) and exit code 1.
add_test(NAME ui_steps_fail COMMAND editor)
set_tests_properties(ui_steps_fail PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-steps-fail;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-steps-fail/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-steps-fail/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_SOURCE_DIR}/tests/steps-fail.steps"
    PASS_REGULAR_EXPRESSION "step 4 FAILED: expected true: 1 === 2 is false"
    FAIL_REGULAR_EXPRESSION "this step does not run")

configure_file(tests/map-mouse.steps.in map-mouse.steps @ONLY)
add_test(NAME ui_map_mouse COMMAND editor)
set_tests_properties(ui_map_mouse PROPERTIES
    ENVIRONMENT "QT_LOGGING_RULES=editor.paint.debug=false;QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-map-mouse;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-map-mouse/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-map-mouse/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/map-mouse.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;canvas-onPaint;Update requested")

# File > Import of CUP, GPX, KML and IGC files, and Undo of each import.
configure_file(tests/imports.steps.in imports.steps @ONLY)
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/imports)
add_test(NAME ui_imports COMMAND editor)
set_tests_properties(ui_imports PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-imports;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-imports/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-imports/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/imports.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;Binding loop")

configure_file(tests/import-kml.steps.in import-kml.steps @ONLY)
add_test(NAME ui_import_kml COMMAND editor)
set_tests_properties(ui_import_kml PROPERTIES
    ENVIRONMENT "QT_LOGGING_RULES=*.debug=true;QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-kml;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-kml/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-kml/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/import-kml.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:")

configure_file(tests/import-igc.steps.in import-igc.steps @ONLY)
add_test(NAME ui_import_igc COMMAND editor)
set_tests_properties(ui_import_igc PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-igc;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-igc/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-import-igc/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/import-igc.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;does not create a role")

configure_file(tests/undo.steps.in undo.steps @ONLY)
add_test(NAME ui_undo COMMAND editor)
set_tests_properties(ui_undo PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-undo;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-undo/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-undo/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/undo.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:")

configure_file(tests/overwrite.steps.in overwrite.steps @ONLY)
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/overwrite)
add_test(NAME ui_overwrite COMMAND editor)
set_tests_properties(ui_overwrite PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-overwrite;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-overwrite/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-overwrite/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/overwrite.steps;EDITOR_SCREENSHOT_DIR=${CMAKE_CURRENT_BINARY_DIR}/screenshots-overwrite"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;Binding loop")

# Edit, Map and Help menus and their shortcuts.
configure_file(tests/menus.steps.in menus.steps @ONLY)
add_test(NAME ui_menus COMMAND editor)
set_tests_properties(ui_menus PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QSG_RENDER_LOOP=basic;LC_ALL=C.UTF-8;HOME=${CMAKE_CURRENT_BINARY_DIR}/home-menus;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-menus/.local/share;XDG_CONFIG_HOME=${CMAKE_CURRENT_BINARY_DIR}/home-menus/.config;EDITOR_SCREENSHOT_STEPS=${CMAKE_CURRENT_BINARY_DIR}/menus.steps"
    FAIL_REGULAR_EXPRESSION "is not installed;is not a type;unavailable;ReferenceError;TypeError;SyntaxError;Screenshot steps:;Binding loop")

add_executable(tst_filereader
  tests/tst_filereader.cpp
  src/filereader.cpp
)
target_include_directories(tst_filereader PRIVATE src)
target_link_libraries(tst_filereader PRIVATE Qt6::Core Qt6::Test)
add_test(NAME tst_filereader COMMAND tst_filereader)
set_target_properties(atest-editor PROPERTIES COMPILE_DEFINITIONS RUN_TESTS=1)



qt6_add_translation(QM_FILES ${TS_FILES}
    OPTIONS "-idbased")
add_custom_target(translations DEPENDS ${QM_FILES})
add_dependencies(editor translations)

qt6_create_translation(QT_FILES "${CMAKE_SOURCE_DIR}"
    OPTIONS "-no-obsolete")

install(FILES ${QM_FILES}
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/editor/i18n")

install(FILES "editor.desktop"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/applications")

install(FILES "images/editor64.ico" "images/editor64.png"
    DESTINATION "${CMAKE_INSTALL_DATAROOTDIR}/icons/hicolor/applications/64x64")

install(TARGETS editor RUNTIME
        DESTINATION ${CMAKE_INSTALL_BINDIR})

target_compile_definitions(editor
  PRIVATE $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>)
target_link_libraries(editor
  PRIVATE Qt6::Core Qt6::Quick Qt6::Xml)

target_compile_definitions(atest-editor
  PRIVATE $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>)
target_link_libraries(atest-editor
  PRIVATE Qt6::Core Qt6::Quick Qt6::Xml Qt6::QuickTest)



option(DEPLOY_QT_LIBRARIES "Deploy Qt libraries to executable path" OFF)
if(DEPLOY_QT_LIBRARIES)
    if(WIN32)
        include(DeployQt)
        windeployqt(editor)
    elseif(APPLE)
        include(DeployQt)
        macdeployqt(editor)
    endif()
endif()
 feature_summary(WHAT ALL FATAL_ON_MISSING_REQUIRED_PACKAGES)


# generate proper GUI program on specified platform
if(WIN32) # Check if we are on Windows
    if(MSVC) # Check if we are using the Visual Studio compiler
	set_target_properties(${PROJECT_NAME} PROPERTIES
	    WIN32_EXECUTABLE YES
	    LINK_FLAGS "/ENTRY:mainCRTStartup"
	)
    elseif(CMAKE_COMPILER_IS_GNUCXX)
	    # SET(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -mwindows") # Not tested
    else()
	message(SEND_ERROR "You are using an unsupported Windows compiler! (Not MSVC or GCC)")
    endif(MSVC)
elseif(APPLE)
    set_target_properties(${PROJECT_NAME} PROPERTIES
	    MACOSX_BUNDLE YES
    )
elseif(UNIX)
    # Nothing special required
else()
    message(SEND_ERROR "You are on an unsupported platform! (Not Win32, Mac OS X or Unix)")
endif(WIN32)
