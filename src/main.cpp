#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "CommandService.h"
#include "FileService.h"
#include "WorkspaceModel.h"
int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("Vibe Studio");
    QGuiApplication::setApplicationVersion("0.2.0");
    QGuiApplication::setOrganizationName("Vibe Studio");
    QQmlApplicationEngine engine;
    FileService fileService;
    WorkspaceModel workspaceModel;
    CommandService commandService;
    engine.rootContext()->setContextProperty("fileService", &fileService);
    engine.rootContext()->setContextProperty("workspaceModel", &workspaceModel);
    engine.rootContext()->setContextProperty("commandService", &commandService);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.loadFromModule("VibeStudio", "Main");
    return app.exec();
}
