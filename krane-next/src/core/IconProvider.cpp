#include "IconProvider.h"

#include <QFileInfo>
#include <QIcon>
#include <QPainter>
#include <QPixmap>
#include <QUrl>

namespace krane {

IconProvider::IconProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

QPixmap IconProvider::requestPixmap(const QString &id, QSize *size, const QSize &requestedSize)
{
    const QSize target(
        requestedSize.width() > 0 ? requestedSize.width() : 48,
        requestedSize.height() > 0 ? requestedSize.height() : 48
    );

    const QString decoded = QUrl::fromPercentEncoding(id.toUtf8());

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
