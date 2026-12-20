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

void testPanelAndMotionHelpers()
{
    using namespace krane::utils;

    // Validators
    expect(isValidPanelVisibility("always"), "panel visibility always valid");
    expect(isValidPanelVisibility("auto"), "panel visibility auto valid");
    expect(isValidPanelVisibility("intelligent"), "panel visibility intelligent valid");
    expect(isValidPanelVisibility("never"), "panel visibility never valid");
    expect(!isValidPanelVisibility("floating"), "panel visibility invalid rejected");

    expect(isValidPanelAlignment("left"), "panel alignment left valid");
    expect(isValidPanelAlignment("center"), "panel alignment center valid");
    expect(!isValidPanelAlignment("right"), "panel alignment invalid rejected");

    expect(isValidPanelPosition("bottom"), "panel position bottom valid");
    expect(isValidPanelPosition("top"), "panel position top valid");
    expect(!isValidPanelPosition("left"), "panel position invalid rejected");

    expect(isValidWidgetSize("small"), "widget size small valid");
    expect(isValidWidgetSize("medium"), "widget size medium valid");
    expect(isValidWidgetSize("tall"), "widget size tall valid");
    expect(isValidWidgetSize("large"), "widget size large valid");
    expect(isValidWidgetSize("wide"), "widget size wide valid");
    expect(!isValidWidgetSize("huge"), "widget size invalid rejected");

    expect(isValidAmbientMode("smart"), "ambient smart valid");
    expect(isValidAmbientMode("continuous"), "ambient continuous valid");
    expect(isValidAmbientMode("off"), "ambient off valid");
    expect(!isValidAmbientMode("turbo"), "ambient invalid rejected");

    expect(isValidAnimationIntensity("subtle"), "intensity subtle valid");
    expect(isValidAnimationIntensity("balanced"), "intensity balanced valid");
    expect(isValidAnimationIntensity("expressive"), "intensity expressive valid");
    expect(!isValidAnimationIntensity("extreme"), "intensity invalid rejected");

    expect(isValidColorMode("dark"), "colorMode dark valid");
    expect(isValidColorMode("light"), "colorMode light valid");
    expect(!isValidColorMode("sepia"), "colorMode invalid rejected");

    // Clamping bounds
    expect(clampFontSize(6) == 10, "fontSize min clamp 10");
    expect(clampFontSize(14) == 14, "fontSize passthrough 14");
    expect(clampFontSize(30) == 20, "fontSize max clamp 20");
    expectNear(clampFontScale(0.5), 0.8, 1e-9, "fontScale min clamp 0.8");
    expectNear(clampFontScale(2.0), 1.5, 1e-9, "fontScale max clamp 1.5");
    expect(clampPanelHeight(20) == 36, "panelHeight min clamp 36");
    expect(clampPanelHeight(99) == 84, "panelHeight max clamp 84");
    expect(clampPanelIconSize(10) == 18, "panelIconSize min clamp 18");
    expect(clampPanelIconSize(28) == 28, "panelIconSize passthrough 28");
    expect(clampPanelIconSize(64) == 44, "panelIconSize max clamp 44");
    expectNear(clampPanelOpacity(0.1), 0.5, 1e-9, "panelOpacity min clamp 0.5");
    expectNear(clampPanelOpacity(0.9), 0.9, 1e-9, "panelOpacity passthrough 0.9");
    expectNear(clampPanelOpacity(1.5), 1.0, 1e-9, "panelOpacity max clamp 1.0");
    expect(clampPanelWidthPercent(10) == 40, "panelWidthPercent min clamp 40");
    expect(clampPanelWidthPercent(120) == 100, "panelWidthPercent max clamp 100");
    expect(clampPanelMargin(-5) == 0, "panelMargin min clamp 0");
    expect(clampPanelMargin(64) == 48, "panelMargin max clamp 48");
    expect(clampCornerRadius(-1) == 0, "cornerRadius min clamp 0");
    expect(clampCornerRadius(50) == 32, "cornerRadius max clamp 32");
    expect(clampWindowControlSize(20) == 34, "windowControlSize min clamp 34");
    expect(clampWindowControlSize(42) == 42, "windowControlSize passthrough 42");
    expect(clampWindowControlSize(64) == 48, "windowControlSize max clamp 48");
    expect(clampWindowTitleBarHeight(20) == 36, "windowTitleBarHeight min clamp 36");
    expect(clampWindowTitleBarHeight(44) == 44, "windowTitleBarHeight passthrough 44");
    expect(clampWindowTitleBarHeight(72) == 56, "windowTitleBarHeight max clamp 56");
    expectNear(clampAnimationSpeed(0.1), 0.5, 1e-9, "animSpeed min clamp 0.5");
    expectNear(clampAnimationSpeed(5.0), 2.0, 1e-9, "animSpeed max clamp 2.0");

    // Effective animation duration
    expect(computeEffectiveAnimDuration(180, false, false, "balanced", 1.0) == 0, "disabled -> 0ms");
    expect(computeEffectiveAnimDuration(180, true, true, "expressive", 1.0) == 0, "reduceMotion -> 0ms");
    expect(computeEffectiveAnimDuration(0, true, false, "balanced", 1.0) == 0, "zero base -> 0ms");
    expect(computeEffectiveAnimDuration(180, true, false, "balanced", 1.0) == 180, "balanced 1.0x -> 180ms");
    expect(computeEffectiveAnimDuration(180, true, false, "subtle", 1.0) == 135, "subtle 1.0x -> 135ms");
    expect(computeEffectiveAnimDuration(180, true, false, "expressive", 1.0) == 225, "expressive 1.0x -> 225ms");
    expect(computeEffectiveAnimDuration(200, true, false, "balanced", 2.0) == 100, "balanced 2.0x -> 100ms");
    expect(computeEffectiveAnimDuration(200, true, false, "expressive", 0.5) == 320, "max clamped to 320ms");
    expect(computeEffectiveAnimDuration(90, true, false, "subtle", 2.0) == 60, "min clamped to 60ms");

    // Bottom panel visibility modes
    expect(shouldShowPanel("always", 0, false, false), "always shows with 0 windows");
    expect(!shouldShowPanel("never", 3, true, true), "never hides even with windows/edge/popup");
    expect(!shouldShowPanel("auto", 2, false, false), "auto hides when idle");
    expect(shouldShowPanel("auto", 0, true, false), "auto shows on edge reveal");
    expect(shouldShowPanel("auto", 0, false, true), "auto shows when popup open");
    expect(!shouldShowPanel("intelligent", 0, false, false), "intelligent hides with 0 open app windows");
    expect(shouldShowPanel("intelligent", 1, false, false), "intelligent shows with 1 open app window");
    expect(shouldShowPanel("intelligent", 0, true, false), "intelligent reveals on edge swipe");
    expect(shouldShowPanel("intelligent", 0, false, true), "intelligent shows when popup open");
}

void testWeatherHelpers()
{
    using namespace krane::utils;

    expect(isValidWeatherUnit("C"), "unit C valid");
    expect(isValidWeatherUnit("F"), "unit F valid");
    expect(!isValidWeatherUnit("K"), "unit K invalid");

    expect(isValidLatitude(0.0), "lat 0 valid");
    expect(isValidLatitude(45.5017), "lat Montreal valid");
    expect(isValidLatitude(-90.0), "lat -90 valid");
    expect(!isValidLatitude(91.0), "lat 91 invalid");
    expect(isValidLongitude(-73.5673), "lon Montreal valid");
    expect(!isValidLongitude(-181.0), "lon -181 invalid");

    expect(clampWeatherRefreshMinutes(1) == 10, "refresh min clamp 10");
    expect(clampWeatherRefreshMinutes(30) == 30, "refresh passthrough 30");
    expect(clampWeatherRefreshMinutes(300) == 180, "refresh max clamp 180");

    expectNear(celsiusToDisplayTemp(20.0, "C"), 20.0, 1e-9, "20C stays 20");
    expectNear(celsiusToDisplayTemp(0.0, "F"), 32.0, 1e-9, "0C -> 32F");
    expectNear(celsiusToDisplayTemp(100.0, "F"), 212.0, 1e-9, "100C -> 212F");

    expect(wmoWeatherCategory(0) == "clear", "WMO 0 -> clear");
    expect(wmoWeatherCategory(1) == "few-clouds", "WMO 1 -> few-clouds");
    expect(wmoWeatherCategory(2) == "scattered-clouds", "WMO 2 -> scattered-clouds");
    expect(wmoWeatherCategory(3) == "overcast", "WMO 3 -> overcast");
    expect(wmoWeatherCategory(45) == "fog", "WMO 45 -> fog");
    expect(wmoWeatherCategory(48) == "fog", "WMO 48 -> fog");
    expect(wmoWeatherCategory(51) == "drizzle", "WMO 51 -> drizzle");
    expect(wmoWeatherCategory(57) == "drizzle", "WMO 57 -> drizzle");
    expect(wmoWeatherCategory(63) == "rain", "WMO 63 -> rain");
    expect(wmoWeatherCategory(81) == "rain", "WMO 81 -> rain");
    expect(wmoWeatherCategory(73) == "snow", "WMO 73 -> snow");
    expect(wmoWeatherCategory(85) == "snow", "WMO 85 -> snow");
    expect(wmoWeatherCategory(95) == "thunderstorm", "WMO 95 -> thunderstorm");
    expect(wmoWeatherCategory(99) == "thunderstorm", "WMO 99 -> thunderstorm");
    expect(wmoWeatherCategory(999) == "broken-clouds", "WMO unknown -> broken-clouds");

    expect(wmoWeatherLabel(0) == "Clear Sky", "WMO 0 label");
    expect(wmoWeatherLabel(1) == "Few Clouds", "WMO 1 label");
    expect(wmoWeatherLabel(2) == "Scattered Clouds", "WMO 2 label");
    expect(wmoWeatherLabel(3) == "Overcast", "WMO 3 label");
    expect(wmoWeatherLabel(48) == "Mist & Fog", "WMO 48 label");
    expect(wmoWeatherLabel(51) == "Light Drizzle", "WMO 51 label");
    expect(wmoWeatherLabel(95) == "Thunderstorm", "WMO 95 label");
    expect(wmoWeatherLabel(999) == "Broken Clouds", "WMO unknown label");
}

void testUpdaterHelpers()
{
    using namespace krane::utils;

    expect(isValidCommitSha("abc1234"), "short 7-char sha valid");
    expect(isValidCommitSha("0123456789abcdef0123456789abcdef01234567"), "full 40-char sha valid");
    expect(!isValidCommitSha("abc12"), "too-short sha rejected");
    expect(!isValidCommitSha("xyz1234"), "non-hex sha rejected");

    expect(isValidReleaseTag("v0.2.1"), "release tag v0.2.1 valid");
    expect(isValidReleaseTag("main-abc1234"), "main commit tag valid");
    expect(isValidReleaseTag("0.3.0-rc1"), "release tag prerelease valid");
    expect(!isValidReleaseTag("../etc/passwd"), "release tag traversal rejected");
    expect(!isValidReleaseTag("v1;rm -rf /"), "release tag shell chars rejected");

    expect(isOfficialKraneRepoUrl("https://github.com/behkerami-sudo/Krane"), "official github repo valid");
    expect(isOfficialKraneRepoUrl("https://api.github.com/repos/behkerami-sudo/Krane/commits/main?_ts=1700000000000"), "official cache-busted commit api url valid");
    expect(isOfficialKraneRepoUrl("https://api.github.com/repos/behkerami-sudo/Krane/releases/latest"), "official api url valid");
    expect(isOfficialKraneRepoUrl("https://codeload.github.com/behkerami-sudo/Krane/tar.gz/0123456789abcdef"), "official codeload sha url valid");
    expect(isOfficialKraneRepoUrl("https://codeload.github.com/behkerami-sudo/Krane/tar.gz/0123456789abcdef?_ts=1700000000000"), "official cache-busted codeload url valid");
    expect(isOfficialKraneRepoUrl("https://objects.githubusercontent.com/github-production-release-asset/123"), "github asset redirect valid");
    expect(!isOfficialKraneRepoUrl("https://evil.example.com/behkerami-sudo/Krane"), "evil host rejected");
    expect(!isOfficialKraneRepoUrl("https://github.com/attacker/Krane"), "wrong owner rejected");
    expect(!isOfficialKraneRepoUrl("https://github.com/behkerami-sudo/KraneEvil"), "prefix spoof rejected");
    expect(!isOfficialKraneRepoUrl("http://github.com/behkerami-sudo/Krane"), "http downgrade rejected");

    expect(containsBrokenQt612NativeInterfaceCall("auto *x = QGuiApplication::nativeInterface<QNativeInterface::QX11Application>();"), "broken Qt 6.12 nativeInterface detected");
    expect(!containsBrokenQt612NativeInterfaceCall("auto *x = qGuiApp->nativeInterface<QNativeInterface::QX11Application>();"), "fixed qGuiApp->nativeInterface allowed");
    expect(!containsBrokenQt612NativeInterfaceCall("// old: QGuiApplication::nativeInterface<T>()\nauto *x = qGuiApp->nativeInterface<T>();"), "line comment ignored");
    expect(!containsBrokenQt612NativeInterfaceCall("/* QGuiApplication::nativeInterface<T>() */ auto *x = qGuiApp->nativeInterface<T>();"), "block comment ignored");
    expect(!containsBrokenQt612NativeInterfaceCall("const char *s = \"QGuiApplication::nativeInterface\";"), "string literal ignored");

    expect(compareSemVer("0.2.0", "0.2.1") == -1, "0.2.0 < 0.2.1");
    expect(compareSemVer("v0.3.0", "0.2.9") == 1, "v0.3.0 > 0.2.9");
    expect(compareSemVer("v0.2.0", "0.2.0") == 0, "v0.2.0 == 0.2.0");
    expect(compareSemVer("0.2.0-beta1", "0.2.0") == 0, "semver core equal ignores prerelease suffix");

    expect(isRemoteNewer("0.2.0", "aaaaaaa", "v0.2.1", "bbbbbbb", true), "newer release detected");
    expect(!isRemoteNewer("0.2.1", "aaaaaaa", "v0.2.0", "aaaaaaa", true), "older release not newer");
    expect(isRemoteNewer("0.2.0", "aaaaaaa", "0.2.0", "bbbbbbb", false), "different main commit detected");
    expect(!isRemoteNewer("0.2.0", "aaaaaaa123", "0.2.0", "aaaaaaa999", false), "same 7-char prefix not newer");

    expect(hasSufficientDiskSpaceMb(1200, 600), "1200MB >= 600MB");
    expect(!hasSufficientDiskSpaceMb(250, 600), "250MB < 600MB rejected");

    expect(isSafeTarEntryPath("Krane-main/krane-next/CMakeLists.txt"), "safe relative tar path");
    expect(!isSafeTarEntryPath("/etc/passwd"), "absolute tar path rejected");
    expect(!isSafeTarEntryPath("Krane-main/../../etc/shadow"), "traversal tar path rejected");
    expect(!isSafeTarEntryPath("../evil"), "leading dotdot tar path rejected");
    expect(!isSafeTarEntryPath("C:/Windows/foo"), "drive path rejected");

    expect(isSafeBuildDirName("build-v0.2.1"), "safe build dir name");
    expect(!isSafeBuildDirName("../escape"), "traversal build dir rejected");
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
    testPanelAndMotionHelpers();
    testWeatherHelpers();
    testUpdaterHelpers();

    std::cout << "core_logic_test: " << (g_checks - g_failures) << "/" << g_checks << " checks passed\n";
    return (g_failures == 0) ? EXIT_SUCCESS : EXIT_FAILURE;
}
