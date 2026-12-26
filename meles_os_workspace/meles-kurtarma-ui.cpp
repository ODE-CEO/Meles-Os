// ==============================================================================
// MELES AYARLAR VE KURTARMA MENÜSÜ - GÖRSEL ARAYÜZ (C++ / Qt5 Widgets)
// Mor temalı, tam ekran, fareyle kullanılabilir kurtarma menüsü ve BSOD ekranı.
// Python kullanmaz; Qt5 Widgets kütüphanesiyle derlenmiş yerel ikilidir.
// ==============================================================================
#include <QApplication>
#include <QAbstractItemView>
#include <QCheckBox>
#include <QCloseEvent>
#include <QColor>
#include <QComboBox>
#include <QCursor>
#include <QDateTime>
#include <QDialog>
#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QFont>
#include <QFrame>
#include <QGridLayout>
#include <QHBoxLayout>
#include <QHeaderView>
#include <QIcon>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QKeyEvent>
#include <QMouseEvent>
#include <QLabel>
#include <QLayoutItem>
#include <QLineEdit>
#include <QLinearGradient>
#include <QListWidget>
#include <QMainWindow>
#include <QMap>
#include <QPainter>
#include <QPalette>
#include <QPen>
#include <QPair>
#include <QPixmap>
#include <QPlainTextEdit>
#include <QProcess>
#include <QProcessEnvironment>
#include <QPushButton>
#include <QResizeEvent>
#include <QScrollArea>
#include <QScrollBar>
#include <QSizePolicy>
#include <QSpinBox>
#include <QStackedWidget>
#include <QStandardPaths>
#include <QTableWidget>
#include <QTextCharFormat>
#include <QTextCodec>
#include <QTextCursor>
#include <QTextDecoder>
#include <QTimer>
#include <QVBoxLayout>
#include <QWidget>
#include <algorithm>
#include <functional>

// ------------------------------------------------------------------------------
// GLOBAL DURUM VE SABİTLER
// ------------------------------------------------------------------------------
static QString g_islem;
static QString g_sonuc;
static const char *kHataRaporu = "/run/meles-kurtarma-hata.txt";
static const char *kMenuAdi = "Meles Ayarlar ve Kurtarma Menüsü";
static const char *kDefaultMsg =
    "Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz.";

static const char *kStyle = R"QSS(
QWidget {
    color: #f1e8ff;
    font-family: "DejaVu Sans", "Noto Sans", sans-serif;
    font-size: 14px;
}
QMainWindow, QWidget#root {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
        stop:0 #140a26, stop:0.45 #241041, stop:1 #3a1565);
}
QLabel { background: transparent; }
QLabel#brandSmall { color: #c9b0f5; font-size: 12px; font-weight: 700; }
QLabel#brandTitle { color: #ffffff; font-size: 24px; font-weight: 700; }
QLabel#homeTitle { color: #ffffff; font-size: 28px; font-weight: 700; }
QLabel#homeSubtitle { color: #cbb7ec; font-size: 15px; }
QLabel#pageTitle { color: #ffffff; font-size: 23px; font-weight: 700; }
QLabel#pageSubtitle { color: #c4b0e6; font-size: 14px; }
QLabel#fieldLabel { color: #e9dcff; font-size: 13px; font-weight: 600; }
QLabel#hintLabel { color: #a995c9; font-size: 12px; }
QLabel#statusPill {
    background: rgba(255,255,255,0.08);
    border: 1px solid rgba(200,160,255,0.25);
    border-radius: 14px;
    padding: 6px 14px;
    color: #ddc9ff;
    font-size: 12px;
    font-weight: 600;
}
QLabel#footerHint { color: #a48cc8; font-size: 12px; }
QLabel#errorTitle { color: #ffd7e8; font-size: 15px; font-weight: 700; }
QLabel#errorMessage { color: #ffffff; font-size: 17px; font-weight: 700; }
QLabel#errorSub { color: #f0c6dd; font-size: 12px; }
QLabel#errorIcon {
    background: #e5484d;
    border-radius: 20px;
    color: #ffffff;
    font-size: 22px;
    font-weight: 800;
}
QFrame#errorBanner {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
        stop:0 rgba(150,35,85,0.78), stop:1 rgba(92,32,120,0.72));
    border: 1px solid #e07bb0;
    border-radius: 16px;
}
QFrame#panel {
    background: rgba(255,255,255,0.045);
    border: 1px solid rgba(190,150,255,0.16);
    border-radius: 14px;
}
QPushButton#card {
    text-align: left;
    background: rgba(255,255,255,0.065);
    border: 1px solid rgba(196,157,255,0.22);
    border-radius: 18px;
    padding: 0;
}
QPushButton#card:hover {
    background: rgba(155,102,255,0.26);
    border: 2px solid #c9a2ff;
}
QPushButton#card:pressed { background: rgba(120,72,220,0.38); }
QPushButton#card:focus { border: 2px solid #f1dcff; }
QPushButton#card:disabled {
    background: rgba(255,255,255,0.03);
    border: 1px solid rgba(255,255,255,0.08);
}
QLabel#cardTitle { color: #ffffff; font-size: 17px; font-weight: 700; }
QLabel#cardDesc { color: #c8b6e6; font-size: 12px; }
QPushButton {
    border-radius: 10px;
    padding: 10px 18px;
    font-size: 13px;
    font-weight: 600;
    min-height: 18px;
}
QPushButton#primaryBtn {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
        stop:0 #7b3fe4, stop:1 #9a5cff);
    color: #ffffff;
    border: 1px solid #b58cff;
}
QPushButton#primaryBtn:hover {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
        stop:0 #8f52f0, stop:1 #ad74ff);
    border-color: #d8bcff;
}
QPushButton#primaryBtn:pressed { background: #6a32c8; }
QPushButton#secondaryBtn {
    background: rgba(255,255,255,0.07);
    color: #eadfff;
    border: 1px solid rgba(196,157,255,0.3);
}
QPushButton#secondaryBtn:hover {
    background: rgba(160,110,255,0.24);
    border-color: #c9a2ff;
}
QPushButton#dangerBtn {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
        stop:0 #b53a63, stop:1 #d24c7c);
    color: #ffffff;
    border: 1px solid #f08db3;
}
QPushButton#dangerBtn:hover {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
        stop:0 #c94b76, stop:1 #e4628f);
}
QPushButton#backBtn {
    background: rgba(255,255,255,0.06);
    color: #e6d6ff;
    border: 1px solid rgba(196,157,255,0.25);
    padding: 8px 14px;
}
QPushButton#backBtn:hover {
    background: rgba(160,110,255,0.22);
    border-color: #c9a2ff;
}
QPushButton:disabled,
QPushButton#primaryBtn:disabled,
QPushButton#secondaryBtn:disabled,
QPushButton#dangerBtn:disabled,
QPushButton#backBtn:disabled {
    background: rgba(255,255,255,0.04);
    color: #7f6f99;
    border: 1px solid rgba(255,255,255,0.07);
}
QLineEdit, QSpinBox, QComboBox, QListWidget, QTableWidget {
    background: rgba(10,4,20,0.55);
    color: #f4ecff;
    border: 1px solid rgba(170,130,235,0.38);
    border-radius: 9px;
    padding: 7px 10px;
    selection-background-color: #7d48db;
    selection-color: #ffffff;
}
QLineEdit:focus, QSpinBox:focus, QComboBox:focus {
    border: 1px solid #c9a2ff;
    background: rgba(20,10,36,0.8);
}
QLineEdit:disabled, QSpinBox:disabled, QComboBox:disabled {
    color: #82729c;
    background: rgba(10,4,20,0.3);
}
QComboBox QAbstractItemView {
    background: #251243;
    color: #f1e8ff;
    border: 1px solid #8c63d4;
    selection-background-color: #6f3fc4;
    outline: 0;
}
QCheckBox {
    spacing: 10px;
    color: #f1e8ff;
    padding: 5px 2px;
    font-size: 14px;
}
QCheckBox::indicator {
    width: 19px;
    height: 19px;
    border-radius: 5px;
    border: 2px solid #9a7dd0;
    background: rgba(10,4,20,0.55);
}
QCheckBox::indicator:hover { border-color: #d0b2ff; }
QCheckBox::indicator:checked {
    background: #9a5cff;
    border-color: #e3ceff;
}
QCheckBox:disabled { color: #7f6f99; }
QPlainTextEdit#console {
    background: #0b0616;
    color: #eadfff;
    border: 1px solid rgba(160,120,230,0.28);
    border-radius: 12px;
    padding: 12px;
}
QScrollArea, QScrollArea > QWidget > QWidget { background: transparent; }
QScrollArea#pageScroll { background: transparent; border: none; }
QWidget#pageContent { background: transparent; }
QScrollBar:vertical {
    background: transparent;
    width: 10px;
    margin: 2px;
}
QScrollBar::handle:vertical {
    background: rgba(180,140,250,0.35);
    border-radius: 5px;
    min-height: 30px;
}
QScrollBar::handle:vertical:hover { background: rgba(190,150,255,0.55); }
QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
QScrollBar:horizontal {
    background: transparent;
    height: 10px;
    margin: 2px;
}
QScrollBar::handle:horizontal {
    background: rgba(180,140,250,0.35);
    border-radius: 5px;
    min-width: 30px;
}
QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal { width: 0; }
QListWidget { padding: 4px; }
QListWidget::item { padding: 6px 8px; border-radius: 6px; }
QListWidget::item:selected { background: rgba(150,96,240,0.5); }
QTableWidget {
    gridline-color: rgba(160,130,220,0.15);
    alternate-background-color: #1a0d32;
}
QTableWidget::item { padding: 7px 8px; }
QHeaderView::section {
    background: #2a1449;
    color: #d9c7f7;
    border: none;
    border-bottom: 1px solid rgba(190,150,255,0.25);
    padding: 8px;
    font-weight: 600;
}
QTableCornerButton::section { background: #2a1449; border: none; }
QDialog { background: transparent; }
QFrame#dialogBox {
    background: #24123f;
    border: 1px solid #9b6ee0;
    border-radius: 16px;
}
QLabel#dialogTitle { color: #ffffff; font-size: 18px; font-weight: 700; }
QLabel#dialogText { color: #e2d4f7; font-size: 14px; }
QWidget#bsodPage {
    background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
        stop:0 #1a0a4a, stop:0.42 #22106a, stop:0.72 #141f86, stop:1 #0b2f9c);
}
QLabel#bsodTitle { color: #ffffff; font-size: 34px; font-weight: 600; }
QLabel#bsodMessage { color: #f2f6ff; font-size: 20px; font-weight: 500; }
QLabel#bsodDetailTitle { color: #b9d4ff; font-size: 13px; font-weight: 700; letter-spacing: 1px; }
QLabel#bsodDetail { color: #e8f1ff; font-size: 15px; }
QLabel#bsodCode { color: #ffffff; font-size: 16px; font-weight: 700; }
QLabel#bsodInfo { color: #c7dcff; font-size: 14px; }
QLabel#bsodCount { color: #ffffff; font-size: 15px; font-weight: 600; }
QFrame#bsodBox {
    background: rgba(8,18,72,0.55);
    border: 1px solid rgba(160,200,255,0.45);
    border-radius: 16px;
}
QPushButton#bsodBtn {
    background: #ffffff;
    color: #10246e;
    border: 2px solid #ffffff;
    font-size: 16px;
    font-weight: 700;
    padding: 14px 26px;
    border-radius: 12px;
}
QPushButton#bsodBtn:hover { background: #dce9ff; border-color: #dce9ff; }
QPushButton#bsodBtn:focus { border: 2px solid #9cc7ff; }
)QSS";

// ------------------------------------------------------------------------------
// YARDIMCILAR
// ------------------------------------------------------------------------------
static QString shellQuote(const QString &value)
{
    QString out = "'";
    for (const QChar &ch : value) {
        if (ch == '\'') out += "'\\''";
        else out += ch;
    }
    out += "'";
    return out;
}

static QMap<QString, QString> parseKv(const QString &text)
{
    QMap<QString, QString> out;
    const QStringList lines = text.split('\n');
    for (const QString &line : lines) {
        int idx = line.indexOf('=');
        if (idx > 0) {
            out[line.left(idx).trimmed()] = line.mid(idx + 1);
        }
    }
    return out;
}

static QString runSync(const QStringList &args, int timeoutMs = 25000,
                       int *codeOut = nullptr)
{
    QProcess proc;
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("LC_ALL", "C.UTF-8");
    proc.setProcessEnvironment(env);
    proc.setProcessChannelMode(QProcess::MergedChannels);
    proc.start(g_islem, args);
    if (!proc.waitForStarted(3000)) {
        if (codeOut) *codeOut = 127;
        return QString::fromUtf8("İşlem başlatılamadı: ") + g_islem;
    }
    int code = 0;
    if (!proc.waitForFinished(timeoutMs)) {
        proc.kill();
        proc.waitForFinished(1500);
        code = 124;
        if (codeOut) *codeOut = code;
        return QString::fromUtf8("İşlem zaman aşımına uğradı.");
    }
    code = proc.exitCode();
    if (codeOut) *codeOut = code;
    return QString::fromUtf8(proc.readAllStandardOutput());
}

static QMap<QString, QString> readAyar()
{
    int rc = 0;
    QString out = runSync(QStringList() << "ayar-oku", 15000, &rc);
    if (rc != 0) return QMap<QString, QString>();
    return parseKv(out);
}

static QString humanSize(const QString &value)
{
    bool ok = false;
    double num = value.toDouble(&ok);
    if (!ok || num < 0) return "-";
    const char *units[] = {"B", "KiB", "MiB", "GiB", "TiB", "PiB"};
    int idx = 0;
    while (num >= 1024.0 && idx < 5) {
        num /= 1024.0;
        idx++;
    }
    if (idx == 0) return QString("%1 B").arg((qint64)num);
    return QString("%1 %2").arg(num, 0, 'f', 1).arg(units[idx]);
}

static QString findBootReport()
{
    QStringList candidates;
    QByteArray envPath = qgetenv("MELES_KURTARMA_HATA_RAPORU");
    if (!envPath.isEmpty()) candidates << QString::fromUtf8(envPath);
    candidates << QString::fromUtf8(kHataRaporu);
    QDir logDir("/var/log");
    if (logDir.exists()) {
        QFileInfoList infos = logDir.entryInfoList(
            QStringList() << "meles-kurtarma-hata-*.txt",
            QDir::Files, QDir::Time);
        for (const QFileInfo &info : infos) candidates << info.absoluteFilePath();
    }
    for (const QString &path : candidates) {
        QFileInfo info(path);
        if (info.isFile() && info.size() > 0) return path;
    }
    return QString();
}

static QPixmap findLogoPixmap(int size)
{
    const char *paths[] = {"/usr/share/icons/meleslogo.png",
                           "/usr/share/icons/meleslogo.svg"};
    for (const char *p : paths) {
        if (QFileInfo::exists(p)) {
            QPixmap pm(p);
            if (!pm.isNull()) {
                return pm.scaled(size, size, Qt::KeepAspectRatio,
                                 Qt::SmoothTransformation);
            }
        }
    }
    return QPixmap();
}

static QPushButton *makeBtn(const QString &text,
                            const QString &obj = "primaryBtn")
{
    QPushButton *btn = new QPushButton(text);
    btn->setObjectName(obj);
    btn->setCursor(Qt::PointingHandCursor);
    return btn;
}

static QLabel *hintLabel(const QString &text)
{
    QLabel *lbl = new QLabel(text);
    lbl->setObjectName("hintLabel");
    lbl->setWordWrap(true);
    return lbl;
}

static QLabel *fieldLabel(const QString &text)
{
    QLabel *lbl = new QLabel(text);
    lbl->setObjectName("fieldLabel");
    return lbl;
}

static QWidget *fieldBox(const QString &labelText, QWidget *widget,
                         const QString &hint = QString())
{
    QWidget *holder = new QWidget();
    QVBoxLayout *lay = new QVBoxLayout(holder);
    lay->setContentsMargins(0, 0, 0, 0);
    lay->setSpacing(5);
    lay->addWidget(fieldLabel(labelText));
    lay->addWidget(widget);
    if (!hint.isEmpty()) lay->addWidget(hintLabel(hint));
    return holder;
}

// ------------------------------------------------------------------------------
// DİYALOGLAR
// ------------------------------------------------------------------------------
class MesajDialog : public QDialog {
public:
    MesajDialog(QWidget *parent, const QString &title, const QString &message,
                const QString &okText = QString::fromUtf8("Tamam"),
                const QString &cancelText = QString(), bool danger = false)
        : QDialog(parent)
    {
        setWindowFlags(Qt::Dialog | Qt::FramelessWindowHint);
        setAttribute(Qt::WA_TranslucentBackground, true);
        setModal(true);
        QVBoxLayout *outer = new QVBoxLayout(this);
        outer->setContentsMargins(24, 24, 24, 24);
        QFrame *box = new QFrame(this);
        box->setObjectName("dialogBox");
        box->setFixedWidth(560);
        outer->addWidget(box);
        QVBoxLayout *lay = new QVBoxLayout(box);
        lay->setContentsMargins(28, 24, 28, 22);
        lay->setSpacing(14);
        QLabel *tl = new QLabel(title, box);
        tl->setObjectName("dialogTitle");
        tl->setWordWrap(true);
        lay->addWidget(tl);
        QLabel *ml = new QLabel(message, box);
        ml->setObjectName("dialogText");
        ml->setWordWrap(true);
        ml->setTextInteractionFlags(Qt::TextSelectableByMouse);
        lay->addWidget(ml);
        QHBoxLayout *row = new QHBoxLayout();
        row->setSpacing(10);
        row->addStretch(1);
        if (!cancelText.isEmpty()) {
            QPushButton *cb = new QPushButton(cancelText, box);
            cb->setObjectName("secondaryBtn");
            cb->setAutoDefault(false);
            cb->setCursor(Qt::PointingHandCursor);
            connect(cb, &QPushButton::clicked, this, [this](bool) {
                reject();
            });
            row->addWidget(cb);
        }
        QPushButton *ob = new QPushButton(okText, box);
        ob->setObjectName(danger ? "dangerBtn" : "primaryBtn");
        ob->setDefault(true);
        ob->setCursor(Qt::PointingHandCursor);
        connect(ob, &QPushButton::clicked, this, [this](bool) {
            accept();
        });
        row->addWidget(ob);
        lay->addLayout(row);
        adjustSize();
        if (parent) {
            QWidget *pw = parent->window();
            QRect pg = pw->geometry();
            move(pg.x() + (pg.width() - width()) / 2,
                 pg.y() + (pg.height() - height()) / 2);
        }
    }

    static bool onay(QWidget *parent, const QString &title,
                     const QString &message,
                     const QString &okText = QString::fromUtf8("Evet, Devam Et"),
                     const QString &cancelText = QString::fromUtf8("Vazgeç"),
                     bool danger = false)
    {
        MesajDialog dlg(parent, title, message, okText, cancelText, danger);
        return dlg.exec() == QDialog::Accepted;
    }

    static void bilgi(QWidget *parent, const QString &title,
                      const QString &message,
                      const QString &okText = QString::fromUtf8("Tamam"))
    {
        MesajDialog dlg(parent, title, message, okText, QString(), false);
        dlg.exec();
    }
};

// ------------------------------------------------------------------------------
// GÖRSEL BİLEŞENLER
// ------------------------------------------------------------------------------
class IconBadge : public QWidget {
public:
    IconBadge(const QString &iconName, const QString &letter,
              const QColor &color, int size = 50, QWidget *parent = nullptr)
        : QWidget(parent), m_iconName(iconName), m_letter(letter),
          m_color(color), m_size(size)
    {
        setFixedSize(size, size);
        setAttribute(Qt::WA_TransparentForMouseEvents, true);
    }

protected:
    void paintEvent(QPaintEvent *) override
    {
        QPainter painter(this);
        painter.setRenderHint(QPainter::Antialiasing, true);
        QRectF rect(1, 1, m_size - 2, m_size - 2);
        QLinearGradient grad(0, 0, m_size, m_size);
        grad.setColorAt(0.0, m_color.lighter(135));
        grad.setColorAt(1.0, m_color.darker(125));
        painter.setBrush(QBrush(grad));
        painter.setPen(QPen(QColor(255, 255, 255, 55), 1.2));
        const qreal radius = m_size * 0.28;
        painter.drawRoundedRect(rect, radius, radius);
        QIcon icon = QIcon::fromTheme(m_iconName);
        if (!icon.isNull()) {
            QPixmap pm = icon.pixmap((int)(m_size * 0.56), (int)(m_size * 0.56));
            if (!pm.isNull()) {
                painter.drawPixmap((m_size - pm.width()) / 2,
                                   (m_size - pm.height()) / 2, pm);
                return;
            }
        }
        QFont font("DejaVu Sans");
        font.setBold(true);
        font.setPixelSize((int)(m_size * 0.42));
        painter.setFont(font);
        painter.setPen(QColor("#ffffff"));
        painter.drawText(QRectF(0, 0, m_size, m_size), Qt::AlignCenter,
                         m_letter);
    }

private:
    QString m_iconName;
    QString m_letter;
    QColor m_color;
    int m_size;
};

class CardButton : public QPushButton {
public:
    CardButton(const QString &title, const QString &desc,
               const QString &iconName, const QString &letter,
               const QColor &color, QWidget *parent = nullptr)
        : QPushButton(parent)
    {
        setObjectName("card");
        setCursor(Qt::PointingHandCursor);
        setMinimumHeight(172);
        setMinimumWidth(210);
        setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
        QVBoxLayout *lay = new QVBoxLayout(this);
        lay->setContentsMargins(22, 20, 22, 20);
        lay->setSpacing(6);
        IconBadge *badge = new IconBadge(iconName, letter, color, 50, this);
        QLabel *tl = new QLabel(title, this);
        tl->setObjectName("cardTitle");
        QLabel *dl = new QLabel(desc, this);
        dl->setObjectName("cardDesc");
        dl->setWordWrap(true);
        badge->setAttribute(Qt::WA_TransparentForMouseEvents, true);
        tl->setAttribute(Qt::WA_TransparentForMouseEvents, true);
        dl->setAttribute(Qt::WA_TransparentForMouseEvents, true);
        lay->addWidget(badge, 0, Qt::AlignLeft);
        lay->addSpacing(6);
        lay->addWidget(tl);
        lay->addWidget(dl);
        lay->addStretch(1);
    }
};

class OutputBox : public QPlainTextEdit {
public:
    explicit OutputBox(int minHeight = 220, QWidget *parent = nullptr)
        : QPlainTextEdit(parent), m_endsNl(true)
    {
        setObjectName("console");
        setReadOnly(true);
        setMinimumHeight(minHeight);
        setMaximumBlockCount(6000);
        setLineWrapMode(QPlainTextEdit::NoWrap);
        QFont font("DejaVu Sans Mono");
        font.setStyleHint(QFont::Monospace);
        font.setPointSize(10);
        setFont(font);
        setPlaceholderText(QString::fromUtf8("İşlem çıktısı burada görünecek..."));
    }

    void appendText(const QString &text)
    {
        insertFormatted(text, QColor("#eadfff"), false);
    }

    void appendLine(const QString &text = QString(),
                    const QColor &color = QColor("#eadfff"),
                    bool bold = false)
    {
        QString prefix = m_endsNl ? QString() : QString("\n");
        insertFormatted(prefix + text + "\n", color, bold);
    }

    void clearOutput()
    {
        clear();
        m_endsNl = true;
    }

private:
    void insertFormatted(const QString &text, const QColor &color, bool bold)
    {
        if (text.isEmpty()) return;
        QTextCursor cur = textCursor();
        cur.movePosition(QTextCursor::End);
        QTextCharFormat fmt;
        fmt.setForeground(color);
        if (bold) fmt.setFontWeight(QFont::Bold);
        cur.insertText(text, fmt);
        setTextCursor(cur);
        ensureCursorVisible();
        m_endsNl = text.endsWith('\n');
    }

    bool m_endsNl;
};

// ------------------------------------------------------------------------------
// ÇIKTI RENKLENDİRME
// [KRİTİK]/[HATA] kırmızı, [UYARI] turuncu, [BİLGİ] beyaz düz,
// [TAMAM] yeşil; diğer satırlar varsayılan açık renkte gösterilir.
// ------------------------------------------------------------------------------
static void appendColoredOutput(OutputBox *box, const QString &rawLine)
{
    if (!box) return;
    QString line = rawLine;
    if (line.endsWith('\r')) line.chop(1);
    QColor color("#eadfff");
    bool bold = false;
    if (line.contains(QString::fromUtf8("[KRİTİK]")) ||
        line.contains("[KRİTİK]") || line.contains("[HATA]")) {
        color = QColor("#ff5c6c");
        bold = true;
    } else if (line.contains(QString::fromUtf8("[UYARI]")) ||
               line.contains("[UYARI]")) {
        color = QColor("#ffb454");
        bold = true;
    } else if (line.contains(QString::fromUtf8("[BİLGİ]")) ||
               line.contains("[BILGI]") || line.contains("[BİLGİ]")) {
        color = QColor("#ffffff");
        bold = false;
    } else if (line.contains(QString::fromUtf8("[TAMAM]")) ||
               line.contains("[TAMAM]")) {
        color = QColor("#7ee787");
        bold = true;
    }
    box->appendLine(line, color, bold);
}

// ------------------------------------------------------------------------------
// İLERİ BİLDİRİMLER
// ------------------------------------------------------------------------------
class MainWindow;
class BsodPage;

// ------------------------------------------------------------------------------
// SAYFA TABANI
// ------------------------------------------------------------------------------
class SubPage : public QWidget {
public:
    SubPage(QWidget *parent, MainWindow *win, const QString &title,
            const QString &subtitle, const std::function<void()> &backCb)
        : QWidget(parent), m_win(win), m_busy(false)
    {
        QVBoxLayout *root = new QVBoxLayout(this);
        root->setContentsMargins(0, 0, 0, 0);
        root->setSpacing(10);
        QHBoxLayout *hdr = new QHBoxLayout();
        hdr->setSpacing(16);
        m_backBtn = new QPushButton(QString::fromUtf8("←  Ana Menü"));
        m_backBtn->setObjectName("backBtn");
        m_backBtn->setCursor(Qt::PointingHandCursor);
        connect(m_backBtn, &QPushButton::clicked, this,
                [backCb](bool) { if (backCb) backCb(); });
        hdr->addWidget(m_backBtn, 0, Qt::AlignVCenter);
        QVBoxLayout *titles = new QVBoxLayout();
        titles->setSpacing(2);
        QLabel *t = new QLabel(title);
        t->setObjectName("pageTitle");
        QLabel *s = new QLabel(subtitle);
        s->setObjectName("pageSubtitle");
        s->setWordWrap(true);
        titles->addWidget(t);
        titles->addWidget(s);
        hdr->addLayout(titles, 1);
        root->addLayout(hdr);
        m_scroll = new QScrollArea();
        m_scroll->setObjectName("pageScroll");
        m_scroll->setWidgetResizable(true);
        m_scroll->setFrameShape(QFrame::NoFrame);
        m_content = new QWidget();
        m_content->setObjectName("pageContent");
        m_body = new QVBoxLayout(m_content);
        m_body->setContentsMargins(2, 4, 2, 10);
        m_body->setSpacing(10);
        m_scroll->setWidget(m_content);
        root->addWidget(m_scroll, 1);
    }

    virtual void onShow() {}
    virtual void updateStates() {}
    virtual void setBusy(bool busy);

    bool isBusy() const { return m_busy; }
    bool blocked() const;
    void runOrWarn(OutputBox *console, const QStringList &args,
                   std::function<void(int, const QString &)> cb = nullptr);

    // Alt sınıfların kullandığı yardımcılar
    void addWidget(QWidget *w, int stretch = 0) { m_body->addWidget(w, stretch); }
    void addLayout(QLayout *l, int stretch = 0) { m_body->addLayout(l, stretch); }
    OutputBox *makeConsole(int minHeight = 230, int stretch = 1);
    QFrame *makePanel(QVBoxLayout *&lay);
    void scrollTop();
    void showErrorBox(const QString &title, int code, const QString &message,
                      const QString &fallback);

    MainWindow *m_win;
    bool m_busy;
    QPushButton *m_backBtn;
    QScrollArea *m_scroll;
    QWidget *m_content;
    QVBoxLayout *m_body;
};

// ------------------------------------------------------------------------------
// ANA PENCERE BİLDİRİMİ
// ------------------------------------------------------------------------------
class HomePage;
class RepairPage;
class BackupPage;
class DisksPage;
class DiagnosticsPage;
class GrubPage;
class SettingsPage;

class MainWindow : public QMainWindow {
public:
    explicit MainWindow(bool hataMod, bool bsodMod = false);

    bool busy() const { return m_busy; }
    bool hataMod() const { return m_hataMod; }
    bool bsodMod() const { return m_bsodMod; }
    QString hataMesaj() const { return m_hataMesaj; }
    QString bsodMesaj() const { return m_bsodMesaj; }
    QString bsodKod() const { return m_bsodKod; }
    QString bsodDetay() const { return m_bsodDetay; }
    QMap<QString, QString> ayar() const { return m_ayar; }

    void showHome();
    void leaveBsod();
    void openPage(const QString &key);
    void openTerminal();
    void openBootReport();
    bool runProcess(OutputBox *console, const QStringList &args,
                    std::function<void(int, const QString &)> cb = nullptr);
    void doReboot(bool skipConfirm = false);

protected:
    void closeEvent(QCloseEvent *event) override;
    void keyPressEvent(QKeyEvent *event) override;

private:
    QHBoxLayout *createHeader();
    QHBoxLayout *createFooter();
    void updateClock();
    void writeResult(const QString &value);
    void detachedBackend(const QString &command);
    void quitUi();
    void setBusy(bool busy);
    void finishProcess(int code, const QString &message);
    void onChunk(QProcess *proc);
    void actionText();
    void actionNormal();
    void actionReboot();
    void actionPower();
    bool m_busy;
    bool m_hataMod;
    bool m_bsodMod;
    QString m_hataMesaj;
    QString m_bsodMesaj;
    QString m_bsodKod;
    QString m_bsodDetay;
    QMap<QString, QString> m_ayar;
    QWidget *m_headerWidget;
    QWidget *m_footerWidget;
    QStackedWidget *m_stack;
    BsodPage *m_bsod;
    HomePage *m_home;
    RepairPage *m_repair;
    BackupPage *m_backup;
    DisksPage *m_disks;
    DiagnosticsPage *m_diagnostics;
    GrubPage *m_grub;
    SettingsPage *m_settings;
    QMap<QString, SubPage *> m_pages;
    QList<CardButton *> m_homeCards;
    QPushButton *m_reportBtn;
    QList<QPushButton *> m_footerButtons;
    QPushButton *m_btnMetin;
    QPushButton *m_btnNormal;
    QPushButton *m_btnReboot;
    QPushButton *m_btnPower;
    QLabel *m_clockLbl;
    QString m_currentKey;
    QProcess *m_activeProc;
    QProcess *m_terminalProc;
    OutputBox *m_activeConsole;
    std::function<void(int, const QString &)> m_activeCb;
    QTextDecoder *m_decoder;
    QString m_outBuf;
};

// ------------------------------------------------------------------------------
// SİSTEM ONARIMI SAYFASI
// ------------------------------------------------------------------------------
class RepairPage : public SubPage {
public:
    explicit RepairPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("Sistem Onarımı"),
                  QString::fromUtf8("Paketleri, initramfs'i, GRUB "
                                    "yapılandırmasını ve önyükleyiciyi onarın."),
                  [win]() { win->showHome(); })
    {
        addWidget(hintLabel(QString::fromUtf8(
            "Onarım adımları kurulu sistem kök bölümünde (canlı ortamda) "
            "veya bu sistemde chroot içinde çalıştırılır. İşlem sırasında ağ "
            "bağlantısı gerekebilir. Yalnızca istediğiniz adımları seçin.")));
        QVBoxLayout *lay = nullptr;
        QFrame *frame = makePanel(lay);
        m_cbFsck = new QCheckBox(QString::fromUtf8(
            "Dosya sistemi kontrolü (e2fsck -f -y)"));
        m_cbPaket = new QCheckBox(QString::fromUtf8(
            "Paket yapılandırması ve bağımlılık onarımı (dpkg/apt)"));
        m_cbInitramfs = new QCheckBox(QString::fromUtf8(
            "initramfs yenileme"));
        m_cbGrub = new QCheckBox(QString::fromUtf8(
            "GRUB yapılandırmasını yenileme (update-grub)"));
        m_cbBootloader = new QCheckBox(QString::fromUtf8(
            "Önyükleyiciyi (GRUB) yeniden kurma (grub-install)"));
        struct Opt { QCheckBox *cb; QString hint; };
        const QList<Opt> opts = {
            {m_cbFsck, QString::fromUtf8(
                "Canlı medya kurtarmasında kök bölümünü kontrol eder ve "
                "onarır; kurulu sistemde bu adım atlanır.")},
            {m_cbPaket, QString::fromUtf8(
                "dpkg --configure -a, apt-get update ve apt-get -f install "
                "çalıştırılır.")},
            {m_cbInitramfs, QString::fromUtf8(
                "Tüm çekirdekler için initramfs yeniden oluşturulur "
                "(update-initramfs -u -k all).")},
            {m_cbGrub, QString::fromUtf8(
                "Meles Ayarlar ve Kurtarma Menüsü girdisi dâhil GRUB menüsü yenilenir.")},
            {m_cbBootloader, QString::fromUtf8(
                "UEFI'de EFI önyükleyiciyi, BIOS'ta MBR'yi yeniden yazar.")},
        };
        for (const Opt &opt : opts) {
            opt.cb->setChecked(true);
            QWidget *holder = new QWidget(frame);
            QVBoxLayout *v = new QVBoxLayout(holder);
            v->setContentsMargins(0, 0, 0, 0);
            v->setSpacing(0);
            v->addWidget(opt.cb);
            QLabel *hl = hintLabel(opt.hint);
            hl->setContentsMargins(29, 0, 0, 2);
            v->addWidget(hl);
            lay->addWidget(holder);
        }
        addWidget(frame);
        QHBoxLayout *row = new QHBoxLayout();
        row->addStretch(1);
        m_actionBtn = makeBtn(QString::fromUtf8("Onarımı Başlat"),
                              "primaryBtn");
        connect(m_actionBtn, &QPushButton::clicked, this,
                [this](bool) { startRepair(); });
        row->addWidget(m_actionBtn);
        addLayout(row);
        m_console = makeConsole(250);
    }

    void startRepair()
    {
        struct Opt { const char *key; QCheckBox *cb; QString label; };
        const QList<Opt> opts = {
            {"fsck", m_cbFsck, QString::fromUtf8("Dosya sistemi kontrolü")},
            {"paket", m_cbPaket, QString::fromUtf8("Paket onarımı")},
            {"initramfs", m_cbInitramfs,
             QString::fromUtf8("initramfs yenileme")},
            {"grub", m_cbGrub,
             QString::fromUtf8("GRUB yapılandırması")},
            {"bootloader", m_cbBootloader,
             QString::fromUtf8("Önyükleyici onarımı")},
        };
        QStringList selected;
        for (const Opt &opt : opts) {
            if (opt.cb->isChecked()) selected << opt.label;
        }
        if (selected.isEmpty()) {
            MesajDialog::bilgi(this, QString::fromUtf8("Sistem Onarımı"),
                               QString::fromUtf8(
                                   "En az bir onarım adımı seçmelisiniz."));
            return;
        }
        QString message = QString::fromUtf8(
            "Aşağıdaki onarım adımları çalıştırılacak:\n\n• ") +
            selected.join(QString::fromUtf8("\n• ")) +
            QString::fromUtf8(
                "\n\nİşlem sırasında dosya sistemi ve önyükleyici "
                "değiştirilebilir. Devam edilsin mi?");
        if (!MesajDialog::onay(this, QString::fromUtf8("Sistemi Onar"),
                               message, QString::fromUtf8("Onarımı Başlat")))
            return;
        QStringList args;
        args << "sistem-onar";
        for (const Opt &opt : opts) {
            args << QString("--%1=%2").arg(QString::fromLatin1(opt.key))
                                      .arg(opt.cb->isChecked() ? 1 : 0);
        }
        runOrWarn(m_console, args,
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void done(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("Sistem Onarımı"), code, message,
                         QString::fromUtf8(
                             "Onarım işlemi hata koduyla tamamlandı."));
        }
    }

private:
    QCheckBox *m_cbFsck;
    QCheckBox *m_cbPaket;
    QCheckBox *m_cbInitramfs;
    QCheckBox *m_cbGrub;
    QCheckBox *m_cbBootloader;
    QPushButton *m_actionBtn;
    OutputBox *m_console;
};

// ------------------------------------------------------------------------------
// VERİ YEDEKLEME SAYFASI
// ------------------------------------------------------------------------------
class BackupPage : public SubPage {
public:
    explicit BackupPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("Veri Yedekleme"),
                  QString::fromUtf8("Kullanıcı dosyalarınızı ikinci bir diske "
                                    "veya klasöre güvenle kopyalayın."),
                  [win]() { win->showHome(); }), m_disksLoaded(false)
    {
        addWidget(hintLabel(QString::fromUtf8(
            "Kaynak: canlı kurtarma ortamında kurulu sistemin /home dizini, "
            "kurulu sistemde bu sistemin /home dizini. Hedef bir USB/dahili "
            "bölüm cihazıysa (/dev/sdb1 gibi) otomatik bağlanır; bir klasör "
            "yoluysa doğrudan oraya yazılır.")));

        QVBoxLayout *lay = nullptr;
        QFrame *frame = makePanel(lay);
        m_destEdit = new QLineEdit("/mnt/meles-yedek", frame);
        m_destEdit->setMinimumHeight(38);
        QPushButton *browse = makeBtn(QString::fromUtf8("Klasör Seç..."),
                                      "secondaryBtn");
        connect(browse, &QPushButton::clicked, this,
                [this](bool) { browseDest(); });
        QWidget *row = new QWidget(frame);
        QHBoxLayout *rl = new QHBoxLayout(row);
        rl->setContentsMargins(0, 0, 0, 0);
        rl->setSpacing(8);
        rl->addWidget(m_destEdit, 1);
        rl->addWidget(browse);
        lay->addWidget(fieldBox(
            QString::fromUtf8("Yedek hedefi (klasör yolu veya bölüm cihazı)"),
            row, QString::fromUtf8(
                "Örnek: /mnt/meles-yedek veya /dev/sdb1")));
        addWidget(frame);

        QVBoxLayout *diskLay = nullptr;
        QFrame *diskFrame = makePanel(diskLay);
        QHBoxLayout *diskHead = new QHBoxLayout();
        QLabel *dl = fieldLabel(QString::fromUtf8("Takılı disk ve bölümler"));
        diskHead->addWidget(dl);
        diskHead->addStretch(1);
        QPushButton *refreshBtn = makeBtn(QString::fromUtf8("Yenile"),
                                          "secondaryBtn");
        connect(refreshBtn, &QPushButton::clicked, this,
                [this](bool) { refreshDisks(); });
        diskHead->addWidget(refreshBtn);
        diskLay->addLayout(diskHead);
        m_diskBox = new OutputBox(125, diskFrame);
        m_diskBox->setMaximumHeight(155);
        m_diskBox->setMaximumBlockCount(400);
        diskLay->addWidget(m_diskBox);
        addWidget(diskFrame);

        QHBoxLayout *row2 = new QHBoxLayout();
        row2->addStretch(1);
        m_actionBtn = makeBtn(QString::fromUtf8("Yedeği Başlat"), "primaryBtn");
        connect(m_actionBtn, &QPushButton::clicked, this,
                [this](bool) { startBackup(); });
        row2->addWidget(m_actionBtn);
        addLayout(row2);
        m_console = makeConsole(220);
    }

    void onShow() override
    {
        if (!m_disksLoaded) refreshDisks();
    }

    void refreshDisks()
    {
        m_disksLoaded = true;
        int rc = 0;
        QString out = runSync(QStringList() << "disk-listele", 25000, &rc);
        m_diskBox->clearOutput();
        if (rc != 0) {
            m_diskBox->appendLine(
                QString::fromUtf8("Disk listesi alınamadı (çıkış kodu %1).")
                    .arg(rc), QColor("#ff9fb0"));
            m_diskBox->appendText(out);
            return;
        }
        QStringList lines = out.split('\n');
        if (lines.size() > 60) {
            lines = lines.mid(0, 60);
            lines << QString::fromUtf8("... (liste kısaltıldı)");
        }
        m_diskBox->appendText(lines.join("\n"));
    }

    void browseDest()
    {
        QString current = m_destEdit->text().trimmed();
        if (current.isEmpty() || !QDir(current).exists())
            current = QDir("/mnt").exists() ? "/mnt" : "/";
        QString path = QFileDialog::getExistingDirectory(
            this, QString::fromUtf8("Yedek Hedefi Klasörü Seç"), current);
        if (!path.isEmpty()) m_destEdit->setText(path);
    }

    void startBackup()
    {
        QString dest = m_destEdit->text().trimmed();
        if (dest.isEmpty() || !dest.startsWith('/') || dest.contains('\n')) {
            MesajDialog::bilgi(this, QString::fromUtf8("Veri Yedekleme"),
                               QString::fromUtf8(
                "Geçerli bir hedef girin. Hedef '/' ile başlayan bir klasör "
                "yolu (örn. /mnt/meles-yedek) veya bölüm cihazı "
                "(örn. /dev/sdb1) olmalıdır."));
            return;
        }
        QString message = QString::fromUtf8(
            "Kullanıcı verileri aşağıdaki hedefe yedeklenecek:\n\n"
            "Hedef: %1\n\n"
            "Yedekleme tamamlanana kadar bu pencereyi kapatmayın. "
            "Devam edilsin mi?").arg(dest);
        if (!MesajDialog::onay(this, QString::fromUtf8("Veri Yedekleme"),
                               message,
                               QString::fromUtf8("Yedeklemeyi Başlat")))
            return;
        runOrWarn(m_console,
                  QStringList() << "veri-yedekle" << ("--hedef=" + dest),
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void done(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("Veri Yedekleme"), code, message,
                         QString::fromUtf8(
                             "Yedekleme hata koduyla tamamlandı."));
        }
    }

private:
    QLineEdit *m_destEdit;
    OutputBox *m_diskBox;
    QPushButton *m_actionBtn;
    OutputBox *m_console;
    bool m_disksLoaded;
};

// ------------------------------------------------------------------------------
// DİSKLER SAYFASI
// ------------------------------------------------------------------------------
class DisksPage : public SubPage {
public:
    explicit DisksPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("Diskler ve Bölümler"),
                  QString::fromUtf8("Takılı diskleri, bölümleri ve dosya "
                                    "sistemlerini inceleyin."),
                  [win]() { win->showHome(); })
    {
        QHBoxLayout *top = new QHBoxLayout();
        m_statusLbl = new QLabel(QString::fromUtf8("Yükleniyor..."));
        m_statusLbl->setObjectName("hintLabel");
        top->addWidget(m_statusLbl);
        top->addStretch(1);
        m_refreshBtn = makeBtn(QString::fromUtf8("Yenile"), "secondaryBtn");
        connect(m_refreshBtn, &QPushButton::clicked, this,
                [this](bool) { refreshDevices(); });
        top->addWidget(m_refreshBtn);
        addLayout(top);

        const QStringList headers = QStringList()
            << QString::fromUtf8("Aygıt") << QString::fromUtf8("Aygıt Yolu")
            << QString::fromUtf8("Boyut") << QString::fromUtf8("Tür")
            << QString::fromUtf8("Dosya Sistemi")
            << QString::fromUtf8("Etiket")
            << QString::fromUtf8("Bağlama Noktası");
        m_table = new QTableWidget(0, headers.size());
        m_table->setHorizontalHeaderLabels(headers);
        m_table->verticalHeader()->setVisible(false);
        m_table->setEditTriggers(QAbstractItemView::NoEditTriggers);
        m_table->setSelectionBehavior(QAbstractItemView::SelectRows);
        m_table->setSelectionMode(QAbstractItemView::SingleSelection);
        m_table->setAlternatingRowColors(true);
        m_table->setShowGrid(true);
        m_table->setMinimumHeight(290);
        QHeaderView *hh = m_table->horizontalHeader();
        const int resizeCols[] = {0, 2, 3, 4};
        for (int col : resizeCols)
            hh->setSectionResizeMode(col, QHeaderView::ResizeToContents);
        hh->setSectionResizeMode(1, QHeaderView::Interactive);
        hh->setSectionResizeMode(5, QHeaderView::Interactive);
        hh->setSectionResizeMode(6, QHeaderView::Stretch);
        m_table->setColumnWidth(1, 150);
        m_table->setColumnWidth(5, 120);
        addWidget(m_table, 1);
        addWidget(hintLabel(QString::fromUtf8(
            "Bu sayfa yalnızca bilgi amaçlıdır; buradan diske yazma işlemi "
            "yapılmaz. Onarım ve yedekleme işlemleri için ilgili sayfaları "
            "kullanın.")));
    }

    void onShow() override
    {
        refreshDevices();
    }

    void refreshDevices()
    {
        m_statusLbl->setText(QString::fromUtf8("Disk bilgileri okunuyor..."));
        int rc = 0;
        QString out = runSync(QStringList() << "disk-json", 20000, &rc);
        if (rc != 0) {
            m_statusLbl->setText(
                QString::fromUtf8("Disk bilgisi alınamadı (çıkış kodu %1).")
                    .arg(rc));
            return;
        }
        QJsonParseError perr;
        QJsonDocument doc = QJsonDocument::fromJson(out.toUtf8(), &perr);
        if (perr.error != QJsonParseError::NoError || !doc.isObject()) {
            m_statusLbl->setText(QString::fromUtf8(
                "Disk bilgisi çözümlenemedi."));
            return;
        }
        QList<QStringList> rows;
        QJsonArray devs = doc.object().value("blockdevices").toArray();
        collectDevices(devs, QString(), rows);
        m_table->setRowCount(rows.size());
        for (int r = 0; r < rows.size(); ++r) {
            const QStringList &row = rows.at(r);
            for (int c = 0; c < row.size() && c < 7; ++c) {
                QTableWidgetItem *item = new QTableWidgetItem(row.at(c));
                item->setToolTip(row.at(c));
                m_table->setItem(r, c, item);
            }
        }
        m_table->resizeRowsToContents();
        m_statusLbl->setText(
            QString::fromUtf8("%1 disk/bölüm bulundu.").arg(rows.size()));
    }

private:
    void collectDevices(const QJsonArray &devices, const QString &prefix,
                        QList<QStringList> &rows)
    {
        for (const QJsonValue &val : devices) {
            QJsonObject dev = val.toObject();
            QString name = dev.value("name").toString();
            QString path = dev.value("path").toString();
            if (path.isEmpty() && !name.isEmpty())
                path = name.startsWith("/dev/") ? name : "/dev/" + name;
            QStringList row;
            row << prefix + name << path
                << humanSize(dev.value("size").toVariant().toString())
                << dev.value("type").toString()
                << dev.value("fstype").toString()
                << dev.value("label").toString()
                << dev.value("mountpoint").toString();
            rows.append(row);
            collectDevices(dev.value("children").toArray(),
                           prefix + "  ", rows);
        }
    }

    QLabel *m_statusLbl;
    QPushButton *m_refreshBtn;
    QTableWidget *m_table;
};

// ------------------------------------------------------------------------------
// HATA TESPİTİ SAYFASI
// ------------------------------------------------------------------------------
class DiagnosticsPage : public SubPage {
public:
    explicit DiagnosticsPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("Hata Tespiti ve Tanılama"),
                  QString::fromUtf8("Sistem günlüklerini, başarısız servisleri "
                                    "ve disk sağlığını inceleyin."),
                  [win]() { win->showHome(); }),
          m_repairBtn(nullptr), m_repairNeeded(false)
    {
        QVBoxLayout *lay = nullptr;
        QFrame *frame = makePanel(lay);
        lay->addWidget(hintLabel(QString::fromUtf8(
            "Tanılama; başarısız systemd servislerini, çekirdek hata "
            "mesajlarını, journal hatalarını, SMART disk sağlığını ve "
            "dosya sistemlerinin salt okunur kontrolünü raporlar.")));
        lay->addWidget(hintLabel(QString::fromUtf8(
            "Tanılama raporu: /var/log/meles-kurtarma-tanilama.txt")));
        lay->addWidget(hintLabel(QString::fromUtf8(
            "Renkler: kritik hata kırmızı, uyarı turuncu, bilgi beyaz düz yazıdır. "
            "Hata bulunursa 'Onar' düğmesi görünür.")));
        addWidget(frame);
        QHBoxLayout *row = new QHBoxLayout();
        row->setSpacing(10);
        m_diagBtn = makeBtn(QString::fromUtf8("Tanılamayı Çalıştır"),
                            "primaryBtn");
        m_diagBtn->setProperty("melesAction", "diag");
        connect(m_diagBtn, &QPushButton::clicked, this,
                [this](bool) { runDiag(); });
        row->addWidget(m_diagBtn);
        m_repairBtn = makeBtn(QString::fromUtf8("Onar"), "dangerBtn");
        m_repairBtn->setProperty("melesAction", "repair");
        m_repairBtn->setToolTip(QString::fromUtf8(
            "Bulunan hataları onarmak için paket, initramfs, GRUB ve "
            "önyükleyici onarımını çalıştırır."));
        connect(m_repairBtn, &QPushButton::clicked, this,
                [this](bool) { runRepair(); });
        m_repairBtn->setVisible(false);
        row->addWidget(m_repairBtn);
        m_reportBtn = makeBtn(QString::fromUtf8("Açılış Hata Raporunu Göster"),
                              "secondaryBtn");
        connect(m_reportBtn, &QPushButton::clicked, this,
                [this](bool) { showBootReport(); });
        row->addWidget(m_reportBtn);
        row->addStretch(1);
        addLayout(row);
        m_console = makeConsole(300);
    }

    void onShow() override { updateStates(); }

    void updateStates() override
    {
        QString report = findBootReport();
        m_reportBtn->setEnabled(!m_busy && !report.isEmpty());
        if (!report.isEmpty())
            m_reportBtn->setToolTip(
                QString::fromUtf8("Açılış hata raporu: %1").arg(report));
        else
            m_reportBtn->setToolTip(QString::fromUtf8(
                "Kaydedilmiş bir açılış hata raporu bulunamadı."));
        m_diagBtn->setEnabled(!m_busy);
        m_repairBtn->setVisible(m_repairNeeded);
        m_repairBtn->setEnabled(!m_busy && m_repairNeeded);
    }

    void runDiag()
    {
        m_repairNeeded = false;
        m_repairBtn->setVisible(false);
        runOrWarn(m_console, QStringList() << "hata-tespit",
                  [this](int code, const QString &msg) {
                      if (code == 0) {
                          const QString out = m_console->toPlainText();
                          m_repairNeeded =
                              out.contains(QString::fromUtf8("[KRİTİK]")) ||
                              out.contains(QString::fromUtf8("[UYARI]"));
                          m_repairBtn->setVisible(m_repairNeeded);
                          m_repairBtn->setEnabled(m_repairNeeded);
                      }
                      done(code, msg);
                  });
    }

    void runRepair()
    {
        if (m_busy || blocked()) return;
        if (!MesajDialog::onay(
                this, QString::fromUtf8("Sistem Onarımı"),
                QString::fromUtf8(
                    "Tespit edilen hataları onarmak için paket yapılandırması, "
                    "initramfs, GRUB ve önyükleyici onarımı çalıştırılsın mı?"),
                QString::fromUtf8("Onar"), QString::fromUtf8("Vazgeç")))
            return;
        m_repairNeeded = false;
        m_repairBtn->setVisible(false);
        runOrWarn(m_console, QStringList() << "sistem-onar",
                  [this](int code, const QString &msg) {
                      done(code, msg);
                      if (code == 0) {
                          QTimer::singleShot(400, this, [this]() {
                              if (m_win && !m_win->busy()) runDiag();
                          });
                      }
                  });
    }

    void done(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("Hata Tespiti"), code, message,
                         QString::fromUtf8(
                             "Tanılama hata koduyla tamamlandı."));
        }
    }

    void showBootReport()
    {
        QString path = findBootReport();
        if (path.isEmpty()) {
            MesajDialog::bilgi(this,
                QString::fromUtf8("Açılış Hata Raporu"),
                QString::fromUtf8(
                    "Kaydedilmiş bir açılış hata raporu bulunamadı. "
                    "'Tanılamayı Çalıştır' ile yeni bir rapor "
                    "oluşturabilirsiniz."));
            return;
        }
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly)) {
            MesajDialog::bilgi(this,
                QString::fromUtf8("Açılış Hata Raporu"),
                QString::fromUtf8("Rapor okunamadı:\n%1").arg(path));
            return;
        }
        QString text = QString::fromUtf8(file.readAll());
        file.close();
        m_console->clearOutput();
        m_console->appendLine(
            QString::fromUtf8("Açılış hata raporu: %1").arg(path),
            QColor("#ffd38a"), true);
        m_console->appendLine(QString(72, '='), QColor("#b99be8"));
        const QStringList lines = text.split('\n');
        for (const QString &line : lines) {
            appendColoredOutput(m_console, line);
        }
        m_console->appendLine(QString(72, '='), QColor("#b99be8"));
        m_console->appendLine(QString::fromUtf8(
            "Bu raporu 'Tanılamayı Çalıştır' ile yeni bir tanılamayla "
            "genişletebilirsiniz."), QColor("#bfaee0"));
    }

private:
    QPushButton *m_diagBtn;
    QPushButton *m_repairBtn;
    QPushButton *m_reportBtn;
    OutputBox *m_console;
    bool m_repairNeeded;
};

// ------------------------------------------------------------------------------
// GRUB / ÖNYÜKLEME AYARLARI SAYFASI
// ------------------------------------------------------------------------------
class GrubPage : public SubPage {
public:
    explicit GrubPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("GRUB / Önyükleme Ayarları"),
                  QString::fromUtf8("Açılış menüsü süresi, varsayılan girdi, "
                                    "GRUB yapılandırması ve önyükleyici "
                                    "onarımı."),
                  [win]() { win->showHome(); }),
          m_grubReady(false)
    {
        QVBoxLayout *lay = nullptr;
        QFrame *frame = makePanel(lay);
        QHBoxLayout *head = new QHBoxLayout();
        head->setSpacing(12);
        m_infoLbl = new QLabel(QString::fromUtf8("GRUB bilgileri okunuyor..."));
        m_infoLbl->setObjectName("hintLabel");
        m_infoLbl->setWordWrap(true);
        head->addWidget(m_infoLbl, 1);
        m_reloadBtn = makeBtn(QString::fromUtf8("Yenile"), "secondaryBtn");
        connect(m_reloadBtn, &QPushButton::clicked, this,
                [this](bool) { refreshInfo(); updateStates(); });
        head->addWidget(m_reloadBtn, 0, Qt::AlignTop);
        lay->addLayout(head);
        addWidget(frame);

        QVBoxLayout *formLay = nullptr;
        QFrame *formFrame = makePanel(formLay);
        formLay->addWidget(fieldLabel(
            QString::fromUtf8("Açılış menüsü ayarları")));
        QGridLayout *grid = new QGridLayout();
        grid->setHorizontalSpacing(18);
        grid->setVerticalSpacing(14);
        m_timeoutSpin = new QSpinBox();
        m_timeoutSpin->setRange(0, 300);
        m_timeoutSpin->setSuffix(QString::fromUtf8(" saniye"));
        m_timeoutSpin->setValue(10);
        m_timeoutSpin->setMinimumHeight(38);
        m_styleCombo = new QComboBox();
        m_styleCombo->setMinimumHeight(38);
        m_styleCombo->addItem(QString::fromUtf8("Menüyü göster (menu)"),
                              "menu");
        m_styleCombo->addItem(QString::fromUtf8("Geri sayım (countdown)"),
                              "countdown");
        m_styleCombo->addItem(QString::fromUtf8("Menüyü gizle (hidden)"),
                              "hidden");
        m_defaultCombo = new QComboBox();
        m_defaultCombo->setMinimumHeight(38);
        m_cmdlineEdit = new QLineEdit("quiet splash");
        m_cmdlineEdit->setMinimumHeight(38);
        grid->addWidget(fieldBox(
            QString::fromUtf8("Menü bekleme süresi (GRUB_TIMEOUT)"),
            m_timeoutSpin,
            QString::fromUtf8("0-300 saniye arası. 0 değeri menüyü "
                              "beklemeden açar.")), 0, 0);
        grid->addWidget(fieldBox(
            QString::fromUtf8("Bekleme modu (GRUB_TIMEOUT_STYLE)"),
            m_styleCombo,
            QString::fromUtf8("menu: menü görünür • countdown: geri sayım • "
                              "hidden: gizli")), 0, 1);
        grid->addWidget(fieldBox(
            QString::fromUtf8("Varsayılan açılış girdisi (GRUB_DEFAULT)"),
            m_defaultCombo,
            QString::fromUtf8("Menüdeki sıra numarası (0 tabanlı) veya "
                              "mevcut özel değer.")), 1, 0);
        grid->addWidget(fieldBox(
            QString::fromUtf8(
                "Çekirdek komut satırı (GRUB_CMDLINE_LINUX_DEFAULT)"),
            m_cmdlineEdit,
            QString::fromUtf8("Yalnızca harf, rakam, boşluk ve "
                              "_ = . , : / @ + - karakterleri.")), 1, 1);
        grid->setColumnStretch(0, 1);
        grid->setColumnStretch(1, 1);
        formLay->addLayout(grid);
        addWidget(formFrame);

        QVBoxLayout *listLay = nullptr;
        QFrame *listFrame = makePanel(listLay);
        listLay->addWidget(fieldLabel(
            QString::fromUtf8("GRUB menüsündeki açılış girdileri")));
        m_entriesList = new QListWidget();
        m_entriesList->setMinimumHeight(68);
        m_entriesList->setMaximumHeight(96);
        listLay->addWidget(m_entriesList);
        addWidget(listFrame);

        QHBoxLayout *row1 = new QHBoxLayout();
        row1->setSpacing(10);
        m_saveBtn = makeBtn(QString::fromUtf8("Ayarları Kaydet ve Uygula"),
                            "primaryBtn");
        connect(m_saveBtn, &QPushButton::clicked, this,
                [this](bool) { saveGrub(); });
        row1->addWidget(m_saveBtn);
        m_updateBtn = makeBtn(QString::fromUtf8("Yapılandırmayı Yenile"),
                              "secondaryBtn");
        connect(m_updateBtn, &QPushButton::clicked, this,
                [this](bool) { updateConfig(); });
        row1->addWidget(m_updateBtn);
        row1->addStretch(1);
        addLayout(row1);
        QHBoxLayout *row2 = new QHBoxLayout();
        row2->setSpacing(10);
        m_repairBtn = makeBtn(QString::fromUtf8("Önyükleyiciyi Onar (GRUB)"),
                              "secondaryBtn");
        connect(m_repairBtn, &QPushButton::clicked, this,
                [this](bool) { repairBootloader(); });
        row2->addWidget(m_repairBtn);
        m_nextBtn = makeBtn(
            QString::fromUtf8("Sonraki Açılış: Kurtarma Menüsü"),
            "secondaryBtn");
        connect(m_nextBtn, &QPushButton::clicked, this,
                [this](bool) { setNextRecovery(); });
        row2->addWidget(m_nextBtn);
        row2->addStretch(1);
        addLayout(row2);

        m_console = makeConsole(150);
        m_grubFields << m_timeoutSpin << m_styleCombo << m_defaultCombo
                     << m_cmdlineEdit;
        m_actionButtons << m_saveBtn << m_updateBtn << m_repairBtn
                        << m_nextBtn;
    }

    void onShow() override
    {
        refreshInfo();
        updateStates();
    }

    void refreshInfo()
    {
        int rc = 0;
        QString out = runSync(QStringList() << "grub-oku", 25000, &rc);
        QMap<QString, QString> vals;
        if (rc == 0) vals = parseKv(out);
        m_grubReady = (rc == 0 && vals.value("grub_hedef") == "1");
        QString firmware = vals.value("firmware", "bios").toUpper();
        if (rc != 0) {
            m_infoLbl->setText(
                QString::fromUtf8("GRUB bilgisi alınamadı (çıkış kodu %1): %2")
                    .arg(rc).arg(out.trimmed().left(300)));
        } else if (m_grubReady) {
            QString dosya = vals.value("grub_dosyasi_var") == "1"
                ? QString::fromUtf8("var")
                : QString::fromUtf8("yok (kaydederken oluşturulacak)");
            QString rec = vals.value("recovery_girdi") == "1"
                ? QString::fromUtf8("var")
                : QString::fromUtf8("yok (kaydederken eklenecek)");
            QString hedef = vals.value("hedef");
            if (hedef.isEmpty()) hedef = "/";
            m_infoLbl->setText(QString::fromUtf8(
                "Kurulu sistem kökü: %1  •  Firmware: %2\n"
                "/etc/default/grub: %3  •  Meles Ayarlar ve Kurtarma Menüsü "
                "girdisi: %4").arg(hedef, firmware, dosya, rec));
        } else {
            m_infoLbl->setText(QString::fromUtf8(
                "Kurulu bir Meles OS kök bölümü bulunamadı. GRUB "
                "ayarlarını değiştirmek için kurulu sistem bölümünün "
                "bağlı olması gerekir. (Firmware: %1)").arg(firmware));
        }

        m_entriesList->clear();
        m_defaultCombo->clear();
        if (!m_grubReady) {
            m_entriesList->addItem(QString::fromUtf8(
                "Kurulu sistem kök bölümü bulunamadığı için GRUB menüsü "
                "listelenemiyor."));
            m_defaultCombo->addItem(QString::fromUtf8("0 — (kullanılamıyor)"),
                                    "0");
            m_timeoutSpin->setValue(10);
            m_styleCombo->setCurrentIndex(0);
            m_cmdlineEdit->setText("quiet splash");
            return;
        }

        bool ok = false;
        int timeout = vals.value("GRUB_TIMEOUT", "10").toInt(&ok);
        if (!ok) timeout = 10;
        timeout = qBound(0, timeout, 300);
        m_timeoutSpin->setValue(timeout);
        QString style = vals.value("GRUB_TIMEOUT_STYLE", "menu");
        if (style.isEmpty()) style = "menu";
        int styleIdx = m_styleCombo->findData(style);
        m_styleCombo->setCurrentIndex(styleIdx >= 0 ? styleIdx : 0);
        m_cmdlineEdit->setText(vals.value("GRUB_CMDLINE_LINUX_DEFAULT"));
        QString defaultVal = vals.value("GRUB_DEFAULT", "0").trimmed();
        if (defaultVal.isEmpty()) defaultVal = "0";

        QList<QPair<QString, QString>> entries;
        int erc = 0;
        QString eout = runSync(QStringList() << "grub-menu", 20000, &erc);
        if (erc == 0) {
            const QStringList lines = eout.split('\n');
            for (const QString &line : lines) {
                int idx = line.indexOf('\t');
                if (idx > 0) {
                    entries.append(qMakePair(line.left(idx).trimmed(),
                                             line.mid(idx + 1).trimmed()));
                }
            }
        }
        for (const auto &entry : entries) {
            m_entriesList->addItem(QString("%1:  %2")
                                       .arg(entry.first, entry.second));
            m_defaultCombo->addItem(QString::fromUtf8("%1 — %2")
                                        .arg(entry.first, entry.second),
                                    entry.first);
        }
        if (entries.isEmpty()) {
            m_entriesList->addItem(QString::fromUtf8(
                "GRUB menüsünde girdi bulunamadı (henüz oluşturulmamış "
                "olabilir)."));
        }
        int found = m_defaultCombo->findData(defaultVal);
        if (found >= 0) {
            m_defaultCombo->setCurrentIndex(found);
        } else {
            m_defaultCombo->addItem(
                QString::fromUtf8("%1 (mevcut değer)").arg(defaultVal),
                defaultVal);
            m_defaultCombo->setCurrentIndex(m_defaultCombo->count() - 1);
        }
        if (m_defaultCombo->count() == 0)
            m_defaultCombo->addItem("0", "0");
    }

    void updateStates() override
    {
        bool ready = m_grubReady && !m_busy;
        for (QWidget *w : m_grubFields) w->setEnabled(ready);
        for (QPushButton *b : m_actionButtons) b->setEnabled(ready);
        m_reloadBtn->setEnabled(!m_busy);
    }

    void saveGrub()
    {
        if (blocked()) return;
        int timeout = m_timeoutSpin->value();
        QString style = m_styleCombo->currentData().toString();
        if (style.isEmpty()) style = "menu";
        QString defaultVal;
        QVariant data = m_defaultCombo->currentData();
        if (data.isValid()) defaultVal = data.toString().trimmed();
        else defaultVal = m_defaultCombo->currentText().trimmed();
        QString cmdline = m_cmdlineEdit->text().trimmed();
        if (defaultVal.isEmpty()) {
            MesajDialog::bilgi(this, QString::fromUtf8("GRUB Ayarları"),
                               QString::fromUtf8(
                                   "Varsayılan açılış girdisi boş olamaz."));
            return;
        }
        QString message = QString::fromUtf8(
            "GRUB ayarları kaydedilip önyükleme yapılandırması "
            "(update-grub) güncellensin mi?\n\n"
            "• Bekleme süresi: %1 saniye\n"
            "• Bekleme modu: %2\n"
            "• Varsayılan girdi: %3\n"
            "• Çekirdek komut satırı: %4")
            .arg(timeout).arg(style, defaultVal,
                              cmdline.isEmpty()
                                  ? QString::fromUtf8("(boş)") : cmdline);
        if (!MesajDialog::onay(this, QString::fromUtf8("GRUB Ayarları"),
                               message,
                               QString::fromUtf8("Kaydet ve Uygula")))
            return;
        QStringList args;
        args << "grub-yaz"
             << QString("--timeout=%1").arg(timeout)
             << ("--default=" + defaultVal)
             << ("--style=" + style)
             << ("--cmdline=" + cmdline);
        runOrWarn(m_console, args,
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void updateConfig()
    {
        if (blocked()) return;
        if (!MesajDialog::onay(
                this, QString::fromUtf8("GRUB Yapılandırması"),
                QString::fromUtf8(
                    "GRUB menüsü (grub.cfg) mevcut ayarlarla yeniden "
                    "oluşturulsun mu?"),
                QString::fromUtf8("Yenile")))
            return;
        runOrWarn(m_console, QStringList() << "grub-guncelle",
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void repairBootloader()
    {
        if (blocked()) return;
        QString firmware =
            m_win->ayar().value("firmware", "bios").toUpper();
        QString message = QString::fromUtf8(
            "GRUB önyükleyici (grub-install) yeniden kurulacak "
            "ve yapılandırma yenilenecek.\n\nFirmware: %1\n\n"
            "Bu işlem önyükleme kaydını günceller. Devam edilsin mi?")
            .arg(firmware);
        if (!MesajDialog::onay(this, QString::fromUtf8("Önyükleyiciyi Onar"),
                               message,
                               QString::fromUtf8("Önyükleyiciyi Onar"),
                               QString::fromUtf8("Vazgeç"), true))
            return;
        runOrWarn(m_console, QStringList() << "grub-onar",
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void setNextRecovery()
    {
        if (blocked()) return;
        QString message = QString::fromUtf8(
            "Sonraki açılışta 'Meles Ayarlar ve Kurtarma Menüsü' otomatik "
            "olarak açılsın mı?\n\nGRUB'un sonraki açılış girdisi "
            "kurtarma menüsüne ayarlanır. Bilgisayar bir sonraki "
            "açılışta doğrudan bu menüye gelir.");
        if (!MesajDialog::onay(
                this, QString::fromUtf8("Sonraki Açılışta Kurtarma"),
                message, QString::fromUtf8("Kurtarma Menüsünü Ayarla")))
            return;
        runOrWarn(m_console, QStringList() << "sonraki-kurtarma",
                  [this](int code, const QString &msg) {
                      nextDone(code, msg);
                  });
    }

    void done(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("GRUB İşlemi"), code, message,
                         QString::fromUtf8(
                             "GRUB işlemi hata koduyla tamamlandı."));
            return;
        }
        refreshInfo();
        updateStates();
    }

    void nextDone(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("Sonraki Açılışta Kurtarma"),
                         code, message,
                         QString::fromUtf8("Kurtarma girdisi ayarlanamadı."));
            return;
        }
        refreshInfo();
        updateStates();
        if (MesajDialog::onay(
                this, QString::fromUtf8("Sonraki Açılış Hazır"),
                QString::fromUtf8(
                    "Sonraki açılışta kurtarma menüsü açılacak şekilde "
                    "ayarlandı.\n\nBilgisayar şimdi yeniden başlatılsın mı?"),
                QString::fromUtf8("Yeniden Başlat"),
                QString::fromUtf8("Daha Sonra"), true)) {
            m_win->doReboot(true);
        }
    }

private:
    bool m_grubReady;
    QLabel *m_infoLbl;
    QPushButton *m_reloadBtn;
    QPushButton *m_saveBtn;
    QPushButton *m_updateBtn;
    QPushButton *m_repairBtn;
    QPushButton *m_nextBtn;
    QSpinBox *m_timeoutSpin;
    QComboBox *m_styleCombo;
    QComboBox *m_defaultCombo;
    QLineEdit *m_cmdlineEdit;
    QListWidget *m_entriesList;
    OutputBox *m_console;
    QList<QWidget *> m_grubFields;
    QList<QPushButton *> m_actionButtons;
};

// ------------------------------------------------------------------------------
// KURTARMA AYARLARI SAYFASI
// ------------------------------------------------------------------------------
class SettingsPage : public SubPage {
public:
    explicit SettingsPage(MainWindow *win)
        : SubPage(nullptr, win,
                  QString::fromUtf8("Kurtarma Ayarları"),
                  QString::fromUtf8("Hata mesajı, görsel menü ve otomatik "
                                    "yönlendirme davranışını yapılandırın."),
                  [win]() { win->showHome(); })
    {
        addWidget(hintLabel(QString::fromUtf8(
            "Bu ayarlar kurtarma menüsünün nasıl açılacağını ve hata "
            "durumunda ne göstereceğini belirler. Değişiklikler kaydedildikten "
            "sonra sonraki kurtarma açılışlarında geçerli olur.")));
        QVBoxLayout *lay = nullptr;
        QFrame *frame = makePanel(lay);
        m_infoLbl = new QLabel(QString::fromUtf8("Ayar konumu okunuyor..."));
        m_infoLbl->setObjectName("hintLabel");
        m_infoLbl->setWordWrap(true);
        lay->addWidget(m_infoLbl);
        addWidget(frame);

        QVBoxLayout *optsLay = nullptr;
        QFrame *optsFrame = makePanel(optsLay);
        optsLay->addWidget(fieldLabel(
            QString::fromUtf8("Kurtarma menüsü davranışı")));
        m_cbGrafik = new QCheckBox(QString::fromUtf8(
            "Görsel kurtarma menüsünü kullan (C++/Qt5 arayüz)"));
        m_cbOtomatik = new QCheckBox(QString::fromUtf8(
            "Hata durumunda kurtarma menüsüne otomatik yönlendir"));
        m_cbTanilama = new QCheckBox(QString::fromUtf8(
            "Hata tanılama raporunu otomatik kaydet"));
        const QList<QPair<QCheckBox *, QString>> opts = {
            {m_cbGrafik, QString::fromUtf8(
                "Kapatılırsa kurtarma açılışlarında mor görsel menü yerine "
                "metin tabanlı kurtarma menüsü açılır.")},
            {m_cbOtomatik, QString::fromUtf8(
                "Açıksa beklenmedik bir sistem hatasında bilgisayar hata "
                "mesajıyla kurtarma menüsüne yönlendirilir.")},
            {m_cbTanilama, QString::fromUtf8(
                "Hata algılandığında başarısız servisler, çekirdek mesajları ve "
                "journal kayıtları /var/log altına kaydedilir.")},
        };
        for (const auto &opt : opts) {
            opt.first->setChecked(true);
            QWidget *holder = new QWidget(optsFrame);
            QVBoxLayout *v = new QVBoxLayout(holder);
            v->setContentsMargins(0, 0, 0, 0);
            v->setSpacing(0);
            v->addWidget(opt.first);
            QLabel *hl = hintLabel(opt.second);
            hl->setContentsMargins(29, 0, 0, 2);
            v->addWidget(hl);
            optsLay->addWidget(holder);
        }
        addWidget(optsFrame);

        QVBoxLayout *msgLay = nullptr;
        QFrame *msgFrame = makePanel(msgLay);
        m_msgEdit = new QLineEdit(QString::fromUtf8(kDefaultMsg), msgFrame);
        m_msgEdit->setMaxLength(180);
        m_msgEdit->setMinimumHeight(38);
        msgLay->addWidget(fieldBox(
            QString::fromUtf8(
                "Hata durumunda gösterilecek mesaj (en fazla 180 karakter)"),
            m_msgEdit,
            QString::fromUtf8(
                "Bu mesaj bilgisayar bir hatayla kurtarma menüsüne "
                "yönlendirildiğinde menünün üstünde gösterilir. Boş "
                "bırakılırsa varsayılan mesaj kullanılır.")));
        addWidget(msgFrame);

        QHBoxLayout *row = new QHBoxLayout();
        row->addStretch(1);
        m_saveBtn = makeBtn(QString::fromUtf8("Ayarları Kaydet"),
                            "primaryBtn");
        connect(m_saveBtn, &QPushButton::clicked, this,
                [this](bool) { saveSettings(); });
        row->addWidget(m_saveBtn);
        addLayout(row);
        m_console = makeConsole(130, 0);
    }

    void onShow() override
    {
        loadSettings();
    }

    void loadSettings()
    {
        int rc = 0;
        QString out = runSync(QStringList() << "ayar-oku", 20000, &rc);
        QMap<QString, QString> vals;
        if (rc == 0) vals = parseKv(out);
        if (rc != 0) {
            m_infoLbl->setText(
                QString::fromUtf8("Ayarlar okunamadı (çıkış kodu %1). "
                                  "Varsayılan değerler gösteriliyor.").arg(rc));
        } else {
            bool canli = vals.value("canli") == "1";
            QString hedef = vals.value("hedef");
            QString yol = vals.value("ayar_yolu",
                                     "/etc/meles-kurtarma.conf");
            QString kok = vals.value("kok_bolum");
            if (kok.isEmpty()) kok = hedef;
            QString info;
            if (canli && !hedef.isEmpty()) {
                info = QString::fromUtf8(
                    "Canlı kurtarma ortamındasınız. Ayarlar kurulu "
                    "sistemdeki %1 dosyasına kaydedilecek (kök bölüm: %2).")
                    .arg(yol, kok);
            } else if (canli) {
                info = QString::fromUtf8(
                    "Canlı kurtarma ortamındasınız ancak kurulu sistem "
                    "kök bölümü bulunamadı. Ayarlar yalnızca bu oturum "
                    "için %1 dosyasına yazılacak.").arg(yol);
            } else {
                info = QString::fromUtf8(
                    "Ayarlar bu sistemin %1 dosyasına kaydedilir.").arg(yol);
            }
            m_infoLbl->setText(info);
        }
        m_cbGrafik->setChecked(vals.value("grafik", "1") != "0");
        m_cbOtomatik->setChecked(
            vals.value("otomatik_yonlendirme", "1") != "0");
        m_cbTanilama->setChecked(
            vals.value("tanilama_kaydet", "1") != "0");
        QString mesaj = vals.value("hata_mesaji");
        if (mesaj.isEmpty()) mesaj = QString::fromUtf8(kDefaultMsg);
        m_msgEdit->setText(mesaj);
    }

    void saveSettings()
    {
        if (blocked()) return;
        int grafik = m_cbGrafik->isChecked() ? 1 : 0;
        int otomatik = m_cbOtomatik->isChecked() ? 1 : 0;
        int tanilama = m_cbTanilama->isChecked() ? 1 : 0;
        QString mesaj = m_msgEdit->text().trimmed();
        if (mesaj.isEmpty()) mesaj = QString::fromUtf8(kDefaultMsg);
        m_msgEdit->setText(mesaj);
        QString message = QString::fromUtf8(
            "Kurtarma menüsü ayarları kaydedilsin mi?\n\n"
            "• Görsel kurtarma menüsü: %1\n"
            "• Hata durumunda otomatik yönlendirme: %2\n"
            "• Otomatik tanılama kaydı: %3\n"
            "• Hata mesajı: %4")
            .arg(grafik ? QString::fromUtf8("Açık")
                        : QString::fromUtf8("Kapalı"))
            .arg(otomatik ? QString::fromUtf8("Açık")
                          : QString::fromUtf8("Kapalı"))
            .arg(tanilama ? QString::fromUtf8("Açık")
                          : QString::fromUtf8("Kapalı"))
            .arg(mesaj);
        if (!MesajDialog::onay(this, QString::fromUtf8("Kurtarma Ayarları"),
                               message,
                               QString::fromUtf8("Ayarları Kaydet")))
            return;
        QStringList args;
        args << "ayar-yaz"
             << QString("grafik=%1").arg(grafik)
             << QString("otomatik_yonlendirme=%1").arg(otomatik)
             << QString("tanilama_kaydet=%1").arg(tanilama)
             << ("hata_mesaji=" + mesaj);
        runOrWarn(m_console, args,
                  [this](int code, const QString &msg) { done(code, msg); });
    }

    void done(int code, const QString &message)
    {
        if (code != 0) {
            showErrorBox(QString::fromUtf8("Kurtarma Ayarları"), code,
                         message,
                         QString::fromUtf8(
                             "Kurtarma ayarları kaydedilemedi."));
            return;
        }
        loadSettings();
        if (!m_cbGrafik->isChecked()) {
            MesajDialog::bilgi(
                this, QString::fromUtf8("Kurtarma Ayarları"),
                QString::fromUtf8(
                    "Ayarlar kaydedildi.\n\nGörsel kurtarma menüsü kapatıldı. "
                    "Bundan sonraki kurtarma açılışlarında metin tabanlı menü "
                    "kullanılacak. Bu değişikliği geri almak için ayarları "
                    "yeniden açıp 'Görsel kurtarma menüsünü kullan' "
                    "seçeneğini işaretleyin."));
        } else {
            MesajDialog::bilgi(
                this, QString::fromUtf8("Kurtarma Ayarları"),
                QString::fromUtf8(
                    "Ayarlar kaydedildi.\n\nHata mesajı ve yönlendirme "
                    "seçenekleri sonraki açılışlarda geçerli olur."));
        }
    }

private:
    QLabel *m_infoLbl;
    QCheckBox *m_cbGrafik;
    QCheckBox *m_cbOtomatik;
    QCheckBox *m_cbTanilama;
    QLineEdit *m_msgEdit;
    QPushButton *m_saveBtn;
    OutputBox *m_console;
};

// ------------------------------------------------------------------------------
// ANA SAYFA
// ------------------------------------------------------------------------------
class HomePage : public QWidget {
public:
    explicit HomePage(MainWindow *win)
        : QWidget(win), m_win(win), m_reportBtn(nullptr), m_cols(0)
    {
        QVBoxLayout *lay = new QVBoxLayout(this);
        lay->setContentsMargins(0, 0, 0, 0);
        lay->setSpacing(14);
        if (m_win->hataMod()) lay->addWidget(createErrorBanner());
        QLabel *title = new QLabel(QString::fromUtf8("Ne yapmak istersiniz?"));
        title->setObjectName("homeTitle");
        lay->addWidget(title);
        QString subText = m_win->hataMod()
            ? QString::fromUtf8(
                  "Sisteminiz beklenmedik bir hatayla karşılaştı. "
                  "Sorunu incelemek veya onarmak için bir araç seçin.")
            : QString::fromUtf8(
                  "Meles OS kurtarma araçlarından birini seçin. "
                  "Tüm işlemler fare veya klavyeyle kullanılabilir.");
        QLabel *subtitle = new QLabel(subText);
        subtitle->setObjectName("homeSubtitle");
        subtitle->setWordWrap(true);
        lay->addWidget(subtitle);

        QScrollArea *scroll = new QScrollArea();
        scroll->setObjectName("pageScroll");
        scroll->setWidgetResizable(true);
        scroll->setFrameShape(QFrame::NoFrame);
        QWidget *content = new QWidget();
        content->setObjectName("pageContent");
        QVBoxLayout *cl = new QVBoxLayout(content);
        cl->setContentsMargins(2, 2, 2, 8);
        cl->setSpacing(0);
        cl->addStretch(1);
        QHBoxLayout *row = new QHBoxLayout();
        row->addStretch(1);
        m_gridContainer = new QWidget();
        m_gridContainer->setObjectName("gridContainer");
        m_gridContainer->setMaximumWidth(1240);
        m_gridContainer->setSizePolicy(QSizePolicy::Expanding,
                                       QSizePolicy::Preferred);
        m_grid = new QGridLayout(m_gridContainer);
        m_grid->setContentsMargins(0, 0, 0, 0);
        m_grid->setHorizontalSpacing(18);
        m_grid->setVerticalSpacing(18);
        row->addWidget(m_gridContainer, 10);
        row->addStretch(1);
        cl->addLayout(row);
        cl->addStretch(1);
        scroll->setWidget(content);
        lay->addWidget(scroll, 1);

        m_defs = {
            {"repair", QString::fromUtf8("Sistem Onarımı"),
             QString::fromUtf8("Paketleri, initramfs'i ve GRUB "
                               "önyükleyicisini onarın."),
             "emblem-system", "S", "#7c5cff"},
            {"backup", QString::fromUtf8("Veri Yedekleme"),
             QString::fromUtf8("Kullanıcı dosyalarınızı güvenli bir konuma "
                               "yedekleyin."),
             "document-save", "Y", "#2ea8a0"},
            {"disks", QString::fromUtf8("Diskler ve Bölümler"),
             QString::fromUtf8("Diskleri, bölümleri ve bağlama noktalarını "
                               "inceleyin."),
             "drive-harddisk", "D", "#3b82f6"},
            {"diagnostics", QString::fromUtf8("Hata Tespiti"),
             QString::fromUtf8("Sistem günlüklerini, servisleri ve disk "
                               "sağlığını inceleyin."),
             "dialog-warning", "!", "#d8962a"},
            {"grub", QString::fromUtf8("GRUB Ayarları"),
             QString::fromUtf8("Açılış süresi, varsayılan girdi ve önyükleyici "
                               "onarımı."),
             "preferences-desktop", "G", "#a85cf0"},
            {"settings", QString::fromUtf8("Kurtarma Ayarları"),
             QString::fromUtf8("Hata mesajı, görsel menü ve otomatik "
                               "yönlendirme."),
             "preferences-other", "A", "#d65c9a"},
            {"terminal", QString::fromUtf8("Terminal"),
             QString::fromUtf8("Kök yetkili komut satırı terminali açın."),
             "utilities-terminal", ">", "#22c55e"},
        };
        for (const CardDef &def : m_defs) {
            CardButton *card = new CardButton(
                def.title, def.desc, def.icon, def.letter,
                QColor(def.color), m_gridContainer);
            const QString key = def.key;
            connect(card, &QPushButton::clicked, this,
                    [this, key](bool) { m_win->openPage(key); });
            m_cards.insert(key, card);
            m_homeCards.append(card);
        }
        relayout(3);
    }

    void setBusy(bool busy)
    {
        for (CardButton *card : m_homeCards) card->setEnabled(!busy);
        if (m_reportBtn) m_reportBtn->setEnabled(!busy);
    }

protected:
    void resizeEvent(QResizeEvent *event) override
    {
        if (!m_cards.isEmpty()) {
            int width = event->size().width();
            int cols = width >= 820 ? 3 : (width >= 560 ? 2 : 1);
            relayout(cols);
        }
        QWidget::resizeEvent(event);
    }

private:
    struct CardDef {
        QString key, title, desc, icon, letter, color;
    };

    QWidget *createErrorBanner()
    {
        QFrame *banner = new QFrame(this);
        banner->setObjectName("errorBanner");
        QHBoxLayout *hl = new QHBoxLayout(banner);
        hl->setContentsMargins(20, 16, 20, 16);
        hl->setSpacing(16);
        QLabel *icon = new QLabel("!");
        icon->setObjectName("errorIcon");
        icon->setFixedSize(40, 40);
        icon->setAlignment(Qt::AlignCenter);
        QVBoxLayout *v = new QVBoxLayout();
        v->setSpacing(4);
        QLabel *t = new QLabel(QString::fromUtf8(
            "Sistem bir hatayla karşılaştı"));
        t->setObjectName("errorTitle");
        QLabel *msg = new QLabel(m_win->hataMesaj());
        msg->setObjectName("errorMessage");
        msg->setWordWrap(true);
        QLabel *s = new QLabel(QString::fromUtf8(
            "Bilgisayarınız güvenli kurtarma ortamına yönlendirildi. "
            "Sorunu incelemek ve onarmak için aşağıdaki araçları "
            "kullanabilirsiniz."));
        s->setObjectName("errorSub");
        s->setWordWrap(true);
        v->addWidget(t);
        v->addWidget(msg);
        v->addWidget(s);
        m_reportBtn = makeBtn(QString::fromUtf8("Hata Raporunu Görüntüle"),
                              "secondaryBtn");
        connect(m_reportBtn, &QPushButton::clicked, this,
                [this](bool) { m_win->openBootReport(); });
        hl->addWidget(icon, 0, Qt::AlignTop);
        hl->addLayout(v, 1);
        hl->addWidget(m_reportBtn, 0, Qt::AlignVCenter);
        return banner;
    }

    void relayout(int cols)
    {
        if (cols == m_cols) return;
        while (QLayoutItem *item = m_grid->takeAt(0)) delete item;
        for (int i = 0; i < m_defs.size(); ++i) {
            const QString key = m_defs.at(i).key;
            m_grid->addWidget(m_cards.value(key), i / cols, i % cols);
        }
        for (int col = 0; col < 3; ++col)
            m_grid->setColumnStretch(col, col < cols ? 1 : 0);
        m_cols = cols;
    }

    MainWindow *m_win;
    QList<CardDef> m_defs;
    QMap<QString, CardButton *> m_cards;
    QList<CardButton *> m_homeCards;
    QGridLayout *m_grid;
    QWidget *m_gridContainer;
    QPushButton *m_reportBtn;
    int m_cols;
};

// ------------------------------------------------------------------------------
// BSOD BENZERİ HATA EKRANI (MOR-MAVİ TEMA)
// Kernel panic, OOM, aşırı RAM/CPU yükü ve test uygulamasında gösterilir;
// ardından Meles Ayarlar ve Kurtarma Menüsü'ne yönlendirir.
// ------------------------------------------------------------------------------
class BsodPage : public QWidget {
public:
    BsodPage(QWidget *parent, MainWindow *win, int seconds)
        : QWidget(parent), m_win(win), m_left(seconds), m_timer(nullptr)
    {
        setObjectName("bsodPage");
        setAttribute(Qt::WA_StyledBackground, true);
        QVBoxLayout *lay = new QVBoxLayout(this);
        lay->setContentsMargins(84, 58, 84, 46);
        lay->setSpacing(16);

        QFrame *bsodAccent = new QFrame(this);
        bsodAccent->setFixedSize(64, 6);
        bsodAccent->setStyleSheet(
            "background: #7dd3fc; border-radius: 3px; border: none;");
        lay->addWidget(bsodAccent, 0, Qt::AlignLeft);

        QLabel *title = new QLabel(QString::fromUtf8(
            "Bilgisayarınızda bir hata oluştu"));
        title->setObjectName("bsodTitle");
        title->setWordWrap(true);
        lay->addWidget(title);

        QLabel *msg = new QLabel(win->bsodMesaj());
        msg->setObjectName("bsodMessage");
        msg->setWordWrap(true);
        msg->setTextInteractionFlags(Qt::TextSelectableByMouse);
        lay->addWidget(msg);

        QFrame *box = new QFrame(this);
        box->setObjectName("bsodBox");
        QVBoxLayout *bl = new QVBoxLayout(box);
        bl->setContentsMargins(24, 18, 24, 18);
        bl->setSpacing(8);
        QLabel *detailTitle = new QLabel(QString::fromUtf8("HATA AYRINTILARI"));
        detailTitle->setObjectName("bsodDetailTitle");
        bl->addWidget(detailTitle);
        QString detay = win->bsodDetay();
        if (detay.isEmpty()) {
            detay = QString::fromUtf8(
                "Sistem günlükleri ve ayrıntılı hata raporu kurtarma "
                "menüsündeki Hata Tespiti bölümünde incelenebilir.");
        }
        QLabel *detail = new QLabel(detay);
        detail->setObjectName("bsodDetail");
        detail->setWordWrap(true);
        detail->setTextInteractionFlags(Qt::TextSelectableByMouse);
        bl->addWidget(detail);
        QLabel *code = new QLabel(QString::fromUtf8("Hata kodu: %1")
                                      .arg(win->bsodKod()));
        code->setObjectName("bsodCode");
        code->setTextInteractionFlags(Qt::TextSelectableByMouse);
        bl->addWidget(code);
        lay->addWidget(box);

        QLabel *info = new QLabel(QString::fromUtf8(
            "Sisteminizi korumak için kurtarma ortamına yönlendiriliyorsunuz. "
            "Bilgisayarınız kısa süre içinde Meles Ayarlar ve Kurtarma "
            "Menüsü'nde açılacak."));
        info->setObjectName("bsodInfo");
        info->setWordWrap(true);
        lay->addWidget(info);
        lay->addStretch(1);

        QHBoxLayout *row = new QHBoxLayout();
        row->setSpacing(16);
        QLabel *count = new QLabel();
        count->setObjectName("bsodCount");
        row->addWidget(count);
        row->addStretch(1);
        QPushButton *btn = new QPushButton(QString::fromUtf8(
            "Kurtarma Menüsüne Git"));
        btn->setObjectName("bsodBtn");
        btn->setCursor(Qt::PointingHandCursor);
        btn->setDefault(true);
        connect(btn, &QPushButton::clicked, this, [this](bool) {
            if (m_timer) m_timer->stop();
            m_win->leaveBsod();
        });
        row->addWidget(btn, 0, Qt::AlignVCenter);
        lay->addLayout(row);

        auto refreshCount = [this, count]() {
            if (m_left > 0) {
                count->setText(QString::fromUtf8(
                    "%1 saniye içinde kurtarma menüsüne yönlendirilecek...")
                                   .arg(m_left));
            } else if (m_left == 0 && m_timer) {
                count->setText(QString::fromUtf8(
                    "Kurtarma menüsü açılıyor..."));
            } else {
                count->setText(QString::fromUtf8(
                    "Devam etmek için 'Kurtarma Menüsüne Git' düğmesine basın."));
            }
        };
        refreshCount();
        if (seconds > 0) {
            m_timer = new QTimer(this);
            m_timer->setInterval(1000);
            connect(m_timer, &QTimer::timeout, this,
                    [this, refreshCount]() {
                        if (m_left > 0) m_left--;
                        refreshCount();
                        if (m_left <= 0) {
                            if (m_timer) m_timer->stop();
                            m_win->leaveBsod();
                        }
                    });
            m_timer->start();
        }
    }

    void durdur()
    {
        if (m_timer) m_timer->stop();
    }

protected:
    void mousePressEvent(QMouseEvent *event) override
    {
        if (event->button() == Qt::LeftButton) {
            if (m_timer) m_timer->stop();
            m_win->leaveBsod();
            return;
        }
        QWidget::mousePressEvent(event);
    }

private:
    MainWindow *m_win;
    int m_left;
    QTimer *m_timer;
};

// ------------------------------------------------------------------------------
// SUBPAGE YÖNTEMLERİ
// ------------------------------------------------------------------------------
void SubPage::setBusy(bool busy)
{
    m_busy = busy;
    const QList<QWidget *> children = findChildren<QWidget *>();
    for (QWidget *w : children) {
        if (qobject_cast<QPushButton *>(w) ||
            qobject_cast<QCheckBox *>(w) ||
            qobject_cast<QComboBox *>(w) ||
            qobject_cast<QLineEdit *>(w) ||
            qobject_cast<QSpinBox *>(w) ||
            qobject_cast<QListWidget *>(w) ||
            qobject_cast<QTableWidget *>(w)) {
            w->setEnabled(!busy);
        }
    }
    m_backBtn->setEnabled(!busy);
    if (!busy) updateStates();
}

bool SubPage::blocked() const
{
    return m_busy || (m_win && m_win->busy());
}

void SubPage::runOrWarn(OutputBox *console, const QStringList &args,
                        std::function<void(int, const QString &)> cb)
{
    m_win->runProcess(console, args, cb);
}

OutputBox *SubPage::makeConsole(int minHeight, int stretch)
{
    OutputBox *box = new OutputBox(minHeight, m_content);
    box->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
    m_body->addWidget(box, stretch);
    return box;
}

QFrame *SubPage::makePanel(QVBoxLayout *&lay)
{
    QFrame *frame = new QFrame(m_content);
    frame->setObjectName("panel");
    lay = new QVBoxLayout(frame);
    lay->setContentsMargins(18, 12, 18, 12);
    lay->setSpacing(6);
    return frame;
}

void SubPage::scrollTop()
{
    m_scroll->verticalScrollBar()->setValue(0);
}

void SubPage::showErrorBox(const QString &title, int code,
                           const QString &message, const QString &fallback)
{
    QString detail = message.isEmpty() ? fallback : message;
    MesajDialog::bilgi(
        this, title,
        QString::fromUtf8(
            "%1\n\nÇıkış kodu: %2\nAyrıntılar için işlem günlüğünü "
            "inceleyin:\n/var/log/meles-kurtarma.log")
            .arg(detail).arg(code));
}

// ------------------------------------------------------------------------------
// ANA PENCERE YÖNTEMLERİ
// ------------------------------------------------------------------------------
MainWindow::MainWindow(bool hataMod, bool bsodMod)
    : m_busy(false), m_hataMod(hataMod), m_bsodMod(bsodMod),
      m_headerWidget(nullptr), m_footerWidget(nullptr),
      m_stack(nullptr), m_bsod(nullptr), m_home(nullptr),
      m_repair(nullptr), m_backup(nullptr), m_disks(nullptr),
      m_diagnostics(nullptr), m_grub(nullptr), m_settings(nullptr),
      m_reportBtn(nullptr), m_btnMetin(nullptr), m_btnNormal(nullptr),
      m_btnReboot(nullptr), m_btnPower(nullptr), m_clockLbl(nullptr),
      m_currentKey("home"), m_activeProc(nullptr), m_terminalProc(nullptr),
      m_activeConsole(nullptr), m_decoder(nullptr)
{
    setWindowTitle(QString::fromUtf8(kMenuAdi));
    setMinimumSize(760, 560);
    setWindowFlags(Qt::Window | Qt::FramelessWindowHint);
    m_ayar = readAyar();
    m_hataMesaj = m_ayar.value("hata_mesaji");
    if (m_hataMesaj.isEmpty())
        m_hataMesaj = QString::fromUtf8(kDefaultMsg);

    m_bsodMesaj = QString::fromUtf8(qgetenv("MELES_KURTARMA_BSOD_MESAJ"));
    if (m_bsodMesaj.trimmed().isEmpty())
        m_bsodMesaj = m_hataMesaj;
    m_bsodKod = QString::fromUtf8(qgetenv("MELES_KURTARMA_BSOD_KOD"));
    if (m_bsodKod.trimmed().isEmpty())
        m_bsodKod = QString::fromUtf8("MELES_SISTEM_HATASI");
    m_bsodDetay = QString::fromUtf8(qgetenv("MELES_KURTARMA_BSOD_DETAY"));
    if (m_bsodDetay.trimmed().isEmpty()) {
        const QString rapor = findBootReport();
        if (!rapor.isEmpty()) {
            QFile rf(rapor);
            if (rf.open(QIODevice::ReadOnly)) {
                QString metin = QString::fromUtf8(rf.read(4096));
                rf.close();
                QStringList satirlar = metin.split('\n');
                while (satirlar.size() > 14) satirlar.removeLast();
                m_bsodDetay = satirlar.join("\n").trimmed();
            }
        }
    }

    QWidget *central = new QWidget();
    central->setObjectName("root");
    setCentralWidget(central);
    QVBoxLayout *root = new QVBoxLayout(central);
    root->setContentsMargins(34, 20, 34, 16);
    root->setSpacing(14);
    m_headerWidget = new QWidget(central);
    QHBoxLayout *headerLay = createHeader();
    headerLay->setContentsMargins(0, 0, 0, 0);
    m_headerWidget->setLayout(headerLay);
    root->addWidget(m_headerWidget);

    m_stack = new QStackedWidget();
    int bsodSeconds = 8;
    QByteArray sureEnv = qgetenv("MELES_KURTARMA_BSOD_SURESI");
    if (!sureEnv.isEmpty()) {
        bool ok = false;
        int sure = QString::fromUtf8(sureEnv).toInt(&ok);
        if (ok) {
            if (sure < 0) sure = 0;
            if (sure > 120) sure = 120;
            bsodSeconds = sure;
        }
    }
    m_bsod = new BsodPage(this, this, bsodMod ? bsodSeconds : 0);
    m_repair = new RepairPage(this);
    m_backup = new BackupPage(this);
    m_disks = new DisksPage(this);
    m_diagnostics = new DiagnosticsPage(this);
    m_grub = new GrubPage(this);
    m_settings = new SettingsPage(this);
    m_pages.insert("repair", m_repair);
    m_pages.insert("backup", m_backup);
    m_pages.insert("disks", m_disks);
    m_pages.insert("diagnostics", m_diagnostics);
    m_pages.insert("grub", m_grub);
    m_pages.insert("settings", m_settings);

    m_home = new HomePage(this);
    m_stack->addWidget(m_bsod);
    m_stack->addWidget(m_home);
    m_stack->addWidget(m_repair);
    m_stack->addWidget(m_backup);
    m_stack->addWidget(m_disks);
    m_stack->addWidget(m_diagnostics);
    m_stack->addWidget(m_grub);
    m_stack->addWidget(m_settings);
    root->addWidget(m_stack, 1);

    m_footerWidget = new QWidget(central);
    QHBoxLayout *footerLay = createFooter();
    footerLay->setContentsMargins(0, 0, 0, 0);
    m_footerWidget->setLayout(footerLay);
    root->addWidget(m_footerWidget);

    QTimer *timer = new QTimer(this);
    connect(timer, &QTimer::timeout, this, [this]() { updateClock(); });
    timer->start(15000);
    updateClock();
    if (bsodMod) {
        m_headerWidget->hide();
        m_footerWidget->hide();
        m_stack->setCurrentWidget(m_bsod);
        m_currentKey = "bsod";
    } else {
        showHome();
    }
}

QHBoxLayout *MainWindow::createHeader()
{
    QHBoxLayout *hdr = new QHBoxLayout();
    hdr->setSpacing(14);
    QPixmap logoPm = findLogoPixmap(54);
    if (!logoPm.isNull()) {
        QLabel *logo = new QLabel();
        logo->setPixmap(logoPm);
        logo->setFixedSize(54, 54);
        logo->setAlignment(Qt::AlignCenter);
        hdr->addWidget(logo);
    } else {
        hdr->addWidget(new IconBadge("meles-logo", "M", QColor("#7b3fe4"),
                                     54, this));
    }
    QVBoxLayout *titleCol = new QVBoxLayout();
    titleCol->setSpacing(0);
    QLabel *small = new QLabel(QString::fromUtf8("KURTARMA SİSTEMİ"));
    small->setObjectName("brandSmall");
    QLabel *big = new QLabel(QString::fromUtf8(kMenuAdi));
    big->setObjectName("brandTitle");
    titleCol->addWidget(small);
    titleCol->addWidget(big);
    hdr->addLayout(titleCol);
    hdr->addStretch(1);
    bool canli = m_ayar.value("canli") == "1";
    QString fw = m_ayar.value("firmware", "bios").toLower();
    QString ortam = canli ? QString::fromUtf8("Canlı Medya")
                          : QString::fromUtf8("Kurulu Sistem");
    QString firmware = fw == "uefi" ? "UEFI"
                     : (fw == "bios" ? "BIOS" : fw.toUpper());
    QLabel *pill = new QLabel(QString::fromUtf8("%1  •  %2")
                                  .arg(ortam, firmware));
    pill->setObjectName("statusPill");
    hdr->addWidget(pill, 0, Qt::AlignVCenter);
    m_clockLbl = new QLabel();
    m_clockLbl->setObjectName("statusPill");
    hdr->addWidget(m_clockLbl, 0, Qt::AlignVCenter);
    return hdr;
}

void MainWindow::updateClock()
{
    m_clockLbl->setText(QDateTime::currentDateTime().toString("HH:mm"));
}

QHBoxLayout *MainWindow::createFooter()
{
    QHBoxLayout *row = new QHBoxLayout();
    row->setSpacing(10);
    QLabel *hint = new QLabel(QString::fromUtf8(
        "Meles Ayarlar ve Kurtarma Menüsü  •  Fare veya klavyeyle kullanılabilir"));
    hint->setObjectName("footerHint");
    row->addWidget(hint);
    row->addStretch(1);
    m_btnMetin = makeBtn(QString::fromUtf8("Metin Menüsü"), "secondaryBtn");
    connect(m_btnMetin, &QPushButton::clicked, this,
            [this](bool) { actionText(); });
    m_btnNormal = makeBtn(QString::fromUtf8("Normal Açılış"), "secondaryBtn");
    connect(m_btnNormal, &QPushButton::clicked, this,
            [this](bool) { actionNormal(); });
    m_btnReboot = makeBtn(QString::fromUtf8("Yeniden Başlat"),
                          "secondaryBtn");
    connect(m_btnReboot, &QPushButton::clicked, this,
            [this](bool) { actionReboot(); });
    m_btnPower = makeBtn(QString::fromUtf8("Kapat"), "dangerBtn");
    connect(m_btnPower, &QPushButton::clicked, this,
            [this](bool) { actionPower(); });
    m_footerButtons << m_btnMetin << m_btnNormal << m_btnReboot << m_btnPower;
    for (QPushButton *btn : m_footerButtons) row->addWidget(btn);
    return row;
}

void MainWindow::showHome()
{
    if (m_busy) return;
    if (m_headerWidget) m_headerWidget->show();
    if (m_footerWidget) m_footerWidget->show();
    m_stack->setCurrentWidget(m_home);
    m_currentKey = "home";
}

void MainWindow::leaveBsod()
{
    if (m_busy) return;
    if (m_bsod) m_bsod->durdur();
    showHome();
}

void MainWindow::openPage(const QString &key)
{
    if (m_busy) return;
    if (key == "terminal") {
        openTerminal();
        return;
    }
    if (!m_pages.contains(key)) return;
    SubPage *page = m_pages.value(key);
    m_stack->setCurrentWidget(page);
    m_currentKey = key;
    page->scrollTop();
    page->onShow();
}

// Kurtarma ortamında kök yetkili terminal açar. Görsel menü terminal
// çalıştığı sürece gizlenir; terminal kapanınca menü geri gelir.
void MainWindow::openTerminal()
{
    if (m_busy || m_terminalProc) return;

    auto bul = [](const QStringList &adlar) -> QString {
        for (const QString &ad : adlar) {
            QString yol = QStandardPaths::findExecutable(ad);
            if (!yol.isEmpty()) return yol;
        }
        return QString();
    };

    QString program;
    QStringList args;
    QString xterm = QStandardPaths::findExecutable("xterm");
    if (!xterm.isEmpty()) {
        program = xterm;
        args << "-fa" << "DejaVu Sans Mono" << "-fs" << "11"
             << "-bg" << "#140a26" << "-fg" << "#eadfff"
             << "-geometry" << "120x36+60+40"
             << "-title" << QString::fromUtf8("Meles Kurtarma Terminali")
             << "-e" << "/bin/bash" << "-l";
    } else {
        QString term = bul({"xfce4-terminal", "lxterminal", "qterminal",
                            "konsole", "gnome-terminal"});
        if (term.isEmpty()) {
            MesajDialog::bilgi(
                this, QString::fromUtf8("Terminal"),
                QString::fromUtf8(
                    "Terminal uygulaması bulunamadı.\n\n"
                    "Metin menüsündeki 'Root terminale geç' seçeneğini "
                    "kullanabilirsiniz."));
            return;
        }
        program = term;
        QString base = QFileInfo(term).fileName();
        if (base == "xfce4-terminal") {
            args << "--title=Meles Kurtarma Terminali"
                 << "--geometry=120x36"
                 << "--command=/bin/bash -l";
        } else if (base == "konsole") {
            args << "--title" << QString::fromUtf8("Meles Kurtarma Terminali")
                 << "--geometry" << "120x36+60+40"
                 << "-e" << "/bin/bash" << "-l";
        } else if (base == "gnome-terminal") {
            args << "--title=Meles Kurtarma Terminali"
                 << "--geometry=120x36+60+40"
                 << "--" << "/bin/bash" << "-l";
        } else if (base == "qterminal") {
            args << "--title" << QString::fromUtf8("Meles Kurtarma Terminali")
                 << "-e" << "/bin/bash" << "-l";
        } else {
            args << "-e" << "/bin/bash" << "-l";
        }
    }

    QProcess *proc = new QProcess(this);
    m_terminalProc = proc;
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("TERM", "xterm-256color");
    env.insert("COLORTERM", "truecolor");
    proc->setProcessEnvironment(env);
    setBusy(true);
    hide();

    auto geriAl = [this, proc]() {
        if (m_terminalProc != proc) return;
        m_terminalProc = nullptr;
        proc->deleteLater();
        showFullScreen();
        raise();
        activateWindow();
        setBusy(false);
    };
    connect(proc,
            static_cast<void (QProcess::*)(int, QProcess::ExitStatus)>(
                &QProcess::finished),
            this,
            [geriAl](int, QProcess::ExitStatus) { geriAl(); });
    connect(proc, &QProcess::errorOccurred, this,
            [this, proc](QProcess::ProcessError err) {
                if (err != QProcess::FailedToStart) return;
                if (m_terminalProc == proc) {
                    m_terminalProc = nullptr;
                    proc->deleteLater();
                    showFullScreen();
                    raise();
                    activateWindow();
                    setBusy(false);
                }
                MesajDialog::bilgi(
                    this, QString::fromUtf8("Terminal"),
                    QString::fromUtf8(
                        "Terminal başlatılamadı.\n\n"
                        "Metin menüsündeki 'Root terminale geç' seçeneğini "
                        "kullanabilirsiniz."));
            });
    proc->start(program, args);
}

void MainWindow::openBootReport()
{
    if (m_busy) return;
    openPage("diagnostics");
    DiagnosticsPage *diag = static_cast<DiagnosticsPage *>(
        m_pages.value("diagnostics"));
    if (diag) diag->showBootReport();
}

bool MainWindow::runProcess(OutputBox *console, const QStringList &args,
                            std::function<void(int, const QString &)> cb)
{
    if (m_busy) return false;
    m_activeConsole = console;
    m_activeCb = cb;
    m_outBuf.clear();
    console->clearOutput();
    QStringList quoted;
    for (const QString &arg : args) quoted << shellQuote(arg);
    console->appendLine("$ " + quoted.join(" "), QColor("#c9b3ff"), true);
    console->appendLine("");
    setBusy(true);

    QProcess *proc = new QProcess(this);
    m_activeProc = proc;
    m_decoder = QTextCodec::codecForName("UTF-8")->makeDecoder();
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert("LC_ALL", "C.UTF-8");
    proc->setProcessEnvironment(env);
    proc->setProcessChannelMode(QProcess::MergedChannels);

    connect(proc, &QProcess::readyReadStandardOutput, this,
            [this, proc]() {
                if (m_activeProc == proc) onChunk(proc);
            });
    typedef void (QProcess::*FinishedSig)(int, QProcess::ExitStatus);
    connect(proc, static_cast<FinishedSig>(&QProcess::finished), this,
            [this, proc](int code, QProcess::ExitStatus status) {
                if (m_activeProc != proc) return;
                onChunk(proc);
                QString msg;
                if (status != QProcess::NormalExit)
                    msg = QString::fromUtf8(
                        "İşlem beklenmedik biçimde sonlandı.");
                finishProcess(code, msg);
            });
    connect(proc, &QProcess::errorOccurred, this,
            [this, proc](QProcess::ProcessError err) {
                if (m_activeProc == proc &&
                    err == QProcess::FailedToStart) {
                    finishProcess(
                        -1, QString::fromUtf8("İşlem başlatılamadı: ") +
                                proc->errorString());
                }
            });
    proc->setProgram(g_islem);
    proc->setArguments(args);
    proc->start();
    return true;
}

void MainWindow::onChunk(QProcess *proc)
{
    if (!m_activeConsole || !m_decoder) return;
    QByteArray data = proc->readAllStandardOutput();
    if (data.isEmpty()) return;
    QString text = m_decoder->toUnicode(data);
    if (text.isEmpty()) return;
    m_outBuf += text;
    int idx = -1;
    while ((idx = m_outBuf.indexOf('\n')) >= 0) {
        QString line = m_outBuf.left(idx);
        m_outBuf.remove(0, idx + 1);
        appendColoredOutput(m_activeConsole, line);
    }
}

void MainWindow::finishProcess(int code, const QString &message)
{
    QProcess *proc = m_activeProc;
    m_activeProc = nullptr;
    if (proc) onChunk(proc);
    if (m_decoder) {
        delete m_decoder;
        m_decoder = nullptr;
    }
    if (m_activeConsole && !m_outBuf.isEmpty()) {
        QStringList kalanlar = m_outBuf.split('\n');
        for (const QString &line : kalanlar) {
            if (!line.isEmpty())
                appendColoredOutput(m_activeConsole, line);
        }
        m_outBuf.clear();
    }
    OutputBox *console = m_activeConsole;
    auto cb = m_activeCb;
    m_activeConsole = nullptr;
    m_activeCb = nullptr;
    if (console) {
        console->appendLine("");
        if (code == 0 && message.isEmpty()) {
            console->appendLine(QString::fromUtf8(
                "[İşlem başarıyla tamamlandı]"), QColor("#9df0b1"), true);
        } else {
            QString detail = message.isEmpty()
                ? QString::fromUtf8(
                      "İşlem hata koduyla bitti (çıkış kodu %1).").arg(code)
                : message;
            console->appendLine("[" + detail + "]", QColor("#ff9fb0"), true);
        }
    }
    if (proc) {
        proc->disconnect(this);
        proc->deleteLater();
    }
    setBusy(false);
    if (cb) cb(code, message);
}

void MainWindow::setBusy(bool busy)
{
    m_busy = busy;
    for (QPushButton *btn : m_footerButtons) btn->setEnabled(!busy);
    m_home->setBusy(busy);
    for (SubPage *page : m_pages) page->setBusy(busy);
}

void MainWindow::writeResult(const QString &value)
{
    QFileInfo info(g_sonuc);
    QDir().mkpath(info.absolutePath());
    QFile file(g_sonuc);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        qWarning("Kurtarma sonuç dosyası yazılamadı: %s",
                 qPrintable(g_sonuc));
        return;
    }
    file.write(value.toUtf8());
    file.close();
}

void MainWindow::detachedBackend(const QString &command)
{
    QString code = "sleep 1; exec " + shellQuote(g_islem) + " " +
                   shellQuote(command) + " >/dev/null 2>&1";
    QProcess::startDetached("/bin/bash", QStringList() << "-c" << code,
                            "/", nullptr);
}

void MainWindow::quitUi()
{
    close();
    qApp->quit();
}

void MainWindow::actionText()
{
    if (m_busy) return;
    if (!MesajDialog::onay(
            this, QString::fromUtf8("Metin Menüsü"),
            QString::fromUtf8(
                "Metin tabanlı kurtarma menüsüne geçilsin mi?\n\n"
                "Görsel menü kapanır ve aynı kurtarma seçenekleri tty1 "
                "üzerinde metin olarak açılır."),
            QString::fromUtf8("Metin Menüsüne Geç")))
        return;
    writeResult("metin");
    quitUi();
}

void MainWindow::actionNormal()
{
    if (m_busy) return;
    if (!MesajDialog::onay(
            this, QString::fromUtf8("Normal Açılış"),
            QString::fromUtf8(
                "Kurtarma menüsünden çıkılıp normal grafik açılışa "
                "geçilsin mi?"),
            QString::fromUtf8("Normal Açılış")))
        return;
    writeResult("tamam");
    detachedBackend("normal-acilis");
    quitUi();
}

void MainWindow::doReboot(bool skipConfirm)
{
    if (m_busy) return;
    if (!skipConfirm) {
        if (!MesajDialog::onay(
                this, QString::fromUtf8("Yeniden Başlat"),
                QString::fromUtf8("Bilgisayar yeniden başlatılsın mı?"),
                QString::fromUtf8("Yeniden Başlat"),
                QString::fromUtf8("Vazgeç"), true))
            return;
    }
    writeResult("tamam");
    detachedBackend("yeniden-baslat");
    quitUi();
}

void MainWindow::actionReboot()
{
    doReboot(false);
}

void MainWindow::actionPower()
{
    if (m_busy) return;
    if (!MesajDialog::onay(
            this, QString::fromUtf8("Sistemi Kapat"),
            QString::fromUtf8("Bilgisayar kapatılsın mı?"),
            QString::fromUtf8("Kapat"), QString::fromUtf8("Vazgeç"), true))
        return;
    writeResult("tamam");
    detachedBackend("kapat");
    quitUi();
}

void MainWindow::closeEvent(QCloseEvent *event)
{
    if (m_busy) {
        event->ignore();
        return;
    }
    QMainWindow::closeEvent(event);
}

void MainWindow::keyPressEvent(QKeyEvent *event)
{
    if (m_currentKey == "bsod") {
        if (event->key() == Qt::Key_Return ||
            event->key() == Qt::Key_Enter ||
            event->key() == Qt::Key_Space) {
            leaveBsod();
        }
        return;
    }
    if (event->key() == Qt::Key_Escape && m_currentKey != "home" &&
        !m_busy) {
        showHome();
        return;
    }
    QMainWindow::keyPressEvent(event);
}

// ------------------------------------------------------------------------------
// GİRİŞ NOKTASI
// ------------------------------------------------------------------------------
int main(int argc, char *argv[])
{
    QByteArray islemEnv = qgetenv("MELES_KURTARMA_ISLEM");
    g_islem = islemEnv.isEmpty()
        ? QString("/usr/local/sbin/meles-kurtarma-islem.sh")
        : QString::fromUtf8(islemEnv);
    QByteArray sonucEnv = qgetenv("MELES_KURTARMA_SONUC");
    g_sonuc = sonucEnv.isEmpty()
        ? QString("/run/meles-kurtarma-sonuc")
        : QString::fromUtf8(sonucEnv);

    QApplication app(argc, argv);
    app.setStyle("Fusion");
    QIcon::setThemeName("Papirus-Dark");
#if QT_VERSION >= QT_VERSION_CHECK(5, 12, 0)
    QIcon::setFallbackThemeName("hicolor");
#endif
    QPalette pal = app.palette();
    pal.setColor(QPalette::Window, QColor("#1b0c31"));
    pal.setColor(QPalette::WindowText, QColor("#f1e8ff"));
    pal.setColor(QPalette::Base, QColor("#10081e"));
    pal.setColor(QPalette::AlternateBase, QColor("#1c0f33"));
    pal.setColor(QPalette::Text, QColor("#f1e8ff"));
    pal.setColor(QPalette::Button, QColor("#2a1450"));
    pal.setColor(QPalette::ButtonText, QColor("#f1e8ff"));
    pal.setColor(QPalette::Highlight, QColor("#8f5cf0"));
    pal.setColor(QPalette::HighlightedText, QColor("#ffffff"));
    pal.setColor(QPalette::ToolTipBase, QColor("#2a1450"));
    pal.setColor(QPalette::ToolTipText, QColor("#ffffff"));
#if QT_VERSION >= QT_VERSION_CHECK(5, 12, 0)
    pal.setColor(QPalette::PlaceholderText, QColor("#9c89ba"));
#endif
    app.setPalette(pal);
    app.setStyleSheet(QString::fromUtf8(kStyle));

    QByteArray bsodEnv = qgetenv("MELES_KURTARMA_BSOD");
    bool bsodMod = app.arguments().contains("--bsod") ||
                   (!bsodEnv.isEmpty() && bsodEnv != "0");
    bool hataMod = bsodMod || app.arguments().contains("--hata") ||
                   qgetenv("MELES_KURTARMA_HATA") == "1";
    MainWindow win(hataMod, bsodMod);
    win.showFullScreen();
    win.raise();
    win.activateWindow();
    return app.exec();
}
