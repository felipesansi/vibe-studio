#include <QApplication>
#include <QFile>
#include <QQmlApplicationEngine>
#include <QUrl>
#include <QTimer>
#include <QQmlContext>
#include "CommandService.h"
#include "FileService.h"
#include "WorkspaceModel.h"
#include "SettingsService.h"\n#include "AssistantService.h"
namespace {
QString detectedLinuxDistribution()
{
    QFile file(QStringLiteral("/etc/os-release"));
    QString id;
    QString prettyName = QStringLiteral("Linux");
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!file.atEnd()) {
            const QString line = QString::fromUtf8(file.readLine()).trimmed();
            if (line.startsWith(QStringLiteral("ID="))) {
                id = line.mid(3).trimmed();
                id.remove('"');
                id = id.toLower();
            } else if (line.startsWith(QStringLiteral("PRETTY_NAME="))) {
                prettyName = line.mid(12).trimmed();
                prettyName.remove('"');
            }
        }
    }

    QString family = QStringLiteral("Linux");
    if (id == QStringLiteral("linuxmint"))
        family = QStringLiteral("Linux Mint");
    else if (id == QStringLiteral("zorin"))
        family = QStringLiteral("Zorin OS");
    else if (id == QStringLiteral("ubuntu"))
        family = QStringLiteral("Ubuntu");

    return prettyName + QStringLiteral(" · ") + family;
}
}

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
    SettingsService settingsService;\n    AssistantService assistantService;
    engine.rootContext()->setContextProperty("fileService", &fileService);
    engine.rootContext()->setContextProperty("workspaceModel", &workspaceModel);
    engine.rootContext()->setContextProperty("commandService", &commandService);
    engine.rootContext()->setContextProperty("settingsService", &settingsService);\n    engine.rootContext()->setContextProperty("assistantService", &assistantService);
    engine.rootContext()->setContextProperty("linuxDistributionLabel", detectedLinuxDistribution());
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (engine.rootObjects().isEmpty()) return EXIT_FAILURE;
    if (QCoreApplication::arguments().contains(QStringLiteral("--smoke-test")))
        QTimer::singleShot(800, &app, &QCoreApplication::quit);
    return app.exec();
}
