#include "FileService.h"

#include <QDir>
#include <QAbstractItemView>
#include <QFileInfo>
#include <QMessageBox>
#include <QListWidget>
#include <QStandardPaths>
#include <QDesktopServices>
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
#include <QEventLoop>
#include <QSettings>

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

QStringList FileService::recentProjects() const
{
    QSettings settings;
    const QStringList stored = settings.value(QStringLiteral("projects/recent")).toStringList();
    QStringList existing;
    for (const QString &path : stored) {
        const QFileInfo info(path);
        if (info.isDir()) {
            const QString canonical = info.canonicalFilePath();
            if (!canonical.isEmpty() && !existing.contains(canonical))
                existing.append(canonical);
        }
    }
    return existing;
}

bool FileService::openProject(const QString &path)
{
    const QFileInfo info(path);
    if (!info.isDir())
        return false;

    const QString canonical = info.canonicalFilePath();
    if (canonical.isEmpty())
        return false;

    QSettings settings;
    QStringList projects = settings.value(QStringLiteral("projects/recent")).toStringList();
    projects.removeAll(canonical);
    projects.prepend(canonical);
    while (projects.size() > 15)
        projects.removeLast();

    settings.setValue(QStringLiteral("projects/recent"), projects);
    settings.sync();
    return settings.status() == QSettings::NoError;
}

void FileService::removeRecentProject(const QString &path)
{
    QSettings settings;
    QStringList projects = settings.value(QStringLiteral("projects/recent")).toStringList();
    projects.removeAll(path);
    settings.setValue(QStringLiteral("projects/recent"), projects);
    settings.sync();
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
    dialog.setWindowTitle(tr("GitHub — repositórios"));
    dialog.setMinimumSize(760, 600);
    auto *layout = new QVBoxLayout(&dialog);

    auto *heading = new QLabel(tr("Seus repositórios GitHub"));
    QFont headingFont = heading->font();
    headingFont.setPointSize(15);
    headingFont.setBold(true);
    heading->setFont(headingFont);
    layout->addWidget(heading);

    auto *description = new QLabel(
        tr("Entre com sua conta GitHub, pesquise seus projetos e clone sem copiar URLs. "
           "Repositórios públicos e privados autorizados aparecem nesta lista."));
    description->setWordWrap(true);
    layout->addWidget(description);

    auto *toolbar = new QHBoxLayout;
    auto *searchEdit = new QLineEdit;
    searchEdit->setPlaceholderText(tr("Pesquisar por nome do repositório ou organização…"));
    auto *refreshButton = new QPushButton(tr("Atualizar"));
    auto *loginButton = new QPushButton(m_githubToken.isEmpty()
                                            ? tr("Entrar com GitHub")
                                            : tr("Conta conectada"));
    toolbar->addWidget(searchEdit, 1);
    toolbar->addWidget(refreshButton);
    toolbar->addWidget(loginButton);
    layout->addLayout(toolbar);

    auto *accountLabel = new QLabel(m_githubToken.isEmpty()
                                        ? tr("Conecte sua conta GitHub para listar seus repositórios.")
                                        : tr("Sessão GitHub ativa nesta execução."));
    accountLabel->setStyleSheet("color: #777;");
    layout->addWidget(accountLabel);

    auto *repositoryList = new QListWidget;
    repositoryList->setSelectionMode(QAbstractItemView::SingleSelection);
    layout->addWidget(repositoryList, 1);

    auto *destinationRow = new QHBoxLayout;
    auto *destinationEdit = new QLineEdit(QDir::homePath());
    auto *browseButton = new QPushButton(tr("Selecionar pasta…"));
    destinationRow->addWidget(new QLabel(tr("Destino:")));
    destinationRow->addWidget(destinationEdit, 1);
    destinationRow->addWidget(browseButton);
    layout->addLayout(destinationRow);

    auto *buttons = new QDialogButtonBox(QDialogButtonBox::Cancel);
    auto *cloneButton = buttons->addButton(tr("Clonar selecionado"), QDialogButtonBox::AcceptRole);
    cloneButton->setEnabled(false);
    layout->addWidget(buttons);

    auto request = [this](const QUrl &url, const QByteArray &method,
                          const QByteArray &body = QByteArray(),
                          const QString &token = QString()) -> QByteArray {
        QNetworkRequest req(url);
        req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("VibeStudio/0.3.0"));
        req.setRawHeader("Accept", "application/json");
        req.setTransferTimeout(15000);
        if (!token.isEmpty())
            req.setRawHeader("Authorization", QByteArray("Bearer ") + token.toUtf8());
        QNetworkReply *reply = nullptr;
        if (method == "POST") {
            req.setHeader(QNetworkRequest::ContentTypeHeader,
                          QStringLiteral("application/x-www-form-urlencoded"));
            reply = m_network->post(req, body);
        } else {
            reply = m_network->get(req);
        }
        QEventLoop loop;
        connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
        loop.exec();
        const QByteArray data = reply->readAll();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QString error = reply->errorString();
        reply->deleteLater();
        if (status < 200 || status >= 300) {
            if (!data.isEmpty())
                return data;
            return QJsonDocument(QJsonObject{
                {QStringLiteral("message"), error},
                {QStringLiteral("http_status"), status}
            }).toJson(QJsonDocument::Compact);
        }
        return data;
    };

    auto loadRepositories = [&]() {
        repositoryList->clear();
        if (m_githubToken.isEmpty()) {
            accountLabel->setText(tr("Entre com o GitHub para carregar repositórios públicos e privados."));
            return;
        }
        accountLabel->setText(tr("Carregando repositórios da sua conta…"));
        const QByteArray response = request(
            QUrl(QStringLiteral("https://api.github.com/user/repos?visibility=all&affiliation=owner,collaborator,organization_member&per_page=100&sort=updated")),
            "GET", {}, m_githubToken);
        QJsonParseError parseError;
        const QJsonDocument document = QJsonDocument::fromJson(response, &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isArray()) {
            const QString message = QJsonDocument::fromJson(response).object()
                                        .value(QStringLiteral("message")).toString();
            accountLabel->setText(tr("Não foi possível carregar a lista: %1").arg(message));
            return;
        }
        for (const QJsonValue &value : document.array()) {
            const QJsonObject repository = value.toObject();
            const QString fullName = repository.value(QStringLiteral("full_name")).toString();
            if (fullName.isEmpty()) continue;
            const bool isPrivate = repository.value(QStringLiteral("private")).toBool();
            const QString visibility = isPrivate ? tr("Privado") : tr("Público");
            const QString descriptionText = repository.value(QStringLiteral("description")).toString();
            auto *item = new QListWidgetItem(
                QStringLiteral("%1   •   %2%3")
                    .arg(fullName, visibility,
                         descriptionText.isEmpty() ? QString() : QStringLiteral("\n") + descriptionText),
                repositoryList);
            item->setData(Qt::UserRole, fullName);
            item->setData(Qt::UserRole + 1,
                          repository.value(QStringLiteral("clone_url")).toString());
            item->setToolTip(descriptionText);
        }
        accountLabel->setText(tr("%1 repositório(s) encontrado(s).").arg(repositoryList->count()));
        cloneButton->setEnabled(repositoryList->count() > 0);
    };

    connect(searchEdit, &QLineEdit::textChanged, &dialog, [repositoryList](const QString &query) {
        for (int i = 0; i < repositoryList->count(); ++i) {
            auto *item = repositoryList->item(i);
            item->setHidden(!item->text().contains(query.trimmed(), Qt::CaseInsensitive));
        }
    });
    connect(repositoryList, &QListWidget::itemSelectionChanged, &dialog,
            [repositoryList, cloneButton]() {
        cloneButton->setEnabled(repositoryList->currentItem() != nullptr);
    });
    connect(refreshButton, &QPushButton::clicked, &dialog, loadRepositories);

    connect(loginButton, &QPushButton::clicked, &dialog, [&, this]() {
        QSettings settings;
        QString clientId = settings.value(QStringLiteral("github/client_id")).toString();
        if (clientId.isEmpty()) {
            bool accepted = false;
            clientId = QInputDialog::getText(
                &dialog, tr("Configurar acesso ao GitHub"),
                tr("Informe o Client ID do OAuth App do Vibe Studio.\n"
                   "Crie um OAuth App nas configurações do GitHub e habilite Device Flow."),
                QLineEdit::Normal, QString(), &accepted).trimmed();
            if (!accepted || clientId.isEmpty()) return;
            settings.setValue(QStringLiteral("github/client_id"), clientId);
        }

        const QByteArray deviceResponse = request(
            QUrl(QStringLiteral("https://github.com/login/device/code")), "POST",
            QByteArray("client_id=") + QUrl::toPercentEncoding(clientId) +
                QByteArray("&scope=repo%20read%3Auser"));
        const QJsonObject device = QJsonDocument::fromJson(deviceResponse).object();
        const QString deviceCode = device.value(QStringLiteral("device_code")).toString();
        const QString userCode = device.value(QStringLiteral("user_code")).toString();
        const QUrl verificationUri(device.value(QStringLiteral("verification_uri")).toString());
        if (deviceCode.isEmpty() || userCode.isEmpty() || !verificationUri.isValid()) {
            accountLabel->setText(tr("Falha ao iniciar autenticação. Confira o Client ID e se o Device Flow está habilitado."));
            return;
        }

        QDialog authDialog(&dialog);
        authDialog.setWindowTitle(tr("Autorizar Vibe Studio no GitHub"));
        auto *authLayout = new QVBoxLayout(&authDialog);
        auto *instructions = new QLabel(
            tr("1. Abra a página oficial do GitHub.\n"
               "2. Informe o código abaixo e autorize o Vibe Studio.\n"
               "3. Volte aqui e clique em “Já autorizei”."));
        instructions->setWordWrap(true);
        authLayout->addWidget(instructions);
        auto *codeLabel = new QLabel(userCode);
        QFont codeFont = codeLabel->font();
        codeFont.setPointSize(24);
        codeFont.setBold(true);
        codeLabel->setFont(codeFont);
        codeLabel->setAlignment(Qt::AlignCenter);
        codeLabel->setTextInteractionFlags(Qt::TextSelectableByMouse);
        authLayout->addWidget(codeLabel);
        auto *openButton = new QPushButton(tr("Abrir github.com/login/device"));
        auto *statusLabel = new QLabel(tr("Aguardando autorização…"));
        statusLabel->setWordWrap(true);
        auto *authButtons = new QDialogButtonBox(QDialogButtonBox::Cancel);
        auto *verifyButton = authButtons->addButton(tr("Já autorizei"), QDialogButtonBox::AcceptRole);
        authLayout->addWidget(openButton);
        authLayout->addWidget(statusLabel);
        authLayout->addWidget(authButtons);
        connect(openButton, &QPushButton::clicked, &authDialog,
                [verificationUri]() { QDesktopServices::openUrl(verificationUri); });
        connect(authButtons, &QDialogButtonBox::rejected, &authDialog, &QDialog::reject);
        connect(verifyButton, &QPushButton::clicked, &authDialog, [&, this]() {
            const QByteArray body = QByteArray("client_id=") + QUrl::toPercentEncoding(clientId) +
                QByteArray("&device_code=") + QUrl::toPercentEncoding(deviceCode) +
                QByteArray("&grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code");
            const QByteArray tokenResponse = request(
                QUrl(QStringLiteral("https://github.com/login/oauth/access_token")),
                "POST", body);
            const QJsonObject tokenObject = QJsonDocument::fromJson(tokenResponse).object();
            const QString token = tokenObject.value(QStringLiteral("access_token")).toString();
            if (!token.isEmpty()) {
                m_githubToken = token;
                authDialog.accept();
                return;
            }
            const QString error = tokenObject.value(QStringLiteral("error")).toString();
            if (error == QStringLiteral("authorization_pending")) {
                statusLabel->setText(tr("O GitHub ainda não confirmou a autorização. Aguarde alguns segundos e tente novamente."));
            } else if (error == QStringLiteral("slow_down")) {
                statusLabel->setText(tr("Aguarde um pouco mais antes de verificar novamente."));
            } else {
                statusLabel->setText(tr("Autorização não concluída: %1").arg(
                    tokenObject.value(QStringLiteral("error_description")).toString(error)));
            }
        });
        if (authDialog.exec() == QDialog::Accepted) {
            loginButton->setText(tr("Conta conectada"));
            const QByteArray userResponse = request(
                QUrl(QStringLiteral("https://api.github.com/user")), "GET", {}, m_githubToken);
            const QString login = QJsonDocument::fromJson(userResponse).object()
                                      .value(QStringLiteral("login")).toString();
            accountLabel->setText(login.isEmpty()
                ? tr("Conta GitHub conectada nesta execução.")
                : tr("Conectado como @%1").arg(login));
            loadRepositories();
        }
    });

    connect(browseButton, &QPushButton::clicked, &dialog, [&]() {
        const QString folder = QFileDialog::getExistingDirectory(
            &dialog, tr("Escolha a pasta de destino"), destinationEdit->text());
        if (!folder.isEmpty()) destinationEdit->setText(folder);
    });
    connect(buttons, &QDialogButtonBox::rejected, &dialog, &QDialog::reject);
    connect(buttons, &QDialogButtonBox::accepted, &dialog, &QDialog::accept);
    connect(cloneButton, &QPushButton::clicked, &dialog, [&]() {
        if (repositoryList->currentItem()) dialog.accept();
    });

    if (!m_githubToken.isEmpty()) loadRepositories();
    if (dialog.exec() != QDialog::Accepted)
        return tr("Clonagem cancelada.");

    QListWidgetItem *selected = repositoryList->currentItem();
    if (!selected) return tr("Selecione um repositório.");
    const QString repositoryName = selected->data(Qt::UserRole).toString();
    const QString cloneUrl = selected->data(Qt::UserRole + 1).toString();
    const QString parent = destinationEdit->text().trimmed();
    if (repositoryName.isEmpty() || cloneUrl.isEmpty() || parent.isEmpty() || !QDir(parent).exists())
        return tr("Selecione um repositório e uma pasta de destino válida.");

    const QString destination = QDir(parent).filePath(repositoryName.section('/', -1));
    if (QFileInfo::exists(destination))
        return tr("A pasta de destino já existe: ") + destination;

    QProcess cloneProcess;
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("GIT_TERMINAL_PROMPT"), QStringLiteral("0"));
    QTemporaryDir credentialDir;
    if (!m_githubToken.isEmpty() && credentialDir.isValid()) {
        const QString askpassPath = credentialDir.filePath(QStringLiteral("askpass.sh"));
        QFile askpass(askpassPath);
        if (askpass.open(QIODevice::WriteOnly | QIODevice::Text)) {
            askpass.write("#!/bin/sh\ncase \"$1\" in *Username*) printf '%s\\n' 'x-access-token' ;; *) printf '%s\\n' \"$VIBESTUDIO_GITHUB_TOKEN\" ;; esac\n");
            askpass.close();
            askpass.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner);
            environment.insert(QStringLiteral("GIT_ASKPASS"), askpassPath);
            environment.insert(QStringLiteral("GIT_TERMINAL_PROMPT"), QStringLiteral("0"));
            environment.insert(QStringLiteral("VIBESTUDIO_GITHUB_TOKEN"), m_githubToken);
        }
    }
    cloneProcess.setProcessEnvironment(environment);
    cloneProcess.start(QStringLiteral("git"), {
        QStringLiteral("clone"), QStringLiteral("--"), cloneUrl, destination
    });
    if (!cloneProcess.waitForStarted(5000))
        return tr("Não foi possível iniciar o Git. Verifique se ele está instalado.");
    if (!cloneProcess.waitForFinished(-1))
        return tr("O processo de clonagem não foi concluído.");
    const QString output = QString::fromUtf8(cloneProcess.readAllStandardError()).trimmed();
    if (cloneProcess.exitStatus() != QProcess::NormalExit || cloneProcess.exitCode() != 0)
        return tr("Falha ao clonar %1.\n%2").arg(repositoryName, output);
    return tr("Repositório %1 clonado com sucesso em: %2").arg(repositoryName, destination);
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
