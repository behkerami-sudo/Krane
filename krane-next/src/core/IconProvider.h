#pragma once

#include <QQuickImageProvider>
#include <QString>

namespace krane {

class IconProvider : public QQuickImageProvider {
public:
    IconProvider();

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override;

private:
    static QPixmap renderFallbackGlyph(const QString &name, const QSize &target);
};

} // namespace krane
