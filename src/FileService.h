#pragma once
#include <QObject>
#include <QString>

class FileService final : public QObject
{
    Q_OBJECT
public:
    explicit FileService(QObject *parent = nullptr);
    Q_INVOKABLE QString openTextFile();
    Q_INVOKABLE QString openPath(const QString &path);
    Q_INVOKABLE QString chooseSaveFile(const QString &suggestedName = {});
    Q_INVOKABLE bool saveTextFile(const QString &path, const QString &content);
    Q_INVOKABLE QString chooseFolder();
    Q_INVOKABLE bool createTextFile(const QString &path);
    Q_INVOKABLE bool renamePath(const QString &oldPath, const QString &newPath);
    Q_INVOKABLE bool deleteFile(const QString &path);
};
