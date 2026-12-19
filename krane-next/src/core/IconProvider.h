#pragma once

#include <QHash>
#include <QMutex>
#include <QPixmap>
#include <QQuickImageProvider>
#include <QString>

namespace krane {

class IconProvider : public QQuickImageProvider {
public:
    IconProvider();

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override;

    // Thread-safe registration of runtime pixmaps (e.g. StatusNotifierItem IconPixmap).
    static void registerPixmap(const QString &key, const QPixmap &pixmap);
    static void removePixmap(const QString &key);

private:
    static QPixmap renderFallbackGlyph(const QString &name, const QSize &target);

    static QMutex s_mutex;
    static QHash<QString, QPixmap> s_runtimePixmaps;
};

} // namespace krane
