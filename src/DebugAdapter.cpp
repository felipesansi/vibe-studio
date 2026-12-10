#include "DebugAdapter.h"

#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>

DebugAdapter::DebugAdapter(QObject *parent) : QObject(parent) {}

void DebugAdapter::startDotnet(const QString &workspace, const QString &program)
{
    stop();
    if (!QFileInfo(program).isFile() || !QFileInfo(workspace).isDir()) {
        emit stateChanged(tr("Selecione uma DLL .NET existente e uma pasta de projeto."));
        return;
    }
    m_workspace = workspace;
    m_program = program;
    m_seq = 0;
    m_initialized = false;
    m_buffer.clear();
    auto *process = new QProcess(this);
    m_process = process;
    process->setWorkingDirectory(workspace);
    connect(process, &QProcess::readyReadStandardOutput, this, &DebugAdapter::handleOutput);
    connect(process, &QProcess::readyReadStandardError, this, [this, process]() {
        emit outputReceived(QString::fromUtf8(process->readAllStandardError()));
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            if (m_process == process) m_process = nullptr;
            emit stateChanged(tr("Depurador netcoredbg não encontrado. Instale-o e tente novamente."));
            process->deleteLater();
        }
    });
    connect(process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this,
            [this, process](int, QProcess::ExitStatus) {
        if (m_process == process) m_process = nullptr;
        emit stateChanged(tr("Sessão de depuração encerrada."));
        process->deleteLater();
    });
    process->start(QStringLiteral("netcoredbg"), {QStringLiteral("--interpreter=vscode")});
    connect(process, &QProcess::started, this, [this]() {
        m_initializeSeq = sendRequest(QStringLiteral("initialize"), QJsonObject{
            {QStringLiteral("clientID"), QStringLiteral("vibe-studio")},
            {QStringLiteral("clientName"), QStringLiteral("Vibe Studio")},
            {QStringLiteral("adapterID"), QStringLiteral("coreclr")},
            {QStringLiteral("pathFormat"), QStringLiteral("path")},
            {QStringLiteral("linesStartAt1"), true}, {QStringLiteral("columnsStartAt1"), true},
            {QStringLiteral("supportsVariableType"), true}, {QStringLiteral("supportsRunInTerminalRequest"), false}
        });
        emit stateChanged(tr("Iniciando sessão .NET com netcoredbg…"));
    });
}

int DebugAdapter::sendRequest(const QString &command, const QJsonObject &arguments)
{
    const int seq = ++m_seq;
    sendMessage(QJsonObject{{QStringLiteral("seq"), seq}, {QStringLiteral("type"), QStringLiteral("request")},
        {QStringLiteral("command"), command}, {QStringLiteral("arguments"), arguments}});
    return seq;
}

void DebugAdapter::sendMessage(const QJsonObject &message)
{
    if (!m_process || m_process->state() != QProcess::Running) return;
    const QByteArray body = QJsonDocument(message).toJson(QJsonDocument::Compact);
    m_process->write("Content-Length: " + QByteArray::number(body.size()) + "\r\n\r\n" + body);
}

void DebugAdapter::setBreakpoint(const QString &filePath, int line)
{
    if (line < 1) return;
    m_breakpoints.insert(filePath, line);
    if (!m_process || !m_initialized) return;
    QJsonArray breakpoints;
    breakpoints.append(QJsonObject{{QStringLiteral("line"), line}});
    sendRequest(QStringLiteral("setBreakpoints"), QJsonObject{
        {QStringLiteral("source"), QJsonObject{{QStringLiteral("path"), filePath}}},
        {QStringLiteral("breakpoints"), breakpoints},
        {QStringLiteral("sourceModified"), false}
    });
}

void DebugAdapter::sendConfiguration()
{
    for (auto it = m_breakpoints.cbegin(); it != m_breakpoints.cend(); ++it) {
        QJsonArray breakpoints{QJsonObject{{QStringLiteral("line"), it.value()}}};
        sendRequest(QStringLiteral("setBreakpoints"), QJsonObject{
            {QStringLiteral("source"), QJsonObject{{QStringLiteral("path"), it.key()}}},
            {QStringLiteral("breakpoints"), breakpoints},
            {QStringLiteral("sourceModified"), false}
        });
    }
    m_configurationSeq = sendRequest(QStringLiteral("configurationDone"));
}

void DebugAdapter::continueExecution()
{
    sendRequest(QStringLiteral("continue"), QJsonObject{{QStringLiteral("threadId"), m_threadId}});
    emit stateChanged(tr("Continuando execução…"));
}

void DebugAdapter::stepOver()
{
    sendRequest(QStringLiteral("next"), QJsonObject{{QStringLiteral("threadId"), m_threadId}});
}

void DebugAdapter::stepInto()
{
    sendRequest(QStringLiteral("stepIn"), QJsonObject{{QStringLiteral("threadId"), m_threadId}});
}

void DebugAdapter::pause()
{
    sendRequest(QStringLiteral("pause"), QJsonObject{{QStringLiteral("threadId"), m_threadId}});
}

void DebugAdapter::requestStackTrace(int threadId)
{
    m_threadId = threadId;
    m_stackTraceSeq = sendRequest(QStringLiteral("stackTrace"), QJsonObject{{QStringLiteral("threadId"), threadId}});
}

void DebugAdapter::requestScopes(int frameId)
{
    m_scopesSeq = sendRequest(QStringLiteral("scopes"), QJsonObject{{QStringLiteral("frameId"), frameId}});
}

void DebugAdapter::stop()
{
    if (!m_process) return;
    QProcess *old = m_process;
    m_process = nullptr;
    m_initialized = false;
    old->disconnect(this);
    old->kill();
    old->deleteLater();
}

void DebugAdapter::handleOutput()
{
    if (!m_process) return;
    m_buffer += m_process->readAllStandardOutput();
    while (true) {
        const qsizetype headerEnd = m_buffer.indexOf("\r\n\r\n");
        if (headerEnd < 0) return;
        int contentLength = -1;
        for (const QByteArray &line : m_buffer.left(headerEnd).split('\n'))
            if (line.trimmed().toLower().startsWith("content-length:"))
                contentLength = line.mid(line.indexOf(':') + 1).trimmed().toInt();
        if (contentLength < 0) { m_buffer.remove(0, headerEnd + 4); continue; }
        const qsizetype total = headerEnd + 4 + contentLength;
        if (m_buffer.size() < total) return;
        const QJsonObject message = QJsonDocument::fromJson(m_buffer.mid(headerEnd + 4, contentLength)).object();
        m_buffer.remove(0, total);
        if (!message.isEmpty()) handleMessage(message);
    }
}

void DebugAdapter::handleMessage(const QJsonObject &message)
{
    const QString type = message.value(QStringLiteral("type")).toString();
    if (type == QStringLiteral("event")) {
        const QString event = message.value(QStringLiteral("event")).toString();
        const QJsonObject body = message.value(QStringLiteral("body")).toObject();
        if (event == QStringLiteral("stopped")) {
            m_threadId = body.value(QStringLiteral("threadId")).toInt(1);
            emit stateChanged(tr("Execução pausada (%1). Consultando pilha…").arg(body.value(QStringLiteral("reason")).toString()));
            requestStackTrace(m_threadId);
        } else if (event == QStringLiteral("continued")) emit stateChanged(tr("Execução em andamento."));
        else if (event == QStringLiteral("output")) emit outputReceived(body.value(QStringLiteral("output")).toString());
        else if (event == QStringLiteral("terminated")) emit stateChanged(tr("Programa encerrado."));
        return;
    }
    if (type != QStringLiteral("response")) return;
    const int requestSeq = message.value(QStringLiteral("request_seq")).toInt();
    const bool success = message.value(QStringLiteral("success")).toBool();
    if (!success) {
        emit stateChanged(message.value(QStringLiteral("message")).toString(tr("Falha no depurador.")));
        return;
    }
    if (requestSeq == m_initializeSeq) {
        m_initialized = true;
        m_launchSeq = sendRequest(QStringLiteral("launch"), QJsonObject{
            {QStringLiteral("name"), QFileInfo(m_program).baseName()},
            {QStringLiteral("type"), QStringLiteral("coreclr")},
            {QStringLiteral("request"), QStringLiteral("launch")},
            {QStringLiteral("program"), m_program}, {QStringLiteral("cwd"), m_workspace},
            {QStringLiteral("args"), QJsonArray{}},
            {QStringLiteral("console"), QStringLiteral("internalConsole")},
            {QStringLiteral("stopAtEntry"), false}, {QStringLiteral("justMyCode"), true}
        });
    } else if (requestSeq == m_launchSeq) {
        sendConfiguration();
        emit stateChanged(tr("Depuração iniciada."));
    } else if (requestSeq == m_stackTraceSeq) {
        const QJsonArray frames = message.value(QStringLiteral("body")).toObject().value(QStringLiteral("stackFrames")).toArray();
        emit stackTraceReceived(QString::fromUtf8(QJsonDocument(frames).toJson(QJsonDocument::Compact)));
        m_variables = QJsonArray{};
        m_variableRequestScopes.clear();
        if (!frames.isEmpty()) requestScopes(frames.first().toObject().value(QStringLiteral("id")).toInt());
        emit stateChanged(tr("Execução pausada. Consulte os quadros da pilha no terminal."));
    } else if (requestSeq == m_scopesSeq) {
        const QJsonArray scopes = message.value(QStringLiteral("body")).toObject().value(QStringLiteral("scopes")).toArray();
        for (const QJsonValue &value : scopes) {
            const QJsonObject scope = value.toObject();
            const int reference = scope.value(QStringLiteral("variablesReference")).toInt();
            if (reference == 0) continue;
            const int seq = sendRequest(QStringLiteral("variables"), QJsonObject{{QStringLiteral("variablesReference"), reference}});
            m_variableRequestScopes.insert(seq, scope.value(QStringLiteral("name")).toString());
        }
        if (m_variableRequestScopes.isEmpty()) emit variablesReceived(QStringLiteral("[]"));
    } else if (m_variableRequestScopes.contains(requestSeq)) {
        const QString scopeName = m_variableRequestScopes.take(requestSeq);
        m_variables.append(QJsonObject{{QStringLiteral("scope"), scopeName},
            {QStringLiteral("variables"), message.value(QStringLiteral("body")).toObject().value(QStringLiteral("variables")).toArray()}});
        emit variablesReceived(QString::fromUtf8(QJsonDocument(m_variables).toJson(QJsonDocument::Compact)));
    }
}
