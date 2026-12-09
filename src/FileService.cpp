#include "FileService.h"

#include <QDir>
#include <QDialog>
#include <QDialogButtonBox>
#include <QFormLayout>
#include <QHBoxLayout>
#include <QLabel>
#include <QPushButton>
#include <QTemporaryDir>
#include <QProcessEnvironment>
#include <QVBoxLayout>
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
    QDialog dialog;
    dialog.setWindowTitle(tr("Clonar repositório Git"));
    dialog.setMinimumWidth(540);

    auto *layout = new QVBoxLayout(&dialog);
    auto *intro = new QLabel(
        tr("Informe a URL HTTPS ou SSH do repositório. Repositórios públicos podem ser clonados sem credenciais. "
           "Para repositórios privados, informe usuário e token/senha ou use uma chave SSH já configurada."));
    intro->setWordWrap(true);
    layout->addWidget(intro);

    auto *form = new QFormLayout;
    auto *urlEdit = new QLineEdit;
    urlEdit->setPlaceholderText("https://github.com/usuario/repositorio.git");
    form->addRow(tr("URL do repositório:"), urlEdit);

    auto *destinationEdit = new QLineEdit(QDir::homePath());
    auto *browseButton = new QPushButton(tr("Selecionar…"));
    auto *destinationRow = new QWidget;
    auto *destinationLayout = new QHBoxLayout(destinationRow);
    destinationLayout->setContentsMargins(0, 0, 0, 0);
    destinationLayout->addWidget(destinationEdit, 1);
    destinationLayout->addWidget(browseButton);
    form->addRow(tr("Pasta de destino:"), destinationRow);

    auto *authHint = new QLabel(tr("Acesso privado (opcional)"));
    authHint->setStyleSheet("font-weight: 600; margin-top: 8px;");
    form->addRow(authHint);

    auto *usernameEdit = new QLineEdit;
    usernameEdit->setPlaceholderText(tr("Usuário do Git"));
    form->addRow(tr("Usuário:"), usernameEdit);

    auto *tokenEdit = new QLineEdit;
    tokenEdit->setEchoMode(QLineEdit::Password);
    tokenEdit->setPlaceholderText(tr("Token de acesso pessoal ou senha"));
    form->addRow(tr("Token/senha:"), tokenEdit);

    auto *securityNote = new QLabel(
        tr("O token não será incluído na URL nem salvo pelo Vibe Studio. "
           "No GitHub, use um Personal Access Token com permissão de leitura do conteúdo (Contents: Read). "
           "Com SSH, deixe usuário e token vazios e configure sua chave no sistema."));
    securityNote->setWordWrap(true);
    securityNote->setStyleSheet("color: #777; font-size: 11px;");
    form->addRow(securityNote);
    layout->addLayout(form);

    connect(browseButton, &QPushButton::clicked, &dialog, [&]() {
        const QString folder = QFileDialog::getExistingDirectory(
            &dialog, tr("Escolha a pasta onde o repositório será clonado"),
            destinationEdit->text());
        if (!folder.isEmpty())
            destinationEdit->setText(folder);
    });

    auto *buttons = new QDialogButtonBox(
        QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
    buttons->button(QDialogButtonBox::Ok)->setText(tr("Clonar"));
    buttons->button(QDialogButtonBox::Cancel)->setText(tr("Cancelar"));
    connect(buttons, &QDialogButtonBox::accepted, &dialog, &QDialog::accept);
    connect(buttons, &QDialogButtonBox::rejected, &dialog, &QDialog::reject);
    layout->addWidget(buttons);

    if (dialog.exec() != QDialog::Accepted)
        return tr("Clonagem cancelada.");

    const QString repositoryUrl = urlEdit->text().trimmed();
    const QString parent = destinationEdit->text().trimmed();
    const QString username = usernameEdit->text().trimmed();
    const QString token = tokenEdit->text();

    const QUrl parsedUrl(repositoryUrl);
    if (repositoryUrl.isEmpty() || (!parsedUrl.isValid() &&
        !repositoryUrl.startsWith("git@") && !repositoryUrl.startsWith("ssh://")))
        return tr("Informe uma URL Git válida.");
    if (parent.isEmpty() || !QDir(parent).exists())
        return tr("Selecione uma pasta de destino existente.");
    if (token.isEmpty() != username.isEmpty())
        return tr("Para autenticação HTTPS, informe usuário e token/senha.");

    QProcess process;
    process.setWorkingDirectory(parent);
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert("GIT_TERMINAL_PROMPT", "0");

    QTemporaryDir askPassDirectory;
    if (!token.isEmpty()) {
        if (!askPassDirectory.isValid())
            return tr("Não foi possível preparar a autenticação temporária.");

        const QString askPassPath = askPassDirectory.filePath("git-askpass.sh");
        QFile askPassFile(askPassPath);
        if (!askPassFile.open(QIODevice::WriteOnly | QIODevice::Text))
            return tr("Não foi possível preparar a autenticação temporária.");

        const QByteArray script =
            "#!/bin/sh\n"
            "case \"$1\" in\n"
            "  *sername*) printf '%s\\n' \"$VIBE_GIT_USERNAME\" ;;\n"
            "  *) printf '%s\\n' \"$VIBE_GIT_TOKEN\" ;;\n"
            "esac\n";
        askPassFile.write(script);
        askPassFile.close();
        askPassFile.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner |
                                   QFileDevice::ExeOwner);
        environment.insert("GIT_ASKPASS", askPassPath);
        environment.insert("VIBE_GIT_USERNAME", username);
        environment.insert("VIBE_GIT_TOKEN", token);
    }

    process.setProcessEnvironment(environment);
    process.start(QStringLiteral("git"),
                  {QStringLiteral("clone"), QStringLiteral("--progress"), repositoryUrl});
    if (!process.waitForStarted())
        return tr("Não foi possível iniciar o Git. Instale o Git e tente novamente.");
    if (!process.waitForFinished(-1))
        return tr("O processo de clonagem do Git não foi concluído.");

    const QString output = QString::fromUtf8(process.readAllStandardError()).trimmed();
    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        return tr("Falha na clonagem. Confira a URL, as permissões do repositório e as credenciais.\n%1")
            .arg(output);
    }

    return tr("Repositório clonado com sucesso em: ") + parent;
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
