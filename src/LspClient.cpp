#include "LspClient.h"

#include <QFileInfo>
#include <QCoreApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>
#include <QUrl>

LspClient::LspClient(QObject *parent) : QObject(parent), m_changeTimer(new QTimer(this))
{
    m_changeTimer->setSingleShot(true);
    m_changeTimer->setInterval(250);
    connect(m_changeTimer, &QTimer::timeout, this, [this]() { sendChangeDocument(m_pendingText); });
}

bool LspClient::isRunning() const
{
    return m_process && m_process->state() == QProcess::Running && m_initialized;
}

void LspClient::openFile(const QString &workspace, const QString &filePath,
                         const QString &text)
{
    const QString suffix = QFileInfo(filePath).suffix().toLower();
    QString language;
    if (suffix == QStringLiteral("cs")) language = QStringLiteral("csharp");
    else if (suffix == QStringLiteral("cpp") || suffix == QStringLiteral("cc") || suffix == QStringLiteral("c") || suffix == QStringLiteral("h") || suffix == QStringLiteral("hpp")) language = QStringLiteral("cpp");
    else if (suffix == QStringLiteral("js") || suffix == QStringLiteral("mjs")) language = QStringLiteral("javascript");
    else if (suffix == QStringLiteral("ts") || suffix == QStringLiteral("tsx")) language = QStringLiteral("typescript");
    else if (suffix == QStringLiteral("py")) language = QStringLiteral("python");
    if (language.isEmpty()) {
        stop();
        emit diagnosticsChanged(QStringLiteral("[]"));
        emit serverStateChanged(tr("Nenhum servidor de linguagem configurado para este tipo de arquivo."));
        return;
    }
    if (m_process && m_process->state() == QProcess::Running &&
        QFileInfo(m_filePath).suffix().compare(suffix, Qt::CaseInsensitive) == 0 &&
        m_workspace == workspace && m_initialized) {
        if (!m_uri.isEmpty()) {
            sendMessage(QJsonObject{{QStringLiteral("jsonrpc"), QStringLiteral("2.0")},
                {QStringLiteral("method"), QStringLiteral("textDocument/didClose")},
                {QStringLiteral("params"), QJsonObject{{QStringLiteral("textDocument"), QJsonObject{{QStringLiteral("uri"), m_uri}}}}}});
        }
        m_filePath = filePath;
        m_uri = QUrl::fromLocalFile(filePath).toString(QUrl::FullyEncoded);
        m_language = language;
        m_documentVersion = 1;
        sendOpenDocument(text);
        return;
    }
    startServer(workspace, filePath, language, text);
}

void LspClient::startServer(const QString &workspace, const QString &filePath,
                            const QString &language, const QString &text)
{
    stop();
    m_workspace = workspace;
    m_filePath = filePath;
    m_uri = QUrl::fromLocalFile(filePath).toString(QUrl::FullyEncoded);
    m_language = language;
    m_documentVersion = 1;
    m_initialized = false;
    m_buffer.clear();
    m_pendingText = text;
    QString program;
    QStringList args;
    if (language == QStringLiteral("cpp")) program = QStringLiteral("clangd");
    else if (language == QStringLiteral("csharp")) program = QStringLiteral("csharp-ls");
    else if (language == QStringLiteral("typescript") || language == QStringLiteral("javascript")) {
        program = QStringLiteral("typescript-language-server");
        args = {QStringLiteral("--stdio")};
    } else if (language == QStringLiteral("python")) {
        program = QStringLiteral("pyright-langserver");
        args = {QStringLiteral("--stdio")};
    }
    auto *process = new QProcess(this);
    m_process = process;
    process->setWorkingDirectory(workspace);
    connect(process, &QProcess::readyReadStandardOutput, this, &LspClient::handleOutput);
    connect(process, &QProcess::readyReadStandardError, this, [this, process]() {
        const QString details = QString::fromUtf8(process->readAllStandardError()).trimmed();
        if (!details.isEmpty()) emit serverStateChanged(details);
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            if (m_process == process) m_process = nullptr;
            emit serverStateChanged(tr("Servidor de linguagem não encontrado (%1). Instale-o e tente novamente.").arg(process->program()));
            process->deleteLater();
        }
    });
    connect(process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this,
            [this, process](int, QProcess::ExitStatus) {
        if (m_process == process) { m_process = nullptr; m_initialized = false; }
        if (process->error() != QProcess::FailedToStart)
            emit serverStateChanged(tr("Servidor de linguagem encerrado."));
        process->deleteLater();
    });
    connect(process, &QProcess::started, this, [this, workspace, program]() {
        const QUrl rootUrl = QUrl::fromLocalFile(workspace);
        const QJsonObject capabilities{
            {QStringLiteral("textDocument"), QJsonObject{
                {QStringLiteral("synchronization"), QJsonObject{{QStringLiteral("didSave"), true}}},
                {QStringLiteral("completion"), QJsonObject{{QStringLiteral("completionItem"), QJsonObject{{QStringLiteral("snippetSupport"), false}}}}},
                {QStringLiteral("hover"), QJsonObject{}},
                {QStringLiteral("definition"), QJsonObject{}},
                {QStringLiteral("publishDiagnostics"), QJsonObject{}}
            }}
        };
        m_initializeRequest = sendRequest(QStringLiteral("initialize"), QJsonObject{
            {QStringLiteral("processId"), QCoreApplication::applicationPid()},
            {QStringLiteral("clientInfo"), QJsonObject{{QStringLiteral("name"), QStringLiteral("Vibe Studio")}, {QStringLiteral("version"), QStringLiteral("0.4.0")}}},
            {QStringLiteral("rootUri"), rootUrl.toString(QUrl::FullyEncoded)},
            {QStringLiteral("workspaceFolders"), QJsonArray{QJsonObject{{QStringLiteral("uri"), rootUrl.toString(QUrl::FullyEncoded)}, {QStringLiteral("name"), QFileInfo(workspace).fileName()}}}},
            {QStringLiteral("capabilities"), capabilities}
        });
        emit serverStateChanged(tr("Iniciando servidor de linguagem (%1)…").arg(program));
    });
    process->start(program, args);
    emit serverStateChanged(tr("Iniciando servidor de linguagem (%1)…").arg(program));
}

void LspClient::stop()
{
    m_changeTimer->stop();
    if (m_process) {
        QProcess *old = m_process;
        m_process = nullptr;
        m_initialized = false;
        old->disconnect(this);
        old->kill();
        old->deleteLater();
    }
}

void LspClient::sendMessage(const QJsonObject &message)
{
    if (!m_process || m_process->state() != QProcess::Running) return;
    const QByteArray body = QJsonDocument(message).toJson(QJsonDocument::Compact);
    const QByteArray frame = "Content-Length: " + QByteArray::number(body.size()) + "\r\n\r\n" + body;
    m_process->write(frame);
}

int LspClient::sendRequest(const QString &method, const QJsonObject &params)
{
    const int id = ++m_requestId;
    sendMessage(QJsonObject{{QStringLiteral("jsonrpc"), QStringLiteral("2.0")},
                            {QStringLiteral("id"), id},
                            {QStringLiteral("method"), method},
                            {QStringLiteral("params"), params}});
    return id;
}

void LspClient::sendOpenDocument(const QString &text)
{
    sendMessage(QJsonObject{{QStringLiteral("jsonrpc"), QStringLiteral("2.0")},
        {QStringLiteral("method"), QStringLiteral("textDocument/didOpen")},
        {QStringLiteral("params"), QJsonObject{{QStringLiteral("textDocument"), QJsonObject{
            {QStringLiteral("uri"), m_uri}, {QStringLiteral("languageId"), m_language},
            {QStringLiteral("version"), m_documentVersion}, {QStringLiteral("text"), text}}}}}});
}

void LspClient::sendChangeDocument(const QString &text)
{
    if (!isRunning()) return;
    ++m_documentVersion;
    sendMessage(QJsonObject{{QStringLiteral("jsonrpc"), QStringLiteral("2.0")},
        {QStringLiteral("method"), QStringLiteral("textDocument/didChange")},
        {QStringLiteral("params"), QJsonObject{{QStringLiteral("textDocument"), QJsonObject{
            {QStringLiteral("uri"), m_uri}, {QStringLiteral("version"), m_documentVersion}}},
            {QStringLiteral("contentChanges"), QJsonArray{QJsonObject{{QStringLiteral("text"), text}}}}}}});
}

void LspClient::updateDocument(const QString &text)
{
    m_pendingText = text;
    if (m_initialized) m_changeTimer->start();
}

void LspClient::requestCompletion(int cursorOffset, const QString &text)
{
    if (!isRunning()) {
        emit completionReady(QStringLiteral("[]"));
        return;
    }
    const int offset = qBound(0, cursorOffset, text.size());
    const QString before = text.left(offset);
    const int line = before.count(QLatin1Char('\n'));
    const int lineStart = before.lastIndexOf(QLatin1Char('\n')) + 1;
    const int character = before.mid(lineStart).size();
    m_completionRequest = sendRequest(QStringLiteral("textDocument/completion"), QJsonObject{
        {QStringLiteral("textDocument"), QJsonObject{{QStringLiteral("uri"), m_uri}}},
        {QStringLiteral("position"), QJsonObject{{QStringLiteral("line"), line}, {QStringLiteral("character"), character}}}
    });
}

void LspClient::requestDefinition(int cursorOffset, const QString &text)
{
    if (!isRunning()) return;
    const int offset = qBound(0, cursorOffset, text.size());
    const QString before = text.left(offset);
    const int line = before.count(QLatin1Char('\n'));
    const int lineStart = before.lastIndexOf(QLatin1Char('\n')) + 1;
    const int character = before.mid(lineStart).size();
    m_definitionRequest = sendRequest(QStringLiteral("textDocument/definition"), QJsonObject{
        {QStringLiteral("textDocument"), QJsonObject{{QStringLiteral("uri"), m_uri}}},
        {QStringLiteral("position"), QJsonObject{{QStringLiteral("line"), line}, {QStringLiteral("character"), character}}}
    });
}

void LspClient::requestHover(int cursorOffset, const QString &text)
{
    if (!isRunning()) return;
    const int offset = qBound(0, cursorOffset, text.size());
    const QString before = text.left(offset);
    const int line = before.count(QLatin1Char('\n'));
    const int lineStart = before.lastIndexOf(QLatin1Char('\n')) + 1;
    const int character = before.mid(lineStart).size();
    m_hoverRequest = sendRequest(QStringLiteral("textDocument/hover"), QJsonObject{
        {QStringLiteral("textDocument"), QJsonObject{{QStringLiteral("uri"), m_uri}}},
        {QStringLiteral("position"), QJsonObject{{QStringLiteral("line"), line}, {QStringLiteral("character"), character}}}
    });
}

void LspClient::handleOutput()
{
    if (!m_process) return;
    m_buffer += m_process->readAllStandardOutput();
    while (true) {
        const qsizetype headerEnd = m_buffer.indexOf("\r\n\r\n");
        if (headerEnd < 0) return;
        const QByteArray header = m_buffer.left(headerEnd);
        int contentLength = -1;
        for (const QByteArray &line : header.split('\n')) {
            if (line.trimmed().toLower().startsWith("content-length:"))
                contentLength = line.mid(line.indexOf(':') + 1).trimmed().toInt();
        }
        if (contentLength < 0) { m_buffer.remove(0, headerEnd + 4); continue; }
        const qsizetype total = headerEnd + 4 + contentLength;
        if (m_buffer.size() < total) return;
        const QByteArray body = m_buffer.mid(headerEnd + 4, contentLength);
        m_buffer.remove(0, total);
        const QJsonObject object = QJsonDocument::fromJson(body).object();
        if (!object.isEmpty()) handleMessage(object);
    }
}

void LspClient::handleMessage(const QJsonObject &message)
{
    const QJsonValue method = message.value(QStringLiteral("method"));
    if (method.toString() == QStringLiteral("textDocument/publishDiagnostics")) {
        const QJsonObject params = message.value(QStringLiteral("params")).toObject();
        if (params.value(QStringLiteral("uri")).toString() == m_uri)
            emit diagnosticsChanged(QString::fromUtf8(QJsonDocument(params.value(QStringLiteral("diagnostics")).toArray()).toJson(QJsonDocument::Compact)));
        return;
    }
    if (!message.contains(QStringLiteral("id"))) return;
    const int id = message.value(QStringLiteral("id")).toInt(-1);
    if (id == m_initializeRequest && !message.value(QStringLiteral("error")).isObject()) {
        m_initialized = true;
        sendMessage(QJsonObject{{QStringLiteral("jsonrpc"), QStringLiteral("2.0")}, {QStringLiteral("method"), QStringLiteral("initialized")}, {QStringLiteral("params"), QJsonObject{}}});
        sendOpenDocument(m_pendingText);
        emit serverStateChanged(tr("Servidor de linguagem pronto (%1). Ctrl+Space abre sugestões.").arg(m_language));
    } else if (id == m_completionRequest) {
        QJsonValue result = message.value(QStringLiteral("result"));
        if (result.isObject()) result = result.toObject().value(QStringLiteral("items"));
        emit completionReady(QString::fromUtf8(QJsonDocument(result.toArray()).toJson(QJsonDocument::Compact)));
    } else if (id == m_definitionRequest) {
        QJsonValue location = message.value(QStringLiteral("result"));
        if (location.isArray() && !location.toArray().isEmpty()) location = location.toArray().first();
        const QJsonObject object = location.toObject();
        const QString uri = object.value(QStringLiteral("uri")).toString(object.value(QStringLiteral("targetUri")).toString());
        const QJsonObject range = object.value(QStringLiteral("range")).toObject().isEmpty()
            ? object.value(QStringLiteral("targetSelectionRange")).toObject()
            : object.value(QStringLiteral("range")).toObject();
        const QJsonObject start = range.value(QStringLiteral("start")).toObject();
        if (!uri.isEmpty())
            emit definitionReady(QUrl(uri).toLocalFile(), start.value(QStringLiteral("line")).toInt(), start.value(QStringLiteral("character")).toInt());
    } else if (id == m_hoverRequest) {
        const QJsonObject result = message.value(QStringLiteral("result")).toObject();
        const QJsonValue contents = result.value(QStringLiteral("contents"));
        QString text;
        if (contents.isString()) text = contents.toString();
        else if (contents.isObject()) text = contents.toObject().value(QStringLiteral("value")).toString();
        else if (contents.isArray()) {
            QStringList lines;
            for (const QJsonValue &item : contents.toArray())
                lines << (item.isString() ? item.toString() : item.toObject().value(QStringLiteral("value")).toString());
            text = lines.join(QLatin1Char('\n'));
        }
        emit hoverReady(text);
    }
}
