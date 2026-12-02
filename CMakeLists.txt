cmake_minimum_required(VERSION 3.21)
project(VibeStudio VERSION 0.2.0 LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
find_package(Qt6 6.4 REQUIRED COMPONENTS Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.4)
qt_add_executable(vibe-studio
    src/main.cpp src/FileService.h src/FileService.cpp
    src/WorkspaceModel.h src/WorkspaceModel.cpp
    src/CommandService.h src/CommandService.cpp
)
qt_add_qml_module(vibe-studio URI VibeStudio VERSION 1.0 QML_FILES qml/Main.qml)
target_link_libraries(vibe-studio PRIVATE Qt6::Quick Qt6::QuickControls2)
target_compile_options(vibe-studio PRIVATE $<$<CXX_COMPILER_ID:GNU,Clang>:-Wall;-Wextra;-Wpedantic>)
include(GNUInstallDirs)
install(TARGETS vibe-studio BUNDLE DESTINATION . RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES packaging/vibe-studio.desktop DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/applications)
