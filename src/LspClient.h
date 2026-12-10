#pragma once

#include <QObject>
#include <QByteArray>
#include <QJsonArray>
#include <QJsonObject>
#include <QString>

class QProcess;
class QTimer;

class LspClient final : public QObject
{
    Q_OBJECT
public:
    explicit LspClient(QObject *parent = nullptr);
    Q_INVOKABLE void openFile(const QString &workspace, const QString &filePath,
                              const QString &text);
    Q_INVOKABLE void updateDocument(const QString &text);
    Q_INVOKABLE void requestCompletion(int cursorOffset, const QString &text);
    Q_INVOKABLE void requestDefinition(int cursorOffset, const QString &text);
    Q_INVOKABLE void requestHover(int cursorOffset, const QString &text);
    Q_INVOKABLE void stop();
    Q_INVOKABLE bool isRunning() const;

signals:
    void diagnosticsChanged(const QString &json);
    void completionReady(const QString &json);
    void definitionReady(const QString &path, int line, int character);
    void hoverReady(const QString &contents);
    void serverStateChanged(const QString &message);

private:
    void startServer(const QString &workspace, const QString &filePath,
                     const QString &language, const QString &text);
    void sendMessage(const QJsonObject &message);
    int sendRequest(const QString &method, const QJsonObject &params);
    void handleMessage(const QJsonObject &message);
    void handleOutput();
    void sendOpenDocument(const QString &text);
    void sendChangeDocument(const QString &text);
    QProcess *m_process = nullptr;
    QTimer *m_changeTimer = nullptr;
    QByteArray m_buffer;
    QString m_workspace;
    QString m_filePath;
    QString m_uri;
    QString m_language;
    QString m_pendingText;
    int m_requestId = 0;
    int m_initializeRequest = 0;
    int m_documentVersion = 1;
    int m_completionRequest = 0;
    int m_definitionRequest = 0;
    int m_hoverRequest = 0;
    bool m_initialized = false;
};
