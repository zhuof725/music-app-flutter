#!/usr/bin/env python3
"""在 CI 里给 flutter create 生成的平台工程打补丁。

1. Android:加 INTERNET 权限 + 允许明文 HTTP(酷狗搜索和部分音源直链是 http)
2. iOS:加 NSAllowsArbitraryLoads + 后台音频能力
"""
import pathlib
import plistlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent

manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in text:
    text = text.replace(
        "<application",
        '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
        1,
    )
if "usesCleartextTraffic" not in text:
    text = re.sub(
        r"<application\b",
        '<application\n        android:usesCleartextTraffic="true"',
        text,
        count=1,
    )
manifest.write_text(text, encoding="utf-8")

plist_path = ROOT / "ios/Runner/Info.plist"
with plist_path.open("rb") as fh:
    info = plistlib.load(fh)
info["NSAppTransportSecurity"] = {"NSAllowsArbitraryLoads": True}
modes = set(info.get("UIBackgroundModes", []))
modes.add("audio")
info["UIBackgroundModes"] = sorted(modes)
with plist_path.open("wb") as fh:
    plistlib.dump(info, fh)

# 3. 关掉 lint:AGP 自带的 lint 解析 webview_flutter_android 的生成代码时会崩
root_gradle_kts = ROOT / "android/build.gradle.kts"
root_gradle_groovy = ROOT / "android/build.gradle"
patch = """
// CI:禁用 lint,webview 插件的生成代码会触发 AGP lint 的已知崩溃
subprojects {
    tasks.configureEach {
        if (name.startsWith("lint")) enabled = false
    }
}
"""
if root_gradle_kts.exists():
    text = root_gradle_kts.read_text(encoding="utf-8")
    if "lintVital" not in text and "禁用 lint" not in text:
        root_gradle_kts.write_text(text + patch, encoding="utf-8")
elif root_gradle_groovy.exists():
    text = root_gradle_groovy.read_text(encoding="utf-8")
    if "禁用 lint" not in text:
        root_gradle_groovy.write_text(text + patch, encoding="utf-8")

print("native config patched")
