#pragma once
#include <QAbstractListModel>
#include <QHash>
#include <QList>
#include <QString>
#include <QVariant>

class WorkspaceModel final : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QString rootPath READ rootPath NOTIFY rootPathChanged)
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)
public:
    enum Roles { NameRole = Qt::UserRole + 1, PathRole, IsDirectoryRole, DepthRole };
    explicit WorkspaceModel(QObject *parent = nullptr);
    QString rootPath() const { return m_rootPath; }
    QString filter() const { return m_filter; }
    void setFilter(const QString &filter);
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    Q_INVOKABLE void setRootPath(const QString &path);
    Q_INVOKABLE void refresh();
    Q_INVOKABLE QString pathAt(int row) const;
signals:
    void rootPathChanged();
    void filterChanged();
private:
    struct Entry { QString name; QString path; bool directory; int depth; };
    void scanDirectory(const QString &path, int depth);
    QString m_rootPath;
    QString m_filter;
    QList<Entry> m_entries;
    int m_entryLimit = 4000;
};
