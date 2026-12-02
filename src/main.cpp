#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "FileService.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("Vibe Studio");
    QGuiApplication::setOrganizationName("Vibe Studio");

    QQmlApplicationEngine engine;
    FileService fileService;
    engine.rootContext()->setContextProperty("fileService", &fileService);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(EXIT_FAILURE); },
        Qt::QueuedConnection);

    engine.loadFromModule("VibeStudio", "Main");
    return app.exec();
}
