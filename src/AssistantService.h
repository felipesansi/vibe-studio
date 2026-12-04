#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QPointer>
#include <QVariantList>

class QNetworkReply;

class AssistantService final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit AssistantService(QObject *parent = nullptr);
    bool busy() const;

    Q_INVOKABLE void sendMessage(const QString &endpoint,
                                 const QString &model,
                                 const QVariantList &history,
                                 const QString &codeContext);
    Q_INVOKABLE void cancel();

signals:
    void responseReceived(const QString &text);
    void errorOccurred(const QString &message);
    void busyChanged();

private:
    void setBusy(bool value);
    QNetworkAccessManager m_network;
    QPointer<QNetworkReply> m_reply;
    bool m_busy = false;
};
