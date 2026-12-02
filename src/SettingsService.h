#pragma once
#include <QObject>
#include <QString>

class SettingsService final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString lastWorkspace READ lastWorkspace NOTIFY lastWorkspaceChanged)
    Q_PROPERTY(int editorFontSize READ editorFontSize NOTIFY editorFontSizeChanged)
public:
    explicit SettingsService(QObject *parent = nullptr);
    QString lastWorkspace() const;
    int editorFontSize() const;
    Q_INVOKABLE void setLastWorkspace(const QString &path);
    Q_INVOKABLE void setEditorFontSize(int size);
signals:
    void lastWorkspaceChanged();
    void editorFontSizeChanged();
};
