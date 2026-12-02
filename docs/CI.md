# Continuous integration

The Linux workflow uses Ubuntu 24.04 and Qt 6.8.3 for Linux x86-64. Qt is installed with aqtinstall using the linux_gcc_64 architecture; the CMake prefix is discovered from the installed Qt6Config.cmake rather than assuming an installation directory.

The job configures the project with Ninja and compiles the C++ and QML application. Debian packaging and GUI runtime smoke tests remain separate because they depend on the target distribution's installed runtime packages and desktop session.
