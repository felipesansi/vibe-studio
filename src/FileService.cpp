#include "FileService.h"
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QSaveFile>
#include <QTextStream>
FileService::FileService(QObject *parent) : QObject(parent) {}
QString FileService::openTextFile()
{
    const QString path = QFileDialog::getOpenFileName(nullptr, tr("Abrir arquivo"),
        QString(), tr("Todos os arquivos (*)"));
    return path.isEmpty() ? QString() : openPath(path);
}
QString FileService::openPath(const QString &path)
{
    const QFileInfo info(path);
    if (!info.exists() || !info.isFile() || info.isSymLink()) return {};
    QFile file(info.absoluteFilePath());
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) return {};
    QTextStream stream(&file);
    return info.absoluteFilePath() + QChar::Null + stream.readAll();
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
    stream << content;
    if (stream.status() != QTextStream::Ok) return false;
    return file.commit();
}
QString FileService::chooseFolder()
{
    return QFileDialog::getExistingDirectory(nullptr, tr("Abrir pasta do projeto"));
}
