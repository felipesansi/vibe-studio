#include "CommandService.h"

#include <QDir>

CommandService::CommandService(QObject *parent) : QObject(parent)
{
    m_process.setProcessChannelMode(QProcess::SeparateChannels);
    connect(&m_process, &QProcess::readyReadStandardOutput, this, [this] {
        emit outputReceived(QString::fromLocal8Bit(m_process.readAllStandardOutput()));
    });
    connect(&m_process, &QProcess::readyReadStandardError, this, [this] {
        emit errorReceived(QString::fromLocal8Bit(m_process.readAllStandardError()));
    });
    connect(&m_process, &QProcess::stateChanged, this, [this] {
        emit runningChanged();
    });
    connect(&m_process, &QProcess::finished, this, [this](int code, QProcess::ExitStatus status) {
        emit outputReceived(QString("\\n[processo finalizado: código %1, %2]\\n")
            .arg(code).arg(status == QProcess::NormalExit ? "normal" : "anormal"));
        emit runningChanged();
    });
    connect(&m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
        emit errorReceived(m_process.errorString() + "\\n");
    });
}

bool CommandService::running() const
{
    return m_process.state() != QProcess::NotRunning;
}

void CommandService::setWorkingDirectory(const QString &path)
{
    if (QDir(path).exists())
        m_workingDirectory = QDir(path).absolutePath();
}

void CommandService::runCommand(const QString &command)
{
    const QString trimmed = command.trimmed();
    if (trimmed.isEmpty() || running())
        return;
    m_process.setWorkingDirectory(m_workingDirectory.isEmpty()
        ? QDir::homePath() : m_workingDirectory);
    emit outputReceived(QString("$ %1\\n").arg(trimmed));
    m_process.start("/bin/bash", {"-lc", trimmed});
}

void CommandService::stop()
{
    if (!running())
        return;
    m_process.terminate();
    if (!m_process.waitForFinished(1500)) {
        m_process.kill();
        m_process.waitForFinished(1000);
    }
}