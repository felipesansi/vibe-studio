#pragma once

#include <QObject>
#include <QString>
#include <QStringList>

class QNetworkAccessManager;
class QProcess;
class CodeHighlighter;

class FileService final : public QObject
{
    Q_OBJECT
public:
    explicit FileService(QObject *parent = nullptr);

    Q_INVOKABLE QString openTextFile();
    Q_INVOKABLE QString openAbsoluteTextFile(const QString &path);
    Q_INVOKABLE bool saveTextFile(const QString &path, const QString &content);
    Q_INVOKABLE QString saveTextFileAs(const QString &content);
    Q_INVOKABLE QString chooseFolder();
    Q_INVOKABLE QStringList recentProjects() const;
    Q_INVOKABLE void rememberProject(const QString &path);
    Q_INVOKABLE QString chooseDotnetDebugTarget(const QString &root);
    Q_INVOKABLE QStringList listProjectFiles(const QString &root) const;
    Q_INVOKABLE QString openWorkspaceFile(const QString &root, const QString &relativePath);
    Q_INVOKABLE void setSyntax(QObject *textDocument, const QString &fileName);
    Q_INVOKABLE void runCommand(const QString &workingDirectory, const QString &command);
    Q_INVOKABLE void cancelCommand();
    Q_INVOKABLE void gitStatus(const QString &workingDirectory);
    Q_INVOKABLE void gitDiff(const QString &workingDirectory);
    Q_INVOKABLE void gitStagedDiff(const QString &workingDirectory);
    Q_INVOKABLE void gitStageAll(const QString &workingDirectory);
    Q_INVOKABLE void gitCommit(const QString &workingDirectory, const QString &message);
    Q_INVOKABLE void gitCreateBranch(const QString &workingDirectory, const QString &name);
    Q_INVOKABLE void gitPull(const QString &workingDirectory);
    Q_INVOKABLE void gitPush(const QString &workingDirectory);
    Q_INVOKABLE void showInstalledDotnetSdks(const QString &workingDirectory);
    Q_INVOKABLE void listDotnetTemplates(const QString &workingDirectory);
    Q_INVOKABLE void listNugetPackages(const QString &workingDirectory);
    Q_INVOKABLE void buildDotnetProject(const QString &workingDirectory);
    Q_INVOKABLE void testDotnetProject(const QString &workingDirectory);
    Q_INVOKABLE void runDotnetProject(const QString &workingDirectory);
    Q_INVOKABLE void addNugetPackage(const QString &workingDirectory, const QString &packageName);
    Q_INVOKABLE void searchNugetPackages(const QString &query);
    Q_INVOKABLE QString createDotnetProject(const QString &templateName);
    Q_INVOKABLE QString cloneRepository();
    Q_INVOKABLE void checkForUpdates();

signals:
    void updatesCheckFinished(const QString &result);
    void commandFinished(const QString &result, int exitCode);
    void nugetSearchFinished(const QString &json);

private:
    void startProcess(const QString &workingDirectory, const QString &program,
                      const QStringList &arguments);
    void finishUpdateCheck();
    QNetworkAccessManager *m_network = nullptr;
    bool m_appCheckDone = false;
    bool m_dotnetCheckDone = false;
    QString m_appUpdateMessage;
    QString m_dotnetUpdateMessage;
    QString m_githubToken;
    QProcess *m_commandProcess = nullptr;
    CodeHighlighter *m_highlighter = nullptr;
};
