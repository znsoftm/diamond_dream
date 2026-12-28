# 钻石迷情 · Diamond Dream

一款用 Flutter 编写的宝石三消游戏，带 3D 质感宝石渲染，一套代码同时适配 Android 手机与平板（含横竖屏）。

## 玩法与内容

- 10 大章节、100 个关卡，三星评分与进度存档
- 5 种特殊宝石 / 道具（直线消除、炸弹、彩虹等），连击与连锁掉落
- 冰块、空洞等多种关卡障碍，步数限制、分数目标
- 多套背景皮肤可切换
- 音效与震动反馈，支持静音

## 运行与构建

```bash
flutter pub get
flutter run                      # 调试运行
flutter test                     # 单元 / Widget 测试
flutter build apk --release      # 生成 release APK
```

release APK 输出在 `build/app/outputs/flutter-apk/app-release.apk`。

## 工程结构

```
lib/
  game/        引擎、关卡目录、控制器
  logic/       匹配与消除逻辑
  models/      棋盘与宝石模型
  services/    音频、进度存档
  theme/       配色与背景皮肤
  ui/          首页、选关、游戏、皮肤等界面与绘制组件
  widgets/     宝石绘制、棋盘等通用组件
test/          引擎、关卡目录、组件测试
android/       Android 工程（包名 com.maclaw.diamond_dream）
```

## 发布与签名

自动发版见 `.github/workflows/android-release.yml`，签名与 secrets 说明见 [docs/SIGNING.md](docs/SIGNING.md)。
App 通过 GitHub Releases 检查并下载更新（仓库为 public）。
