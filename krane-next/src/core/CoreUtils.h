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

} // namespace krane::utils
