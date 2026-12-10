#pragma once

#include <QSyntaxHighlighter>
#include <QTextCharFormat>
#include <QRegularExpression>

class CodeHighlighter final : public QSyntaxHighlighter
{
public:
    explicit CodeHighlighter(QTextDocument *document);
    void setFileName(const QString &fileName);

protected:
    void highlightBlock(const QString &text) override;

private:
    struct Rule { QRegularExpression expression; QTextCharFormat format; };
    QString m_fileName;
    QString m_language;
    QVector<Rule> m_rules;
    QTextCharFormat m_commentFormat;
    QTextCharFormat m_stringFormat;
    void rebuildRules();
};
