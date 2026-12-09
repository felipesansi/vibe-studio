#include "FileService.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QInputDialog>
#include <QLineEdit>
#include <QProcess>
#include <QTextStream>
#include <QUrl>

FileService::FileService(QObject *parent) : QObject(parent) {}

QString FileService::openTextFile()
{
    const QString path = QFileDialog::getOpenFileName(
        nullptr, tr("Open file"), QString(),
        tr("Text and source files (*);;All files (*)"));
    if (path.isEmpty()) return {};

    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return {};
    QTextStream stream(&file);
    return path + QChar::Null + stream.readAll();
}

bool FileService::saveTextFile(const QString &path, const QString &content)
{
    if (path.isEmpty()) return false;
    QFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) return false;
    QTextStream stream(&file);
    stream << content;
    return stream.status() == QTextStream::Ok;
}

QString FileService::chooseFolder()
{
    return QFileDialog::getExistingDirectory(nullptr, tr("Open project folder"));
}

QString FileService::createDotnetProject(const QString &templateName)
{
    bool accepted = false;
    const QString projectName = QInputDialog::getText(
        nullptr, tr("New .NET project"), tr("Project name:"),
        QLineEdit::Normal, QString(), &accepted);
    if (!accepted || projectName.trimmed().isEmpty())
        return tr("Project creation cancelled.");

    const QString parent = QFileDialog::getExistingDirectory(
        nullptr, tr("Choose the folder where the project will be created"));
    if (parent.isEmpty())
        return tr("Project creation cancelled.");

    const QString destination = QDir(parent).filePath(projectName.trimmed());
    QStringList arguments{QStringLiteral("new"), templateName,
                          QStringLiteral("--name"), projectName.trimmed(),
                          QStringLiteral("--output"), destination};

    QProcess process;
    process.start(QStringLiteral("dotnet"), arguments);
    if (!process.waitForStarted())
        return tr("Could not start the .NET CLI. Check whether dotnet is installed.");
    if (!process.waitForFinished(-1))
        return tr("The .NET project creation process did not finish.");

    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        return tr("Project creation failed: ") +
               QString::fromUtf8(process.readAllStandardError());
    }

    return tr("Project created successfully: ") + destination;
}

QString FileService::cloneRepository()
{
    bool accepted = false;
    const QString repositoryUrl = QInputDialog::getText(
        nullptr, tr("Clone repository"), tr("Git repository URL:"),
        QLineEdit::Normal, QString(), &accepted).trimmed();
    if (!accepted || repositoryUrl.isEmpty())
        return tr("Clone cancelled.");

    const QString parent = QFileDialog::getExistingDirectory(
        nullptr, tr("Choose the destination folder"));
    if (parent.isEmpty())
        return tr("Clone cancelled.");

    QString repositoryName = QUrl(repositoryUrl).path().section('/', -1);
    if (repositoryName.endsWith(QStringLiteral(".git")))
        repositoryName.chop(4);
    if (repositoryName.isEmpty())
        repositoryName = QStringLiteral("repository");

    QProcess process;
    process.setWorkingDirectory(parent);
    process.start(QStringLiteral("git"),
                  {QStringLiteral("clone"), repositoryUrl});
    if (!process.waitForStarted())
        return tr("Could not start Git. Install Git and try again.");
    if (!process.waitForFinished(-1))
        return tr("The Git clone process did not finish.");

    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0) {
        return tr("Clone failed: ") +
               QString::fromUtf8(process.readAllStandardError());
    }

    return tr("Repository cloned successfully: ") + QDir(parent).filePath(repositoryName);
}
