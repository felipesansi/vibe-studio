#pragma once

#include <QObject>
#include <QByteArray>
#include <QHash>
#include <QJsonArray>
#include <QJsonObject>

class QProcess;

class DebugAdapter final : public QObject
{
    Q_OBJECT
public:
    explicit DebugAdapter(QObject *parent = nullptr);
    Q_INVOKABLE void startDotnet(const QString &workspace, const QString &program);
    Q_INVOKABLE void setBreakpoint(const QString &filePath, int line);
    Q_INVOKABLE void continueExecution();
    Q_INVOKABLE void stepOver();
    Q_INVOKABLE void stepInto();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void requestStackTrace(int threadId = 1);

signals:
    void stateChanged(const QString &state);
    void outputReceived(const QString &output);
    void stackTraceReceived(const QString &json);
    void variablesReceived(const QString &json);

private:
    int sendRequest(const QString &command, const QJsonObject &arguments = {});
    void sendMessage(const QJsonObject &message);
    void handleOutput();
    void handleMessage(const QJsonObject &message);
    void sendConfiguration();
    void requestScopes(int frameId);
    QProcess *m_process = nullptr;
    QByteArray m_buffer;
    int m_seq = 0;
    int m_initializeSeq = 0;
    int m_launchSeq = 0;
    int m_configurationSeq = 0;
    int m_stackTraceSeq = 0;
    int m_scopesSeq = 0;
    int m_threadId = 1;
    bool m_initialized = false;
    QString m_workspace;
    QString m_program;
    QHash<QString, int> m_breakpoints;
    QHash<int, QString> m_variableRequestScopes;
    QJsonArray m_variables;
};
