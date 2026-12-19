#include "IconProvider.h"

#include <QFileInfo>
#include <QIcon>
#include <QPainter>
#include <QPixmap>
#include <QUrl>

namespace krane {

QMutex IconProvider::s_mutex;
QHash<QString, QPixmap> IconProvider::s_runtimePixmaps;

IconProvider::IconProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

void IconProvider::registerPixmap(const QString &key, const QPixmap &pixmap)
{
    if (key.isEmpty() || pixmap.isNull()) return;
    QMutexLocker lock(&s_mutex);
    // Cap cached runtime tray pixmaps so memory stays bounded on 4 GB ARM devices
    if (s_runtimePixmaps.size() > 64 && !s_runtimePixmaps.contains(key)) {
        s_runtimePixmaps.erase(s_runtimePixmaps.begin());
    }
    s_runtimePixmaps.insert(key, pixmap);
}

void IconProvider::removePixmap(const QString &key)
{
    QMutexLocker lock(&s_mutex);
    s_runtimePixmaps.remove(key);
}

QPixmap IconProvider::requestPixmap(const QString &id, QSize *size, const QSize &requestedSize)
{
    const QSize target(
        requestedSize.width() > 0 ? requestedSize.width() : 48,
        requestedSize.height() > 0 ? requestedSize.height() : 48
    );

    const QString cleanId = id.section(QLatin1Char('?'), 0, 0);
    const QString decoded = QUrl::fromPercentEncoding(cleanId.toUtf8());

    // Runtime-registered pixmap (e.g. "sni:<id>")
    if (decoded.startsWith(QStringLiteral("sni:"))) {
        QMutexLocker lock(&s_mutex);
        const auto it = s_runtimePixmaps.constFind(decoded);
        if (it != s_runtimePixmaps.constEnd() && !it->isNull()) {
            const QPixmap scaled = it->scaled(target, Qt::KeepAspectRatio, Qt::SmoothTransformation);
            if (size) *size = scaled.size();
            return scaled;
        }
    }

    // Direct filesystem icon path
    if (decoded.startsWith(QLatin1Char('/')) && QFileInfo::exists(decoded)) {
        QIcon fileIcon(decoded);
        QPixmap pm = fileIcon.pixmap(target);
        if (!pm.isNull()) {
            if (size) *size = pm.size();
            return pm;
        }
    }

    // Standard XDG icon theme lookup with common fallback aliases
    QIcon icon = QIcon::fromTheme(decoded);
    if (icon.isNull() && decoded.contains(QLatin1Char('.'))) {
        icon = QIcon::fromTheme(decoded.section(QLatin1Char('.'), -1).toLower());
    }
    if (icon.isNull()) {
        icon = QIcon::fromTheme(QStringLiteral("application-x-executable"));
    }

    QPixmap pm = icon.pixmap(target);
    if (pm.isNull()) {
        pm = renderFallbackGlyph(decoded, target);
    }

    if (size) *size = pm.size();
    return pm;
}

QPixmap IconProvider::renderFallbackGlyph(const QString &name, const QSize &target)
{
    QPixmap pm(target);
    pm.fill(Qt::transparent);

    QPainter painter(&pm);
    painter.setRenderHint(QPainter::Antialiasing, true);

    painter.setBrush(QColor(QStringLiteral("#263238")));
    painter.setPen(QColor(255, 255, 255, 35));
    const qreal radius = target.width() * 0.22;
    painter.drawRoundedRect(QRectF(1, 1, target.width() - 2, target.height() - 2), radius, radius);

    const QString letter = name.isEmpty()
        ? QStringLiteral("?")
        : name.left(1).toUpper();

    QFont font = painter.font();
    font.setPixelSize(qMax(10, static_cast<int>(target.height() * 0.45)));
    font.setWeight(QFont::DemiBold);
    painter.setFont(font);
    painter.setPen(QColor(QStringLiteral("#E2E8F0")));
    painter.drawText(pm.rect(), Qt::AlignCenter, letter);

    return pm;
}

} // namespace krane
