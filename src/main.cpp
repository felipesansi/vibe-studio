#include <QApplication>
#include <QQmlApplicationEngine>
#include <QUrl>
#include <QQmlContext>
#include "CommandService.h"
#include "FileService.h"
#include "WorkspaceModel.h"
int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QApplication::setApplicationName("Vibe Studio");
    QApplication::setApplicationVersion("0.2.0");
    QApplication::setOrganizationName("Vibe Studio");
    QQmlApplicationEngine engine;
    FileService fileService;
    WorkspaceModel workspaceModel;
    CommandService commandService;
    engine.rootContext()->setContextProperty("fileService", &fileService);
    engine.rootContext()->setContextProperty("workspaceModel", &workspaceModel);
    engine.rootContext()->setContextProperty("commandService", &commandService);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/VibeStudio/qml/Main.qml")));
    return app.exec();
}
