#pragma once

#include <array>
#include <cctype>
#include <cmath>
#include <string>
#include <string_view>

namespace krane::utils {

// Minimal recursive-descent arithmetic evaluator with recursion guard
// (used by Command Palette `= 12 * (4+3)` and unit-tested standalone).
class MathEvaluator {
public:
    static constexpr int kMaxDepth = 64;

    static bool evaluate(std::string_view expr, double &outResult)
    {
        MathEvaluator eval(expr);
        eval.skipWs();
        if (eval.m_pos >= eval.m_expr.size()) {
            return false;
        }
        bool ok = true;
        const double v = eval.parseAddSub(ok, 0);
        eval.skipWs();
        if (!ok || eval.m_pos != eval.m_expr.size() || !std::isfinite(v)) {
            return false;
        }
        outResult = v;
        return true;
    }

private:
    explicit MathEvaluator(std::string_view expr) : m_expr(expr) {}

    void skipWs()
    {
        while (m_pos < m_expr.size() && std::isspace(static_cast<unsigned char>(m_expr[m_pos]))) {
            ++m_pos;
        }
    }

    double parseAddSub(bool &ok, int depth)
    {
        if (depth > kMaxDepth) { ok = false; return 0.0; }
        double v = parseMulDiv(ok, depth + 1);
        while (ok) {
            skipWs();
            if (m_pos < m_expr.size() && m_expr[m_pos] == '+') {
                ++m_pos;
                v += parseMulDiv(ok, depth + 1);
            } else if (m_pos < m_expr.size() && m_expr[m_pos] == '-') {
                ++m_pos;
                v -= parseMulDiv(ok, depth + 1);
            } else {
                break;
            }
        }
        return v;
    }

    double parseMulDiv(bool &ok, int depth)
    {
        if (depth > kMaxDepth) { ok = false; return 0.0; }
        double v = parseUnary(ok, depth + 1);
        while (ok) {
            skipWs();
            if (m_pos < m_expr.size() && m_expr[m_pos] == '*') {
                ++m_pos;
                v *= parseUnary(ok, depth + 1);
            } else if (m_pos < m_expr.size() && m_expr[m_pos] == '/') {
                ++m_pos;
                const double denom = parseUnary(ok, depth + 1);
                if (denom == 0.0) { ok = false; return 0.0; }
                v /= denom;
            } else if (m_pos < m_expr.size() && m_expr[m_pos] == '%') {
                ++m_pos;
                const double denom = parseUnary(ok, depth + 1);
                if (denom == 0.0) { ok = false; return 0.0; }
                v = std::fmod(v, denom);
            } else {
                break;
            }
        }
        return v;
    }

    double parseUnary(bool &ok, int depth)
    {
        if (depth > kMaxDepth) { ok = false; return 0.0; }
        skipWs();
        if (m_pos < m_expr.size() && m_expr[m_pos] == '-') {
            ++m_pos;
            return -parseUnary(ok, depth + 1);
        }
        if (m_pos < m_expr.size() && m_expr[m_pos] == '+') {
            ++m_pos;
            return parseUnary(ok, depth + 1);
        }
        return parsePower(ok, depth + 1);
    }

    double parsePower(bool &ok, int depth)
    {
        if (depth > kMaxDepth) { ok = false; return 0.0; }
        double base = parsePrimary(ok, depth + 1);
        skipWs();
        if (ok && m_pos < m_expr.size() && m_expr[m_pos] == '^') {
            ++m_pos;
            const double exp = parseUnary(ok, depth + 1);
            base = std::pow(base, exp);
        }
        return base;
    }

    double parsePrimary(bool &ok, int depth)
    {
        if (depth > kMaxDepth) { ok = false; return 0.0; }
        skipWs();
        if (m_pos < m_expr.size() && m_expr[m_pos] == '(') {
            ++m_pos;
            const double v = parseAddSub(ok, depth + 1);
            skipWs();
            if (m_pos >= m_expr.size() || m_expr[m_pos] != ')') {
                ok = false;
                return 0.0;
            }
            ++m_pos;
            return v;
        }

        const std::size_t start = m_pos;
        bool hasDot = false;
        while (m_pos < m_expr.size()) {
            const char c = m_expr[m_pos];
            if (std::isdigit(static_cast<unsigned char>(c))) {
                ++m_pos;
            } else if (c == '.' && !hasDot) {
                hasDot = true;
                ++m_pos;
            } else {
                break;
            }
        }
        if (m_pos == start || (m_pos == start + 1 && m_expr[start] == '.')) {
            ok = false;
            return 0.0;
        }
        const std::string token(m_expr.substr(start, m_pos - start));
        try {
            std::size_t consumed = 0;
            const double val = std::stod(token, &consumed);
            if (consumed != token.size()) {
                ok = false;
                return 0.0;
            }
            return val;
        } catch (...) {
            ok = false;
            return 0.0;
        }
    }

    std::string_view m_expr;
    std::size_t m_pos = 0;
};

// Strips FreeDesktop Exec= field codes safely in a single pass so `%%f` becomes `%f`.
inline std::string stripDesktopFieldCodes(std::string_view execLine)
{
    std::string out;
    out.reserve(execLine.size());
    for (std::size_t i = 0; i < execLine.size(); ++i) {
        if (execLine[i] == '%' && i + 1 < execLine.size()) {
            const char next = execLine[i + 1];
            if (next == '%') {
                out.push_back('%');
                ++i;
                continue;
            }
            if (std::string_view("fFuUdDnNickvm").find(next) != std::string_view::npos) {
                ++i;
                continue;
            }
        }
        out.push_back(execLine[i]);
    }
    // Collapse redundant whitespace outside leading/trailing spaces
    std::string simplified;
    simplified.reserve(out.size());
    bool prevSpace = true;
    for (char c : out) {
        if (std::isspace(static_cast<unsigned char>(c))) {
            if (!prevSpace) {
                simplified.push_back(' ');
                prevSpace = true;
            }
        } else {
            simplified.push_back(c);
            prevSpace = false;
        }
    }
    if (!simplified.empty() && simplified.back() == ' ') {
        simplified.pop_back();
    }
    return simplified;
}

// Safely strips basic HTML/Pango notification markup (for Text.PlainText display)
// and decodes standard XML entities so body-markup never renders raw tags or injects HTML.
inline std::string sanitizeNotificationMarkup(std::string_view raw)
{
    std::string out;
    out.reserve(raw.size());
    bool inTag = false;
    std::string tag;

    for (std::size_t i = 0; i < raw.size(); ++i) {
        const char c = raw[i];
        if (c == '<') {
            inTag = true;
            tag.clear();
            continue;
        }
        if (inTag) {
            if (c == '>') {
                inTag = false;
                if (tag == "br" || tag == "br/" || tag == "br /") {
                    out.push_back('\n');
                }
            } else {
                if (tag.size() < 32) {
                    tag.push_back(static_cast<char>(std::tolower(static_cast<unsigned char>(c))));
                }
            }
            continue;
        }
        if (c == '&') {
            const std::size_t semi = raw.find(';', i + 1);
            if (semi != std::string_view::npos && semi - i <= 8) {
                const std::string_view ent = raw.substr(i + 1, semi - i - 1);
                if (ent == "amp") { out.push_back('&'); i = semi; continue; }
                if (ent == "lt") { out.push_back('<'); i = semi; continue; }
                if (ent == "gt") { out.push_back('>'); i = semi; continue; }
                if (ent == "quot") { out.push_back('"'); i = semi; continue; }
                if (ent == "apos") { out.push_back('\''); i = semi; continue; }
            }
        }
        out.push_back(c);
    }
    return out;
}

inline bool isValidHexColor(std::string_view color)
{
    if (color.size() != 7 && color.size() != 9) {
        return false;
    }
    if (color[0] != '#') {
        return false;
    }
    for (std::size_t i = 1; i < color.size(); ++i) {
        if (!std::isxdigit(static_cast<unsigned char>(color[i]))) {
            return false;
        }
    }
    return true;
}

inline bool isValidWallpaperFit(std::string_view fit)
{
    return fit == "crop" || fit == "fit" || fit == "stretch";
}

inline bool isValidRotation(std::string_view rotation)
{
    return rotation == "normal" || rotation == "left" || rotation == "right" || rotation == "inverted";
}

// X11 Coordinate Transformation Matrix (3x3 row-major) matching xrandr rotation
// so touchscreen taps align with the rotated Lenovo Chromebook Duet panel.
inline std::array<double, 9> touchMatrixForRotation(std::string_view rotation)
{
    if (rotation == "right") {
        // 90° clockwise
        return {0.0, 1.0, 0.0,
                -1.0, 0.0, 1.0,
                0.0, 0.0, 1.0};
    }
    if (rotation == "inverted") {
        // 180°
        return {-1.0, 0.0, 1.0,
                0.0, -1.0, 1.0,
                0.0, 0.0, 1.0};
    }
    if (rotation == "left") {
        // 90° counter-clockwise (270° clockwise)
        return {0.0, -1.0, 1.0,
                1.0, 0.0, 0.0,
                0.0, 0.0, 1.0};
    }
    // normal (0°)
    return {1.0, 0.0, 0.0,
            0.0, 1.0, 0.0,
            0.0, 0.0, 1.0};
}

// Compute safe fraction [0.0..1.0] from CPU deltas guarding against hotplug underflow.
inline double computeCpuUsage(unsigned long long prevTotal, unsigned long long prevIdle,
                              unsigned long long curTotal, unsigned long long curIdle)
{
    if (prevTotal == 0 || curTotal <= prevTotal) {
        return 0.0;
    }
    const unsigned long long diffTotal = curTotal - prevTotal;
    const unsigned long long diffIdle = (curIdle >= prevIdle) ? (curIdle - prevIdle) : 0ULL;
    if (diffIdle >= diffTotal) {
        return 0.0;
    }
    return static_cast<double>(diffTotal - diffIdle) / static_cast<double>(diffTotal);
}

inline bool isValidPanelVisibility(std::string_view mode)
{
    return mode == "always" || mode == "auto" || mode == "intelligent" || mode == "never";
}

inline bool isValidPanelAlignment(std::string_view align)
{
    return align == "left" || align == "center";
}

inline bool isValidPanelPosition(std::string_view pos)
{
    return pos == "bottom" || pos == "top";
}

inline bool isValidWidgetSize(std::string_view sizeKey)
{
    return sizeKey == "small" || sizeKey == "medium" || sizeKey == "tall" || sizeKey == "large" || sizeKey == "wide";
}

inline bool isValidAmbientMode(std::string_view mode)
{
    return mode == "smart" || mode == "continuous" || mode == "off";
}

inline bool isValidAnimationIntensity(std::string_view intensity)
{
    return intensity == "subtle" || intensity == "balanced" || intensity == "expressive";
}

inline bool isValidColorMode(std::string_view mode)
{
    return mode == "dark" || mode == "light";
}

inline int clampInt(int v, int lo, int hi)
{
    return (v < lo) ? lo : ((v > hi) ? hi : v);
}

inline double clampDouble(double v, double lo, double hi)
{
    return (v < lo) ? lo : ((v > hi) ? hi : v);
}

inline int clampFontSize(int px) { return clampInt(px, 10, 20); }
inline double clampFontScale(double s) { return clampDouble(s, 0.8, 1.5); }
inline int clampPanelHeight(int px) { return clampInt(px, 36, 84); }
inline int clampPanelIconSize(int px) { return clampInt(px, 18, 44); }
inline double clampPanelOpacity(double op) { return clampDouble(op, 0.5, 1.0); }
inline int clampPanelWidthPercent(int pct) { return clampInt(pct, 40, 100); }
inline int clampPanelMargin(int px) { return clampInt(px, 0, 48); }
inline int clampCornerRadius(int px) { return clampInt(px, 0, 32); }
inline int clampWindowControlSize(int px) { return clampInt(px, 34, 48); }
inline int clampWindowTitleBarHeight(int px) { return clampInt(px, 36, 56); }
inline double clampAnimationSpeed(double s) { return clampDouble(s, 0.5, 2.0); }

// Computes lightweight GPU-friendly animation duration in milliseconds.
// Returns 0 immediately when animations are disabled or Reduce Motion is active.
inline int computeEffectiveAnimDuration(int baseMs, bool enabled, bool reduceMotion,
                                        std::string_view intensity, double speed)
{
    if (!enabled || reduceMotion || baseMs <= 0) {
        return 0;
    }
    double intensityMult = 1.0; // "balanced"
    if (intensity == "subtle") {
        intensityMult = 0.75;
    } else if (intensity == "expressive") {
        intensityMult = 1.25;
    }
    const double safeSpeed = clampAnimationSpeed(speed);
    const int scaled = static_cast<int>(std::lround((static_cast<double>(baseMs) * intensityMult) / safeSpeed));
    return clampInt(scaled, 60, 320);
}

// Determines bottom panel visibility for all four panel modes:
//   - "always": always shown
//   - "auto": hidden until edge reveal or active shell popup
//   - "intelligent": hidden when no application windows are open; shown when >= 1 open app window
//   - "never": always hidden
inline bool shouldShowPanel(std::string_view visibility, int openAppWindowCount,
                            bool edgeRevealed, bool popupOpen)
{
    if (visibility == "never") return false;
    if (visibility == "auto") return edgeRevealed || popupOpen;
    if (visibility == "intelligent") return (openAppWindowCount > 0) || edgeRevealed || popupOpen;
    return true; // "always"
}

// Weather helpers (Open-Meteo WMO 4677 code mapping & validation)
inline bool isValidWeatherUnit(std::string_view unit)
{
    return unit == "C" || unit == "F";
}

inline bool isValidLatitude(double lat)
{
    return std::isfinite(lat) && lat >= -90.0 && lat <= 90.0;
}

inline bool isValidLongitude(double lon)
{
    return std::isfinite(lon) && lon >= -180.0 && lon <= 180.0;
}

inline int clampWeatherRefreshMinutes(int minutes)
{
    return clampInt(minutes, 10, 180);
}

inline double celsiusToDisplayTemp(double tempC, std::string_view unit)
{
    if (unit == "F") {
        return tempC * 9.0 / 5.0 + 32.0;
    }
    return tempC;
}

// Maps Open-Meteo WMO weather interpretation codes to Krane's 10 distinct weather categories:
// clear, few-clouds, scattered-clouds, broken-clouds, overcast, drizzle, rain, thunderstorm, snow, fog.
inline std::string_view wmoWeatherCategory(int code)
{
    if (code == 0) return "clear";
    if (code == 1) return "few-clouds";
    if (code == 2) return "scattered-clouds";
    if (code == 3) return "overcast";
    if (code == 45 || code == 48) return "fog";
    if (code >= 51 && code <= 57) return "drizzle";
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
        return "rain";
    }
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
        return "snow";
    }
    if (code == 95 || code == 96 || code == 99) {
        return "thunderstorm";
    }
    return "broken-clouds";
}

inline std::string_view wmoWeatherLabel(int code)
{
    switch (code) {
    case 0: return "Clear Sky";
    case 1: return "Few Clouds";
    case 2: return "Scattered Clouds";
    case 3: return "Overcast";
    case 45: return "Fog";
    case 48: return "Mist & Fog";
    case 51: return "Light Drizzle";
    case 53: return "Drizzle";
    case 55: return "Dense Drizzle";
    case 56:
    case 57: return "Freezing Drizzle";
    case 61: return "Light Rain";
    case 63: return "Rain";
    case 65: return "Heavy Rain";
    case 66:
    case 67: return "Freezing Rain";
    case 71: return "Light Snow";
    case 73: return "Snow";
    case 75: return "Heavy Snow";
    case 77: return "Snow Grains";
    case 80: return "Light Showers";
    case 81: return "Rain Showers";
    case 82: return "Heavy Showers";
    case 85: return "Snow Showers";
    case 86: return "Heavy Snow Showers";
    case 95: return "Thunderstorm";
    case 96:
    case 99: return "Severe Thunderstorm";
    default: return "Broken Clouds";
    }
}

// =========================================================================
// GitHub Updater security & comparison helpers (pure C++20, unit-tested)
// =========================================================================

inline bool isHexChar(char c)
{
    return std::isxdigit(static_cast<unsigned char>(c)) != 0;
}

inline bool isValidCommitSha(std::string_view sha)
{
    if (sha.size() < 7 || sha.size() > 40) return false;
    for (char c : sha) {
        if (!isHexChar(c)) return false;
    }
    return true;
}

inline bool isValidReleaseTag(std::string_view tag)
{
    if (tag.empty() || tag.size() > 64) return false;
    if (tag.find("..") != std::string_view::npos) return false;
    for (char c : tag) {
        const bool ok = std::isalnum(static_cast<unsigned char>(c)) != 0
            || c == '.' || c == '-' || c == '_' || c == '+';
        if (!ok) return false;
    }
    return true;
}

// Strictly allows only official behkerami-sudo/Krane GitHub URLs over HTTPS.
inline bool isOfficialKraneRepoUrl(std::string_view url)
{
    if (url.find("..") != std::string_view::npos) return false;
    if (url.find('\r') != std::string_view::npos || url.find('\n') != std::string_view::npos) return false;
    static constexpr std::array<std::string_view, 4> kAllowedPrefixes = {
        "https://github.com/behkerami-sudo/Krane",
        "https://api.github.com/repos/behkerami-sudo/Krane",
        "https://codeload.github.com/behkerami-sudo/Krane",
        "https://objects.githubusercontent.com/"
    };
    for (std::string_view prefix : kAllowedPrefixes) {
        if (url.size() >= prefix.size() && url.substr(0, prefix.size()) == prefix) {
            if (url.size() == prefix.size()) return true;
            const char next = url[prefix.size()];
            if (prefix == "https://objects.githubusercontent.com/"
                || next == '/' || next == '?' || next == '#') {
                return true;
            }
        }
    }
    return false;
}

// Parses leading X.Y.Z semver core (optionally prefixed by 'v'/'V', ignoring -prerelease/+build).
inline bool parseSemVerCore(std::string_view raw, std::array<int, 3> &out)
{
    if (raw.empty()) return false;
    std::size_t pos = 0;
    if (raw[0] == 'v' || raw[0] == 'V') pos = 1;
    out = {0, 0, 0};
    int parts = 0;
    while (parts < 3 && pos < raw.size()) {
        const std::size_t start = pos;
        int val = 0;
        while (pos < raw.size() && std::isdigit(static_cast<unsigned char>(raw[pos]))) {
            val = val * 10 + (raw[pos] - '0');
            if (val > 1000000) return false;
            ++pos;
        }
        if (pos == start) return false;
        out[parts++] = val;
        if (pos < raw.size() && raw[pos] == '.') {
            ++pos;
            continue;
        }
        break;
    }
    if (parts == 0) return false;
    if (pos < raw.size() && raw[pos] != '-' && raw[pos] != '+') {
        return false;
    }
    return true;
}

// Returns -1 if a < b, 0 if equal, +1 if a > b.
inline int compareSemVer(std::string_view a, std::string_view b)
{
    std::array<int, 3> va{};
    std::array<int, 3> vb{};
    if (!parseSemVerCore(a, va) || !parseSemVerCore(b, vb)) {
        return 0;
    }
    for (std::size_t i = 0; i < 3; ++i) {
        if (va[i] < vb[i]) return -1;
        if (va[i] > vb[i]) return 1;
    }
    return 0;
}

inline bool isRemoteNewer(std::string_view localVersion, std::string_view localCommit,
                          std::string_view remoteVersion, std::string_view remoteCommit,
                          bool remoteIsRelease)
{
    if (remoteIsRelease && !remoteVersion.empty()) {
        const int cmp = compareSemVer(localVersion, remoteVersion);
        if (cmp != 0) return cmp < 0;
    }
    if (isValidCommitSha(remoteCommit)) {
        if (!isValidCommitSha(localCommit)) {
            return true;
        }
        const std::size_t len = (localCommit.size() < remoteCommit.size())
            ? localCommit.size()
            : remoteCommit.size();
        const std::size_t cmpLen = (len >= 7) ? 7 : len;
        for (std::size_t i = 0; i < cmpLen; ++i) {
            if (std::tolower(static_cast<unsigned char>(localCommit[i]))
                != std::tolower(static_cast<unsigned char>(remoteCommit[i]))) {
                return true;
            }
        }
    }
    return false;
}

inline bool hasSufficientDiskSpaceMb(long long availableMb, long long requiredMb = 600)
{
    return availableMb >= requiredMb && requiredMb > 0;
}

// Guards tar archive entry names against absolute paths and '..' traversal (Zip Slip).
inline bool isSafeTarEntryPath(std::string_view entry)
{
    if (entry.empty()) return false;
    if (entry[0] == '/' || entry[0] == '\\') return false;
    if (entry.find('\0') != std::string_view::npos) return false;
    if (entry.size() >= 2 && std::isalpha(static_cast<unsigned char>(entry[0])) && entry[1] == ':') {
        return false;
    }
    std::size_t start = 0;
    while (start <= entry.size()) {
        const std::size_t slash = entry.find('/', start);
        const std::size_t end = (slash == std::string_view::npos) ? entry.size() : slash;
        const std::string_view seg = entry.substr(start, end - start);
        if (seg == "..") return false;
        if (slash == std::string_view::npos) break;
        start = slash + 1;
    }
    return true;
}

inline bool isSafeBuildDirName(std::string_view name)
{
    if (name.empty() || name.size() > 80) return false;
    if (name == "." || name == "..") return false;
    for (char c : name) {
        const bool ok = std::isalnum(static_cast<unsigned char>(c)) != 0
            || c == '-' || c == '_' || c == '.';
        if (!ok) return false;
    }
    return true;
}

// Detects the Qt 6.12 compile-breaking static call QGuiApplication::nativeInterface<...>
// in source code while ignoring single-line and block comments.
inline bool containsBrokenQt612NativeInterfaceCall(std::string_view src)
{
    std::string cleaned;
    cleaned.reserve(src.size());
    bool inLineComment = false;
    bool inBlockComment = false;
    bool inString = false;
    char quote = '\0';

    for (std::size_t i = 0; i < src.size(); ++i) {
        const char c = src[i];
        const char next = (i + 1 < src.size()) ? src[i + 1] : '\0';

        if (inLineComment) {
            if (c == '\n') {
                inLineComment = false;
                cleaned.push_back(c);
            }
            continue;
        }
        if (inBlockComment) {
            if (c == '*' && next == '/') {
                inBlockComment = false;
                ++i;
            } else if (c == '\n') {
                cleaned.push_back(c);
            }
            continue;
        }
        if (inString) {
            if (c == '\\' && i + 1 < src.size()) {
                ++i;
                continue;
            }
            if (c == quote) {
                inString = false;
            }
            continue;
        }
        if (c == '/' && next == '/') {
            inLineComment = true;
            ++i;
            continue;
        }
        if (c == '/' && next == '*') {
            inBlockComment = true;
            ++i;
            continue;
        }
        if (c == '"' || c == '\'') {
            inString = true;
            quote = c;
            continue;
        }
        cleaned.push_back(c);
    }

    return cleaned.find("QGuiApplication::nativeInterface") != std::string::npos;
}

} // namespace krane::utils


