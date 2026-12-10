#include "CodeHighlighter.h"

#include <QFileInfo>

CodeHighlighter::CodeHighlighter(QTextDocument *document)
    : QSyntaxHighlighter(document)
{
    m_commentFormat.setForeground(QColor(QStringLiteral("#7f9b7b")));
    m_stringFormat.setForeground(QColor(QStringLiteral("#d9a879")));
}

void CodeHighlighter::setFileName(const QString &fileName)
{
    m_fileName = fileName;
    const QString suffix = QFileInfo(fileName).suffix().toLower();
    if (suffix == QStringLiteral("cs")) m_language = QStringLiteral("csharp");
    else if (suffix == QStringLiteral("cpp") || suffix == QStringLiteral("cc") ||
             suffix == QStringLiteral("c") || suffix == QStringLiteral("h") ||
             suffix == QStringLiteral("hpp")) m_language = QStringLiteral("cpp");
    else if (suffix == QStringLiteral("js") || suffix == QStringLiteral("mjs")) m_language = QStringLiteral("javascript");
    else if (suffix == QStringLiteral("ts") || suffix == QStringLiteral("tsx")) m_language = QStringLiteral("typescript");
    else if (suffix == QStringLiteral("py")) m_language = QStringLiteral("python");
    else if (suffix == QStringLiteral("json")) m_language = QStringLiteral("json");
    else if (suffix == QStringLiteral("qml")) m_language = QStringLiteral("qml");
    else m_language.clear();
    rebuildRules();
    rehighlight();
}

void CodeHighlighter::rebuildRules()
{
    m_rules.clear();
    QTextCharFormat keyword;
    keyword.setForeground(QColor(QStringLiteral("#c7a6ff")));
    keyword.setFontWeight(QFont::DemiBold);
    QTextCharFormat type;
    type.setForeground(QColor(QStringLiteral("#78c6d0")));
    QTextCharFormat number;
    number.setForeground(QColor(QStringLiteral("#b8a1e3")));
    QTextCharFormat function;
    function.setForeground(QColor(QStringLiteral("#e4d28a")));
    auto add = [this](const QString &pattern, const QTextCharFormat &format) {
        m_rules.push_back({QRegularExpression(pattern), format});
    };
    QStringList words;
    if (m_language == QStringLiteral("csharp"))
        words = {QStringLiteral("abstract"),QStringLiteral("async"),QStringLiteral("await"),QStringLiteral("base"),QStringLiteral("bool"),QStringLiteral("break"),QStringLiteral("case"),QStringLiteral("catch"),QStringLiteral("class"),QStringLiteral("const"),QStringLiteral("continue"),QStringLiteral("decimal"),QStringLiteral("default"),QStringLiteral("else"),QStringLiteral("enum"),QStringLiteral("event"),QStringLiteral("false"),QStringLiteral("for"),QStringLiteral("foreach"),QStringLiteral("if"),QStringLiteral("in"),QStringLiteral("int"),QStringLiteral("interface"),QStringLiteral("internal"),QStringLiteral("is"),QStringLiteral("namespace"),QStringLiteral("new"),QStringLiteral("null"),QStringLiteral("object"),QStringLiteral("override"),QStringLiteral("private"),QStringLiteral("protected"),QStringLiteral("public"),QStringLiteral("readonly"),QStringLiteral("return"),QStringLiteral("sealed"),QStringLiteral("static"),QStringLiteral("string"),QStringLiteral("struct"),QStringLiteral("switch"),QStringLiteral("this"),QStringLiteral("throw"),QStringLiteral("true"),QStringLiteral("try"),QStringLiteral("using"),QStringLiteral("var"),QStringLiteral("void"),QStringLiteral("while")};
    else if (m_language == QStringLiteral("python"))
        words = {QStringLiteral("and"),QStringLiteral("as"),QStringLiteral("assert"),QStringLiteral("async"),QStringLiteral("await"),QStringLiteral("break"),QStringLiteral("class"),QStringLiteral("continue"),QStringLiteral("def"),QStringLiteral("del"),QStringLiteral("elif"),QStringLiteral("else"),QStringLiteral("except"),QStringLiteral("False"),QStringLiteral("finally"),QStringLiteral("for"),QStringLiteral("from"),QStringLiteral("global"),QStringLiteral("if"),QStringLiteral("import"),QStringLiteral("in"),QStringLiteral("is"),QStringLiteral("lambda"),QStringLiteral("None"),QStringLiteral("not"),QStringLiteral("or"),QStringLiteral("pass"),QStringLiteral("raise"),QStringLiteral("return"),QStringLiteral("True"),QStringLiteral("try"),QStringLiteral("while"),QStringLiteral("with"),QStringLiteral("yield")};
    else if (m_language == QStringLiteral("json"))
        words = {QStringLiteral("true"),QStringLiteral("false"),QStringLiteral("null")};
    else
        words = {QStringLiteral("async"),QStringLiteral("await"),QStringLiteral("break"),QStringLiteral("case"),QStringLiteral("catch"),QStringLiteral("class"),QStringLiteral("const"),QStringLiteral("continue"),QStringLiteral("default"),QStringLiteral("do"),QStringLiteral("else"),QStringLiteral("export"),QStringLiteral("extends"),QStringLiteral("false"),QStringLiteral("for"),QStringLiteral("function"),QStringLiteral("if"),QStringLiteral("import"),QStringLiteral("let"),QStringLiteral("new"),QStringLiteral("null"),QStringLiteral("private"),QStringLiteral("public"),QStringLiteral("return"),QStringLiteral("static"),QStringLiteral("super"),QStringLiteral("switch"),QStringLiteral("this"),QStringLiteral("throw"),QStringLiteral("true"),QStringLiteral("try"),QStringLiteral("typeof"),QStringLiteral("var"),QStringLiteral("void"),QStringLiteral("while")};
    if (!m_language.isEmpty()) {
        const QStringList escaped = [&words]() { QStringList result; for (const auto &w : words) result << QRegularExpression::escape(w); return result; }();
        add(QStringLiteral("\\b(?:%1)\\b").arg(escaped.join('|')), keyword);
        add(QStringLiteral("\\b[A-Z][A-Za-z0-9_]*\\b"), type);
        add(QStringLiteral("\\b[0-9]+(?:\\.[0-9]+)?\\b"), number);
        add(QStringLiteral("\\b[A-Za-z_][A-Za-z0-9_]*(?=\\s*\\()"), function);
    }
}

void CodeHighlighter::highlightBlock(const QString &text)
{
    for (const Rule &rule : m_rules) {
        auto matches = rule.expression.globalMatch(text);
        while (matches.hasNext()) {
            const auto match = matches.next();
            setFormat(match.capturedStart(), match.capturedLength(), rule.format);
        }
    }
    if (m_language == QStringLiteral("json")) {
        const QRegularExpression keys(QStringLiteral("\"(?:\\\\.|[^\"\\\\])*\"(?=\\s*:)|\"(?:\\\\.|[^\"\\\\])*\""));
        auto matches = keys.globalMatch(text);
        while (matches.hasNext()) { const auto match = matches.next(); setFormat(match.capturedStart(), match.capturedLength(), m_stringFormat); }
    } else {
        const QRegularExpression strings(QStringLiteral("\"(?:\\\\.|[^\"\\\\])*\"|'(?:\\\\.|[^'\\\\])*'"));
        auto matches = strings.globalMatch(text);
        while (matches.hasNext()) { const auto match = matches.next(); setFormat(match.capturedStart(), match.capturedLength(), m_stringFormat); }
        const QString commentPattern = (m_language == QStringLiteral("python"))
            ? QStringLiteral("#.*$") : QStringLiteral("//.*$");
        const QRegularExpression comment(commentPattern);
        auto commentMatch = comment.match(text);
        if (commentMatch.hasMatch()) setFormat(commentMatch.capturedStart(), commentMatch.capturedLength(), m_commentFormat);
    }
}
