#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>
#include <QIcon>
#include "FileService.h"
#include "LspClient.h"
#include "DebugAdapter.h"

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QApplication::setApplicationName("Vibe Studio");
    QApplication::setOrganizationName("Vibe Studio");
    QApplication::setWindowIcon(QIcon(QStringLiteral(":/assets/vibe-studio.svg")));

    QQmlApplicationEngine engine;
    FileService fileService;
    LspClient lspClient;
    DebugAdapter debugAdapter;
    engine.rootContext()->setContextProperty("fileService", &fileService);
    engine.rootContext()->setContextProperty("lspClient", &lspClient);
    engine.rootContext()->setContextProperty("debugAdapter", &debugAdapter);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(EXIT_FAILURE); },
        Qt::QueuedConnection);

    engine.load(QUrl(QStringLiteral("qrc:/VibeStudio/qml/Main.qml")));
    return app.exec();
}
