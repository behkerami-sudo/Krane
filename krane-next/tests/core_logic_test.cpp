#include "core/CoreUtils.h"

#include <cmath>
#include <cstdlib>
#include <iostream>
#include <string>

namespace {

int g_failures = 0;
int g_checks = 0;

void expect(bool cond, const char *label)
{
    ++g_checks;
    if (!cond) {
        std::cerr << "FAIL: " << label << '\n';
        ++g_failures;
    }
}

void expectNear(double actual, double expected, double eps, const char *label)
{
    ++g_checks;
    if (std::fabs(actual - expected) > eps) {
        std::cerr << "FAIL: " << label << " (got " << actual << ", expected " << expected << ")\n";
        ++g_failures;
    }
}

void testMathEvaluator()
{
    using krane::utils::MathEvaluator;
    double out = 0.0;

    expect(MathEvaluator::evaluate("16 * 9", out), "16 * 9 ok");
    expectNear(out, 144.0, 1e-9, "16 * 9 == 144");

    expect(MathEvaluator::evaluate("2 + 3 * (4 + 5) - 6 / 2", out), "precedence ok");
    expectNear(out, 26.0, 1e-9, "precedence == 26");

    expect(MathEvaluator::evaluate("2^10", out), "power ok");
    expectNear(out, 1024.0, 1e-9, "2^10 == 1024");

    expect(MathEvaluator::evaluate("-3.5 + 1.5", out), "unary minus ok");
    expectNear(out, -2.0, 1e-9, "-3.5 + 1.5 == -2");

    expect(MathEvaluator::evaluate("10 % 3", out), "modulo ok");
    expectNear(out, 1.0, 1e-9, "10 % 3 == 1");

    expect(!MathEvaluator::evaluate("10 / 0", out), "division by zero rejected");
    expect(!MathEvaluator::evaluate("10 % 0", out), "modulo by zero rejected");
    expect(!MathEvaluator::evaluate("", out), "empty expression rejected");
    expect(!MathEvaluator::evaluate("2 + (3", out), "unclosed paren rejected");
    expect(!MathEvaluator::evaluate("abc", out), "garbage rejected");

    // Recursion guard stress test
    std::string deep(100, '(');
    deep += "1";
    deep.append(100, ')');
    expect(!MathEvaluator::evaluate(deep, out), "deep recursion rejected safely");
}

void testDesktopFieldCodes()
{
    using krane::utils::stripDesktopFieldCodes;
    expect(stripDesktopFieldCodes("firefox %u") == "firefox", "strip %u");
    expect(stripDesktopFieldCodes("env FOO=1   app %F --flag") == "env FOO=1 app --flag", "strip %F and collapse ws");
    expect(stripDesktopFieldCodes("echo %%f %f") == "echo %f", "single-pass %%f becomes literal %f");
    expect(stripDesktopFieldCodes("pcmanfm-qt --profile default") == "pcmanfm-qt --profile default", "preserve normal args");
}

void testNotificationMarkup()
{
    using krane::utils::sanitizeNotificationMarkup;
    expect(sanitizeNotificationMarkup("<b>Hello</b><br/>World &amp; &lt;Friends&gt;") == "Hello\nWorld & <Friends>",
           "sanitize tags, <br/>, and entities");
    expect(sanitizeNotificationMarkup("<script>alert(1)</script>Plain") == "alert(1)Plain",
           "strip arbitrary script tags");
    expect(sanitizeNotificationMarkup("Quotes: &quot;ok&quot; &apos;yes&apos;") == "Quotes: \"ok\" 'yes'",
           "decode quot and apos");
}

void testValidators()
{
    using krane::utils::isValidHexColor;
    using krane::utils::isValidRotation;
    using krane::utils::isValidWallpaperFit;

    expect(isValidHexColor("#2196F3"), "valid 6-digit hex");
    expect(isValidHexColor("#802196F3"), "valid 8-digit hex");
    expect(!isValidHexColor("2196F3"), "missing # rejected");
    expect(!isValidHexColor("#12345"), "wrong length rejected");
    expect(!isValidHexColor("#GGGGGG"), "non-hex rejected");

    expect(isValidWallpaperFit("crop"), "fit crop valid");
    expect(isValidWallpaperFit("fit"), "fit fit valid");
    expect(isValidWallpaperFit("stretch"), "fit stretch valid");
    expect(!isValidWallpaperFit("tile"), "fit tile invalid");

    expect(isValidRotation("normal"), "rot normal valid");
    expect(isValidRotation("left"), "rot left valid");
    expect(isValidRotation("right"), "rot right valid");
    expect(isValidRotation("inverted"), "rot inverted valid");
    expect(!isValidRotation("upside-down"), "rot invalid rejected");
}

void testTouchMatrices()
{
    using krane::utils::touchMatrixForRotation;
    const auto norm = touchMatrixForRotation("normal");
    expectNear(norm[0], 1.0, 1e-9, "normal m00");
    expectNear(norm[4], 1.0, 1e-9, "normal m11");

    const auto right = touchMatrixForRotation("right");
    expectNear(right[1], 1.0, 1e-9, "right m01");
    expectNear(right[3], -1.0, 1e-9, "right m10");
    expectNear(right[5], 1.0, 1e-9, "right m12");

    const auto inv = touchMatrixForRotation("inverted");
    expectNear(inv[0], -1.0, 1e-9, "inverted m00");
    expectNear(inv[2], 1.0, 1e-9, "inverted m02");
    expectNear(inv[4], -1.0, 1e-9, "inverted m11");
    expectNear(inv[5], 1.0, 1e-9, "inverted m12");

    const auto left = touchMatrixForRotation("left");
    expectNear(left[1], -1.0, 1e-9, "left m01");
    expectNear(left[2], 1.0, 1e-9, "left m02");
    expectNear(left[3], 1.0, 1e-9, "left m10");
}

void testCpuUsage()
{
    using krane::utils::computeCpuUsage;
    expectNear(computeCpuUsage(0, 0, 100, 50), 0.0, 1e-9, "first sample returns 0");
    expectNear(computeCpuUsage(100, 50, 200, 75), 0.75, 1e-9, "75% busy");
    expectNear(computeCpuUsage(200, 100, 150, 50), 0.0, 1e-9, "counter reset underflow returns 0");
    expectNear(computeCpuUsage(100, 50, 150, 120), 0.0, 1e-9, "idle delta > total delta clamped to 0");
    expectNear(computeCpuUsage(100, 80, 200, 50), 1.0, 1e-9, "idle underflow clamped safely");
}

} // namespace

int main()
{
    testMathEvaluator();
    testDesktopFieldCodes();
    testNotificationMarkup();
    testValidators();
    testTouchMatrices();
    testCpuUsage();

    std::cout << "core_logic_test: " << (g_checks - g_failures) << "/" << g_checks << " checks passed\n";
    return (g_failures == 0) ? EXIT_SUCCESS : EXIT_FAILURE;
}
