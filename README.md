# Flutter 本地音乐播放器

Android / iOS 一套 Dart 代码。导入手机里的音频文件,离线播放、暂停、拖动进度;
曲库存在 App 文档目录,重开 App 自动恢复。

## 目录

```
lib/
├── main.dart                   # 入口 + 主题
├── models/track.dart           # 曲目模型与文件名规则
├── services/
│   ├── library_service.dart    # 曲库读写、导入、清单损坏时的兜底扫描
│   └── player_service.dart     # 全局单例播放器(just_audio)
└── screens/
    ├── library_screen.dart     # 曲库列表 + 导入 + 迷你播放条
    └── player_screen.dart      # 播放页:进度条、播放/暂停、回到开头
```

`android/` 和 `ios/` 不在仓库里:CI 每次用 `flutter create` 生成平台骨架,
仓库只维护业务代码。本地开发时执行一次下面的命令即可补齐:

```bash
flutter create --org com.example --project-name local_music --platforms=android,ios .
flutter pub get
flutter run
```

## 云端打包

推送到 `main` 或手动触发 `.github/workflows/build.yml`,会同时出两个产物,
都挂在同一个 Release 下:

| 产物 | 说明 |
|---|---|
| `app-release.apk` | 已签名,直接安装 |
| `local-music-unsigned.ipa` | 未签名,需用 Sideloadly / AltStore / Xcode 以个人 Apple ID 重签 |

iOS 说明:iOS 只允许安装有签名的 App。想拿到开箱可装的包,需要 Apple 开发者账号
(¥688/年)并走 EAS Build 或 Xcode 自动签名;否则用上面的工具重签,免费 Apple ID
签出来的包 7 天到期,需要重新签。

APK 的签名来自仓库 Secret `ANDROID_DEBUG_KEYSTORE_BASE64`(固定调试证书),
更换这个 Secret 后新旧包不能互相覆盖安装,需先卸载旧版。

## 已实现 / 未实现

- 已实现:多选导入、曲库持久化、播放暂停、拖动进度、回到开头、导入失败逐个回滚
- 未实现:后台播放与锁屏控制、播放列表/循环随机、封面、搜索、删除歌曲

后台播放需要加 `audio_service` 并在 iOS `Info.plist` 声明 `UIBackgroundModes: audio`。
