#include "FileService.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QInputDialog>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QLineEdit>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QProcess>
#include <QTextStream>
#include <QUrl>
#include <QVersionNumber>

namespace {
constexpr auto AppVersion = "0.3.0";
}

FileService::FileService(QObject *parent)
    : QObject(parent), m_network(new QNetworkAccessManager(this)) {}

QString FileService::openTextFile()
{
    const QString path = QFileDialog::getOpenFileName(
        nullptr, tr("Abrir arquivo"), QString(),
        tr("Arquivos de código e texto (*);;Todos os arquivos (*)"));
    if (path.isEmpty()) return {};

    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return {};
    QTextStream stream(&file);
    return path + QChar::Null + stream.readAll();
}

bool FileService::saveTextFile(const QString &path, const QString &content)
{
    if (path.isEmpty()) return false;
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) return false;
    QTextStream stream(&file);
    stream << content;
    return stream.status() == QTextStream::Ok;
}

QString FileService::chooseFolder()
{
    return QFileDialog::getExistingDirectory(nullptr, tr("Abrir pasta do projeto"));
}

QString FileService::createDotnetProject(const QString &templateName)
{
    bool accepted = false;
    const QString projectName = QInputDialog::getText(
        nullptr, tr("Novo projeto .NET"), tr("Nome do projeto:"),
        QLineEdit::Normal, QString(), &accepted);
    if (!accepted || projectName.trimmed().isEmpty())
        return tr("Criação do projeto cancelada.");

    const QString parent = QFileDialog::getExistingDirectory(
        nullptr, tr("Escolha a pasta onde o projeto será criado"));
    if (parent.isEmpty())
        return tr("Criação do projeto cancelada.");

    const QString destination = QDir(parent).filePath(projectName.trimmed());
    const QStringList arguments{QStringLiteral("new"), templateName,
                                QStringLiteral("--name"), projectName.trimmed(),
                                QStringLiteral("--output"), destination};

    QProcess process;
    process.start(QStringLiteral("dotnet"), arguments);
    if (!process.waitForStarted())
        return tr("Não foi possível iniciar o .NET CLI. Verifique se o .NET está instalado.");
    if (!process.waitForFinished(-1))
        return tr("O processo de criação do projeto .NET não foi concluído.");

    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        return tr("Falha ao criar o projeto: ") +
               QString::fromUtf8(process.readAllStandardError());
    }

    return tr("Projeto criado com sucesso: ") + destination;
}

QString FileService::cloneRepository()
{
    bool accepted = false;
    const QString repositoryUrl = QInputDialog::getText(
        nullptr, tr("Clonar repositório"), tr("URL do repositório Git:"),
        QLineEdit::Normal, QString(), &accepted).trimmed();
    if (!accepted || repositoryUrl.isEmpty())
        return tr("Clonagem cancelada.");

    const QString parent = QFileDialog::getExistingDirectory(
        nullptr, tr("Escolha a pasta de destino"));
    if (parent.isEmpty())
        return tr("Clonagem cancelada.");

    QProcess process;
    process.setWorkingDirectory(parent);
    process.start(QStringLiteral("git"),
                  {QStringLiteral("clone"), repositoryUrl});
    if (!process.waitForStarted())
        return tr("Não foi possível iniciar o Git. Instale o Git e tente novamente.");
    if (!process.waitForFinished(-1))
        return tr("O processo de clonagem do Git não foi concluído.");

    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        return tr("Falha na clonagem: ") +
               QString::fromUtf8(process.readAllStandardError());
    }

    return tr("Repositório clonado com sucesso na pasta: ") + parent;
}

void FileService::checkForUpdates()
{
    m_appCheckDone = false;
    m_dotnetCheckDone = false;
    m_appUpdateMessage.clear();
    m_dotnetUpdateMessage.clear();

    QNetworkRequest appRequest(QUrl(
        QStringLiteral("https://api.github.com/repos/felipesansi/vibe-studio/releases/latest")));
    appRequest.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("VibeStudio/") + AppVersion);
    appRequest.setRawHeader("Accept", "application/vnd.github+json");
    appRequest.setTransferTimeout(12000);
    QNetworkReply *appReply = m_network->get(appRequest);
    connect(appReply, &QNetworkReply::finished, this, [this, appReply]() {
        const int status = appReply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray body = appReply->readAll();
        if (appReply->error() == QNetworkReply::NoError && status == 200) {
            const QJsonObject release = QJsonDocument::fromJson(body).object();
            QString latest = release.value(QStringLiteral("tag_name")).toString();
            if (latest.startsWith('v')) latest.remove(0, 1);
            const QString url = release.value(QStringLiteral("html_url")).toString();
            const QVersionNumber currentVersion = QVersionNumber::fromString(QString::fromLatin1(AppVersion));
            const QVersionNumber latestVersion = QVersionNumber::fromString(latest);
            if (!latestVersion.isNull() && QVersionNumber::compare(latestVersion, currentVersion) > 0) {
                m_appUpdateMessage = tr("Vibe Studio: há uma nova versão (%1). <a href=\"%2\">Ver atualização</a>")
                                         .arg(latest, url);
            } else {
                m_appUpdateMessage = tr("Vibe Studio: você já está usando a versão %1.")
                                         .arg(QString::fromLatin1(AppVersion));
            }
        } else if (status == 404) {
            m_appUpdateMessage = tr("Vibe Studio: ainda não há uma versão publicada na área de lançamentos do GitHub.");
        } else {
            m_appUpdateMessage = tr("Vibe Studio: não foi possível consultar as atualizações. Verifique sua conexão.");
        }
        appReply->deleteLater();
        m_appCheckDone = true;
        finishUpdateCheck();
    });

    QNetworkRequest dotnetRequest(QUrl(
        QStringLiteral("https://dotnetcli.blob.core.windows.net/dotnet/release-metadata/releases-index.json")));
    dotnetRequest.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("VibeStudio/") + AppVersion);
    dotnetRequest.setTransferTimeout(12000);
    QNetworkReply *dotnetReply = m_network->get(dotnetRequest);
    connect(dotnetReply, &QNetworkReply::finished, this, [this, dotnetReply]() {
        const QByteArray body = dotnetReply->readAll();
        if (dotnetReply->error() == QNetworkReply::NoError) {
            const QJsonArray channels = QJsonDocument::fromJson(body).object()
                                            .value(QStringLiteral("releases-index")).toArray();
            QString latestSdk;
            QVersionNumber latestVersion;
            for (const QJsonValue &value : channels) {
                const QJsonObject channel = value.toObject();
                const QString candidate = channel.value(QStringLiteral("latest-sdk")).toString();
                const QVersionNumber candidateVersion = QVersionNumber::fromString(candidate);
                if (!candidateVersion.isNull() &&
                    (latestVersion.isNull() || QVersionNumber::compare(candidateVersion, latestVersion) > 0)) {
                    latestVersion = candidateVersion;
                    latestSdk = candidate;
                }
            }

            QProcess dotnet;
            dotnet.start(QStringLiteral("dotnet"), {QStringLiteral("--version")});
            if (dotnet.waitForStarted() && dotnet.waitForFinished(5000) &&
                dotnet.exitStatus() == QProcess::NormalExit && dotnet.exitCode() == 0) {
                const QString installed = QString::fromUtf8(dotnet.readAllStandardOutput()).trimmed();
                const QVersionNumber installedVersion = QVersionNumber::fromString(installed);
                if (!latestVersion.isNull() && !installedVersion.isNull() &&
                    QVersionNumber::compare(latestVersion, installedVersion) > 0) {
                    m_dotnetUpdateMessage = tr(".NET SDK: há uma versão mais recente disponível (instalado: %1; versão mais recente encontrada: %2). Consulte o site oficial ou o gerenciador de pacotes para atualizar.")
                                                .arg(installed, latestSdk);
                } else if (!latestSdk.isEmpty()) {
                    m_dotnetUpdateMessage = tr(".NET SDK: versão instalada %1; versão mais recente encontrada nos canais oficiais: %2.").arg(installed, latestSdk);
                } else {
                    m_dotnetUpdateMessage = tr(".NET SDK: não foi possível localizar os metadados de versões estáveis.");
                }
            } else {
                m_dotnetUpdateMessage = tr(".NET SDK: o comando dotnet não foi encontrado ou não pôde ser executado.");
            }
        } else {
            m_dotnetUpdateMessage = tr(".NET SDK: não foi possível consultar os metadados oficiais de atualização.");
        }
        dotnetReply->deleteLater();
        m_dotnetCheckDone = true;
        finishUpdateCheck();
    });
}

void FileService::finishUpdateCheck()
{
    if (!m_appCheckDone || !m_dotnetCheckDone)
        return;
    emit updatesCheckFinished(m_appUpdateMessage + QStringLiteral("\n\n") + m_dotnetUpdateMessage);
}
