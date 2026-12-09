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
    const QString ghPath = QStandardPaths::findExecutable(QStringLiteral("gh"));
    if (ghPath.isEmpty()) {
        QMessageBox::information(nullptr, tr("GitHub CLI necessário"),
            tr("Para navegar pelos repositórios da sua conta sem colar URLs, instale o GitHub CLI (gh).\n\n"
               "Depois, abra novamente esta opção. A instalação oficial está em https://cli.github.com/."));
        QDesktopServices::openUrl(QUrl(QStringLiteral("https://cli.github.com/")));
        return tr("Instale o GitHub CLI para usar o navegador de repositórios.");
    }

    QDialog dialog;
    dialog.setWindowTitle(tr("Clonar repositório"));
    dialog.setMinimumSize(680, 560);
    auto *layout = new QVBoxLayout(&dialog);

    auto *heading = new QLabel(tr("Escolha um repositório da sua conta GitHub"));
    QFont headingFont = heading->font();
    headingFont.setPointSize(14);
    headingFont.setBold(true);
    heading->setFont(headingFont);
    layout->addWidget(heading);

    auto *description = new QLabel(
        tr("Pesquise seus repositórios públicos e privados. Não é necessário copiar ou colar uma URL."));
    description->setWordWrap(true);
    layout->addWidget(description);

    auto *toolbar = new QHBoxLayout;
    auto *searchEdit = new QLineEdit;
    searchEdit->setPlaceholderText(tr("Pesquisar repositórios..."));
    auto *refreshButton = new QPushButton(tr("Atualizar lista"));
    auto *loginButton = new QPushButton(tr("Entrar no GitHub"));
    toolbar->addWidget(searchEdit, 1);
    toolbar->addWidget(refreshButton);
    toolbar->addWidget(loginButton);
    layout->addLayout(toolbar);

    auto *accountLabel = new QLabel;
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
    auto *cloneButton = buttons->addButton(tr("Clonar repositório"), QDialogButtonBox::AcceptRole);
    cloneButton->setEnabled(false);
    layout->addWidget(buttons);

    auto loadRepositories = [&]() {
        repositoryList->clear();
        accountLabel->setText(tr("Carregando repositórios da conta GitHub…"));
        QProcess process;
        process.start(ghPath, {
            QStringLiteral("api"), QStringLiteral("--paginate"), QStringLiteral("--slurp"),
            QStringLiteral("/user/repos?visibility=all&affiliation=owner,collaborator,organization_member&per_page=100")
        });
        if (!process.waitForStarted(5000) || !process.waitForFinished(30000) ||
            process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
            const QString error = QString::fromUtf8(process.readAllStandardError()).trimmed();
            accountLabel->setText(tr("Não foi possível carregar os repositórios."));
            QMessageBox::warning(&dialog, tr("GitHub"),
                error.isEmpty()
                    ? tr("Entre na sua conta GitHub e tente atualizar a lista.")
                    : error);
            return;
        }

        QJsonParseError parseError;
        const QJsonDocument document = QJsonDocument::fromJson(process.readAllStandardOutput(), &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isArray()) {
            accountLabel->setText(tr("Resposta inválida recebida do GitHub."));
            return;
        }

        QJsonArray repositories;
        for (const QJsonValue &page : document.array()) {
            if (page.isArray()) {
                for (const QJsonValue &value : page.toArray())
                    repositories.append(value);
            } else if (page.isObject()) {
                repositories.append(page);
            }
        }
        for (const QJsonValue &value : repositories) {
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
            item->setData(Qt::UserRole + 1, isPrivate);
            item->setToolTip(descriptionText);
        }

        accountLabel->setText(tr("%1 repositório(s) encontrado(s) • GitHub")
                                  .arg(repositoryList->count()));
        cloneButton->setEnabled(repositoryList->count() > 0);
    };

    connect(searchEdit, &QLineEdit::textChanged, &dialog, [repositoryList](const QString &query) {
        const QString normalized = query.trimmed();
        for (int i = 0; i < repositoryList->count(); ++i) {
            QListWidgetItem *item = repositoryList->item(i);
            item->setHidden(!item->text().contains(normalized, Qt::CaseInsensitive));
        }
    });

    connect(repositoryList, &QListWidget::itemSelectionChanged, &dialog, [repositoryList, cloneButton]() {
        cloneButton->setEnabled(repositoryList->currentItem() != nullptr);
    });

    connect(refreshButton, &QPushButton::clicked, &dialog, loadRepositories);

    connect(loginButton, &QPushButton::clicked, &dialog, [&dialog]() {
        QString terminal = QStandardPaths::findExecutable(QStringLiteral("x-terminal-emulator"));
        if (!terminal.isEmpty()) {
            QProcess::startDetached(terminal, {
                QStringLiteral("-e"), QStringLiteral("gh"), QStringLiteral("auth"),
                QStringLiteral("login"), QStringLiteral("--web"),
                QStringLiteral("--git-protocol"), QStringLiteral("https")
            });
        } else {
#ifdef Q_OS_WIN
            QProcess::startDetached(QStringLiteral("cmd.exe"), {
                QStringLiteral("/c"), QStringLiteral("start"), QStringLiteral("GitHub Login"),
                QStringLiteral("powershell"), QStringLiteral("-NoExit"),
                QStringLiteral("-Command"),
                QStringLiteral("gh auth login --web --git-protocol https")
            });
#elif defined(Q_OS_MACOS)
            QProcess::startDetached(QStringLiteral("osascript"), {
                QStringLiteral("-e"),
                QStringLiteral("tell application \"Terminal\" to do script \"gh auth login --web --git-protocol https\"")
            });
#else
            QMessageBox::warning(&dialog, QObject::tr("Terminal não encontrado"),
                QObject::tr("Abra um terminal e execute: gh auth login --web --git-protocol https"));
            return;
#endif
        }
        QMessageBox::information(&dialog, tr("Autenticação GitHub"),
            tr("Conclua a autenticação na janela do terminal que foi aberta.\n"
               "Quando terminar, volte aqui e clique em “Atualizar lista”."));
    });

    connect(browseButton, &QPushButton::clicked, &dialog, [&]() {
        const QString folder = QFileDialog::getExistingDirectory(
            &dialog, tr("Escolha a pasta onde o repositório será clonado"),
            destinationEdit->text());
        if (!folder.isEmpty()) destinationEdit->setText(folder);
    });

    connect(buttons, &QDialogButtonBox::rejected, &dialog, &QDialog::reject);
    connect(buttons, &QDialogButtonBox::accepted, &dialog, &QDialog::accept);
    connect(cloneButton, &QPushButton::clicked, &dialog, [&]() {
        if (repositoryList->currentItem()) dialog.accept();
    });

    loadRepositories();
    if (dialog.exec() != QDialog::Accepted)
        return tr("Clonagem cancelada.");

    QListWidgetItem *selected = repositoryList->currentItem();
    if (!selected)
        return tr("Selecione um repositório para clonar.");

    const QString repositoryName = selected->data(Qt::UserRole).toString();
    const QString parent = destinationEdit->text().trimmed();
    if (repositoryName.isEmpty() || parent.isEmpty() || !QDir(parent).exists())
        return tr("Selecione um repositório e uma pasta de destino válida.");

    const QString destination = QDir(parent).filePath(repositoryName.section('/', -1));
    if (QFileInfo::exists(destination))
        return tr("A pasta de destino já existe: ") + destination;

    QProcess cloneProcess;
    cloneProcess.start(ghPath, {
        QStringLiteral("repo"), QStringLiteral("clone"),
        repositoryName, destination
    });
    if (!cloneProcess.waitForStarted(5000))
        return tr("Não foi possível iniciar o GitHub CLI.");
    if (!cloneProcess.waitForFinished(-1))
        return tr("O processo de clonagem não foi concluído.");

    const QString output = QString::fromUtf8(cloneProcess.readAllStandardError()).trimmed();
    if (cloneProcess.exitStatus() != QProcess::NormalExit || cloneProcess.exitCode() != 0) {
        return tr("Falha ao clonar %1.\n%2").arg(repositoryName, output);
    }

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
