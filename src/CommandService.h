#pragma once

#include <QObject>
#include <QProcess>

class CommandService final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)

public:
    explicit CommandService(QObject *parent = nullptr);
    bool running() const;

    Q_INVOKABLE void setWorkingDirectory(const QString &path);
    Q_INVOKABLE void runCommand(const QString &command);
    Q_INVOKABLE void stop();

signals:
    void outputReceived(const QString &text);
    void errorReceived(const QString &text);
    void runningChanged();

private:
    QProcess m_process;
    QString m_workingDirectory;
};