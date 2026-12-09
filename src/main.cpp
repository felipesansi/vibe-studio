#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>
#include <QIcon>
#include "FileService.h"

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QApplication::setApplicationName("Vibe Studio");
    QApplication::setOrganizationName("Vibe Studio");
    QApplication::setWindowIcon(QIcon(QStringLiteral(":/assets/vibe-studio.svg")));

    QQmlApplicationEngine engine;
    FileService fileService;
    engine.rootContext()->setContextProperty("fileService", &fileService);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(EXIT_FAILURE); },
        Qt::QueuedConnection);

    engine.load(QUrl(QStringLiteral("qrc:/VibeStudio/qml/Main.qml")));
    return app.exec();
}
