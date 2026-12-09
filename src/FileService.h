#pragma once

#include <QObject>
#include <QString>

class FileService final : public QObject
{
    Q_OBJECT
public:
    explicit FileService(QObject *parent = nullptr);

    Q_INVOKABLE QString openTextFile();
    Q_INVOKABLE bool saveTextFile(const QString &path, const QString &content);
    Q_INVOKABLE QString chooseFolder();
    Q_INVOKABLE QString createDotnetProject(const QString &templateName);
    Q_INVOKABLE QString cloneRepository();
};
