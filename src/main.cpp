#include <QApplication>
#include <QQmlApplicationEngine>
#include <QUrl>
#include <QTimer>
#include <QQmlContext>
#include "CommandService.h"
#include "FileService.h"
#include "WorkspaceModel.h"
#include "SettingsService.h"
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
    SettingsService settingsService;
    engine.rootContext()->setContextProperty("fileService", &fileService);
    engine.rootContext()->setContextProperty("workspaceModel", &workspaceModel);
    engine.rootContext()->setContextProperty("commandService", &commandService);
    engine.rootContext()->setContextProperty("settingsService", &settingsService);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/VibeStudio/qml/Main.qml")));
    if (engine.rootObjects().isEmpty()) return EXIT_FAILURE;
    if (QCoreApplication::arguments().contains(QStringLiteral("--smoke-test")))
        QTimer::singleShot(800, &app, &QCoreApplication::quit);
    return app.exec();
}
