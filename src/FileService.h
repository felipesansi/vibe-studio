#pragma once

#include <QObject>
#include <QString>
#include <QStringList>

class QNetworkAccessManager;

class FileService final : public QObject
{
    Q_OBJECT
public:
    explicit FileService(QObject *parent = nullptr);

    Q_INVOKABLE QString openTextFile();
    Q_INVOKABLE bool saveTextFile(const QString &path, const QString &content);
    Q_INVOKABLE QString chooseFolder();
    Q_INVOKABLE QStringList recentProjects() const;
    Q_INVOKABLE bool openProject(const QString &path);
    Q_INVOKABLE void removeRecentProject(const QString &path);
    Q_INVOKABLE QString createDotnetProject(const QString &templateName);
    Q_INVOKABLE QString cloneRepository();
    Q_INVOKABLE void checkForUpdates();

signals:
    void updatesCheckFinished(const QString &result);

private:
    void finishUpdateCheck();
    QNetworkAccessManager *m_network = nullptr;
    bool m_appCheckDone = false;
    bool m_dotnetCheckDone = false;
    QString m_appUpdateMessage;
    QString m_dotnetUpdateMessage;
    QString m_githubToken;
};
