#include "WorkspaceModel.h"

#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QSet>
#include <algorithm>

namespace {
const QSet<QString> ignoredDirectories = {
    ".git", ".vs", ".idea", ".vscode", "build", "cmake-build-debug",
    "cmake-build-release", "bin", "obj", "node_modules", ".venv",
    "venv", "__pycache__", "target", "dist"
};
}

WorkspaceModel::WorkspaceModel(QObject *parent) : QAbstractListModel(parent) {}

int WorkspaceModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_entries.size();
}

QVariant WorkspaceModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size())
        return {};
    const Entry &entry = m_entries.at(index.row());
    switch (role) {
    case NameRole: return entry.name;
    case PathRole: return entry.path;
    case IsDirectoryRole: return entry.directory;
    case DepthRole: return entry.depth;
    default: return {};
    }
}

QHash<int, QByteArray> WorkspaceModel::roleNames() const
{
    return {{NameRole, "name"}, {PathRole, "path"},
            {IsDirectoryRole, "isDirectory"}, {DepthRole, "depth"}};
}

void WorkspaceModel::setRootPath(const QString &path)
{
    const QFileInfo info(path);
    if (!info.exists() || !info.isDir())
        return;
    const QString canonical = info.canonicalFilePath();
    if (canonical.isEmpty())
        return;
    if (m_rootPath == canonical) {
        refresh();
        return;
    }
    m_rootPath = canonical;
    emit rootPathChanged();
    refresh();
}

void WorkspaceModel::refresh()
{
    beginResetModel();
    m_entries.clear();
    if (!m_rootPath.isEmpty())
        scanDirectory(m_rootPath, 0);
    endResetModel();
}

void WorkspaceModel::scanDirectory(const QString &path, int depth)
{
    if (depth > 4 || m_entries.size() >= m_entryLimit)
        return;

    QDir dir(path);
    const QFileInfoList items = dir.entryInfoList(
        QDir::AllEntries | QDir::NoDotAndDotDot | QDir::Hidden,
        QDir::DirsFirst | QDir::Name | QDir::IgnoreCase);

    for (const QFileInfo &item : items) {
        if (m_entries.size() >= m_entryLimit)
            break;
        if (item.isSymLink())
            continue;
        const bool isDirectory = item.isDir();
        if (isDirectory && ignoredDirectories.contains(item.fileName()))
            continue;
        m_entries.append({item.fileName(), item.absoluteFilePath(), isDirectory, depth});
        if (isDirectory)
            scanDirectory(item.absoluteFilePath(), depth + 1);
    }
}

QString WorkspaceModel::pathAt(int row) const
{
    return row >= 0 && row < m_entries.size() ? m_entries.at(row).path : QString();
}