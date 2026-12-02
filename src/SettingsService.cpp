#include "SettingsService.h"
#include <QDir>
#include <QFileInfo>
#include <QSettings>
#include <QtGlobal>

namespace {
QSettings settings()
{
    return QSettings(QSettings::IniFormat, QSettings::UserScope,
                     QStringLiteral("VibeStudio"), QStringLiteral("VibeStudio"));
}
}

SettingsService::SettingsService(QObject *parent) : QObject(parent) {}

QString SettingsService::lastWorkspace() const
{
    const QString path = settings().value(QStringLiteral("workspace/lastPath")).toString();
    return QDir(path).exists() ? QDir(path).absolutePath() : QString();
}

int SettingsService::editorFontSize() const
{
    return qBound(10, settings().value(QStringLiteral("editor/fontSize"), 14).toInt(), 28);
}

void SettingsService::setLastWorkspace(const QString &path)
{
    if (!QFileInfo(path).isDir()) return;
    QSettings store = settings();
    store.setValue(QStringLiteral("workspace/lastPath"), QDir(path).absolutePath());
    store.sync();
    emit lastWorkspaceChanged();
}

void SettingsService::setEditorFontSize(int size)
{
    const int bounded = qBound(10, size, 28);
    QSettings store = settings();
    if (store.value(QStringLiteral("editor/fontSize"), 14).toInt() == bounded) return;
    store.setValue(QStringLiteral("editor/fontSize"), bounded);
    store.sync();
    emit editorFontSizeChanged();
}
