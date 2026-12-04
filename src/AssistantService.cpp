#include "AssistantService.h"

#include <QByteArray>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>
#include <QUrlQuery>
#include <QHostAddress>
#include <QProcessEnvironment>

AssistantService::AssistantService(QObject *parent) : QObject(parent) {}

bool AssistantService::busy() const { return m_busy; }

void AssistantService::setBusy(bool value)
{
    if (m_busy == value) return;
    m_busy = value;
    emit busyChanged();
}

void AssistantService::sendMessage(const QString &endpoint,
                                   const QString &model,
                                   const QVariantList &history,
                                   const QString &codeContext)
{
    if (busy()) return;

    const QUrl url(endpoint.trimmed());
    if (!url.isValid() || (url.scheme() != QStringLiteral("https") &&
                           url.scheme() != QStringLiteral("http")) ||
        url.host().isEmpty()) {
        emit errorOccurred(QStringLiteral("Informe um endpoint HTTP(S) válido."));
        return;
    }

    const bool loopback = url.host() == QStringLiteral("localhost") ||
                          url.host() == QStringLiteral("127.0.0.1") ||
                          url.host() == QStringLiteral("::1");
    if (url.scheme() == QStringLiteral("http") && !loopback) {
        emit errorOccurred(QStringLiteral("Por segurança, use HTTPS para provedores remotos. HTTP é permitido somente em localhost."));
        return;
    }

    if (model.trimmed().isEmpty()) {
        emit errorOccurred(QStringLiteral("Informe o nome do modelo."));
        return;
    }

    QJsonArray messages;
    QJsonObject systemMessage;
    systemMessage.insert(QStringLiteral("role"), QStringLiteral("system"));
    QString systemPrompt = QStringLiteral(
        "Você é o Vibe AI, assistente de programação integrado ao Vibe Studio. "
        "Responda em português brasileiro por padrão. Seja preciso, explique decisões "
        "e forneça código completo quando solicitado. Não afirme que executou alterações "
        "ou comandos que não foram realizados.");
    if (!codeContext.trimmed().isEmpty()) {
        QString context = codeContext.left(24000);
        systemPrompt += QStringLiteral("\n\nContexto do editor atual (somente leitura):\n") + context;
    }
    systemMessage.insert(QStringLiteral("content"), systemPrompt);
    messages.append(systemMessage);

    for (const QVariant &item : history) {
        const QVariantMap message = item.toMap();
        const QString role = message.value(QStringLiteral("role")).toString();
        const QString content = message.value(QStringLiteral("content")).toString();
        if ((role == QStringLiteral("user") || role == QStringLiteral("assistant")) &&
            !content.trimmed().isEmpty()) {
            QJsonObject entry;
            entry.insert(QStringLiteral("role"), role);
            entry.insert(QStringLiteral("content"), content);
            messages.append(entry);
        }
    }

    QJsonObject payload;
    payload.insert(QStringLiteral("model"), model.trimmed());
    payload.insert(QStringLiteral("messages"), messages);
    payload.insert(QStringLiteral("stream"), false);

    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    request.setRawHeader("Accept", "application/json");

    const QString apiKey = qEnvironmentVariable("VIBE_AI_API_KEY",
                              qEnvironmentVariable("OPENAI_API_KEY"));
    if (!apiKey.isEmpty())
        request.setRawHeader("Authorization", QByteArray("Bearer ") + apiKey.toUtf8());

    setBusy(true);
    m_reply = m_network.post(request, QJsonDocument(payload).toJson(QJsonDocument::Compact));
    m_reply->setTransferTimeout(120000);

    connect(m_reply, &QNetworkReply::finished, this, [this] {
        if (!m_reply) {
            setBusy(false);
            return;
        }

        QNetworkReply *reply = m_reply;
        m_reply = nullptr;
        const QByteArray body = reply->readAll();
        const auto networkError = reply->error();
        const int statusCode = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        reply->deleteLater();
        setBusy(false);

        if (networkError != QNetworkReply::NoError) {
            QString detail = QString::fromUtf8(body).trimmed();
            if (detail.isEmpty()) detail = reply->errorString();
            emit errorOccurred(QStringLiteral("Falha na API (HTTP %1): %2").arg(statusCode).arg(detail));
            return;
        }

        QJsonParseError parseError;
        const QJsonDocument document = QJsonDocument::fromJson(body, &parseError);
        if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
            emit errorOccurred(QStringLiteral("O provedor retornou uma resposta JSON inválida."));
            return;
        }

        const QJsonArray choices = document.object().value(QStringLiteral("choices")).toArray();
        if (choices.isEmpty()) {
            const QString providerError = document.object().value(QStringLiteral("error")).toObject()
                                              .value(QStringLiteral("message")).toString();
            emit errorOccurred(providerError.isEmpty()
                ? QStringLiteral("A resposta não contém choices[0].message.content. Verifique se o endpoint é compatível com a API OpenAI.")
                : providerError);
            return;
        }

        const QString answer = choices.first().toObject()
                                   .value(QStringLiteral("message")).toObject()
                                   .value(QStringLiteral("content")).toString().trimmed();
        if (answer.isEmpty()) {
            emit errorOccurred(QStringLiteral("O modelo retornou uma resposta vazia."));
            return;
        }
        emit responseReceived(answer);
    });
}

void AssistantService::cancel()
{
    if (m_reply) {
        m_reply->abort();
        m_reply = nullptr;
        setBusy(false);
    }
}
