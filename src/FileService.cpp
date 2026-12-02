#include "FileService.h"
#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QSaveFile>
#include <QTextStream>

FileService::FileService(QObject *parent) : QObject(parent) {}

QString FileService::openTextFile()
{
    const QString path = QFileDialog::getOpenFileName(nullptr, tr("Abrir arquivo"),
        QString(), tr("Arquivos de texto (*)"));
    return path.isEmpty() ? QString() : openPath(path);
}

QString FileService::openPath(const QString &path)
{
    const QFileInfo info(path);
    if (!info.exists() || !info.isFile() || info.isSymLink() || info.size() > 4 * 1024 * 1024)
        return {};
    QFile file(info.absoluteFilePath());
    if (!file.open(QIODevice::ReadOnly)) return {};
    const QByteArray bytes = file.readAll();
    if (bytes.contains('\0')) return {};
    return info.absoluteFilePath() + QChar::Null + QString::fromUtf8(bytes);
}

QString FileService::chooseSaveFile(const QString &suggestedName)
{
    return QFileDialog::getSaveFileName(nullptr, tr("Salvar arquivo"),
        suggestedName, tr("Todos os arquivos (*)"));
}

bool FileService::saveTextFile(const QString &path, const QString &content)
{
    if (path.isEmpty()) return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) return false;
    QTextStream stream(&file);
    stream.setEncoding(QStringConverter::Utf8);
    stream << content;
    if (stream.status() != QTextStream::Ok) return false;
    return file.commit();
}

QString FileService::chooseFolder()
{
    return QFileDialog::getExistingDirectory(nullptr, tr("Abrir pasta do projeto"));
}

bool FileService::createTextFile(const QString &path)
{
    if (path.trimmed().isEmpty() || QFileInfo::exists(path)) return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) return false;
    return file.commit();
}

bool FileService::renamePath(const QString &oldPath, const QString &newPath)
{
    const QFileInfo source(oldPath);
    if (!source.exists() || source.isSymLink() || newPath.trimmed().isEmpty()
        || QFileInfo::exists(newPath)) return false;
    return QDir().rename(source.absoluteFilePath(), QFileInfo(newPath).absoluteFilePath());
}

bool FileService::deleteFile(const QString &path)
{
    const QFileInfo info(path);
    if (!info.exists() || !info.isFile() || info.isSymLink()) return false;
    return QFile::remove(info.absoluteFilePath());
}
