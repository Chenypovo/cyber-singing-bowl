# 赛博颂钵

[English](README.en.md)

读文献累了？做实验累了？打工当牛马累了？用赛博颂钵净化一下心灵吧家人们👪

一只悬浮在 Mac 桌面上的小颂钵，鼠标划过就会响。

**[在线体验 · 支持手机触摸](https://chenypovo.github.io/cyber-singing-bowl/)**  ·  **[下载 macOS 安装包 · v1.0.0 · DMG](https://github.com/Chenypovo/cyber-singing-bowl/releases/download/v1.0.0/Singing-Bowl-1.0.dmg)**

[![Mac 桌面模拟演示：敲击、绕圈、切换像素风格和拖动颂钵](docs/mac-demo.webp)](https://chenypovo.github.io/cyber-singing-bowl/docs/mac-demo.mp4)

**[▶ 播放有声演示 · 13 秒](https://chenypovo.github.io/cyber-singing-bowl/docs/mac-demo.mp4)**

## 写实与像素风格

右键点击颂钵，选择「写实」或「像素」。两种外观都可以搭配低沉或清亮的音色。

![写实和像素两种风格的颂钵](docs/demo.webp)

## 安装

需要 macOS 14 或更新版本，Apple 芯片和 Intel 都支持。

1. 在 Releases 页面下载 `Singing-Bowl-1.0.dmg`。
2. 双击打开 DMG，把“颂钵”（Singing Bowl）拖到“应用程序”，再从“应用程序”打开它。
3. 此版本使用临时签名，未经 Apple 公证。如果 macOS 提示无法验证开发者，请先关闭提示。确认下载来源可信后，前往“系统设置 → 隐私与安全性”，找到“颂钵”，点击“仍要打开”并按提示确认。若系统提示应用已损坏或含有恶意软件，请停止安装。

## 用法

- **划过**：敲一下，划得越快越响
- **绕着钵口转圈**：磨出长音
- **单击**：松开鼠标时敲一下
- **拖动**：移动颂钵，松手时不会敲响
- **右上角的小圆钮**：停止互动，之后只能拖动，再按一次恢复
- **右键**：切换写实或像素风格，调音色、音量和大小

点程序坞图标打开设置窗口。关闭窗口默认只是隐藏，也可以改成连程序坞图标一起隐藏，或者直接退出。图标隐藏后，从菜单栏的小钵里选“设置…”就能再打开。


![设置窗口](docs/settings.zh-CN.png)

## 自己编译

只需要 Xcode 命令行工具（`xcode-select --install`）。

```bash
./app/build.sh      # 生成 dist/颂钵.app
./app/make_dmg.sh   # 再打包成 DMG
```

| 文件 | 内容 |
|---|---|
| `index.html` | 网页版原型，也是两只钵的画法和声音的源码 |
| `app/pet.template.html` | 桌面版页面，编译时从 `index.html` 取钵的代码 |
| `app/main.swift` | 悬浮窗、鼠标跟踪、菜单 |
| `app/settings.swift` | 设置窗口 |
| `app/make_icon.sh` | 重新渲染应用图标 |

想调手感，改 `index.html` 里的 `strikeFeel`；想调音色，改 `MODES`。

## 许可

[MIT](LICENSE)。写实版使用 [three.js](https://threejs.org)，见 [THIRD-PARTY.md](THIRD-PARTY.md)。
