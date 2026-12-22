<div align="center">

# 栖所　H A V E N

**窗外是东京的雨夜，屋里有一盏为你留着的灯。**

[**下载 Windows 64 位版**](https://github.com/Hidari1293/Haven/releases/download/v0.5.0-dev.6/Haven-v0.5.0-dev.6-win64.zip)　 · 　[**下载 90 秒实录**](https://github.com/Hidari1293/Haven/releases/download/v0.5.0-dev.6/Haven-Tokyo-90s.mp4)　 · 　[所有版本与更新记录](https://github.com/Hidari1293/Haven/releases)

![从门口望向客厅，东京塔在落地窗外亮起](gallery/home.jpg)

*Windows x64　 · 　v0.5.0-dev.6 开发预览版　 · 　免安装　 · 　约 45 MB*

</div>

[源码运行与开发记录](DEVELOPMENT.md) · [Godot 工程](game/project.godot) · [实机测试](game/tests/visual_probe.gd)

上方下载为已发布的 Windows 预览版，当前开发进度见源码与开发记录。

## 今晚想怎么过？

《栖所》是一间可以用第一人称走进去、按自己喜好布置的 3D 公寓。你可以在窗前听一会儿雨，也可以把桌子挪进卧室，让出窗边的位置，摆一台咖啡机。

把自己的照片放上书架，挑一张本地唱片，坐进沙发。下次回来，家具和收藏还在你放下它们的地方。

| 阅读角 · 把椅子挪到喜欢的灯下 | 咖啡吧 · 等一杯浓缩慢慢落进杯里 |
| :--- | :--- |
| ![书架与阅读椅](gallery/books.jpg) | ![窗边的咖啡机](gallery/coffee.jpg) |
| **音乐区 · 贝斯、鼓和黑胶唱片** | **卧室 · 醒来就能看见东京塔** |
| ![架子鼓和贝斯](gallery/music.jpg) | ![卧室的书桌与夜景](gallery/bedroom.jpg) |

画面取自 [《东京雨夜》游戏实录](https://github.com/Hidari1293/Haven/releases/download/v0.5.0-dev.6/Haven-Tokyo-90s.mp4)（MP4，1440p，60 帧，约 363 MB）。视频中的房间经过自由布置，初次进入时的陈设会有所不同。

## 下载与安装

1. 点击页首的 **下载 Windows 64 位版**。也可以去 [Releases](https://github.com/Hidari1293/Haven/releases)，展开所需版本的 **Assets**，选择文件名以 `-win64.zip` 结尾的压缩包。GitHub 自动生成的 Source code 压缩包不含游戏。
2. 将压缩包完整解压到可以写入的目录，例如 `D:\Games\`。请把 `Haven.exe` 和 `Haven.pck` 放在一起。
3. 双击 `Haven\Haven.exe`，点击 **回家**。首次运行后，目录结构如下。

```text
D:\Games\
├── Haven\             游戏程序，更新时替换此文件夹
│   ├── Haven.exe
│   ├── Haven.pck
│   ├── README.txt
│   └── GODOT-LICENSES.txt
└── haven-data\        存档、房间布置与个人媒体，请保留
```

## 第一次回家

按 **T** 选东京、夜晚和雨天，把雨量调到喜欢的程度。拉开窗帘，走到沙发前按 **E** 坐下，再按 **H** 隐藏提示。

| 按键 | 操作 |
| --- | --- |
| WASD · 鼠标 | 走动、环顾 |
| E | 坐下或起身、冲咖啡、开关灯、操作窗户 |
| T · V | 调整景观、时间、天气与灯光 · 开合窗帘 |
| G | 站立时进入布置模式，移动、旋转或收纳家具，摆放照片 |
| M · R · B | 选择本地 MP3、OGG 或 WAV · 播放或暂停 · 切换唱片机与落地音响 |
| H | 显示或隐藏操作提示 |

## 更新时保留我的家

> **只替换 `Haven`，保留同级的 `haven-data`。** 游戏采用手动更新。

1. 在主菜单的存档页导出备份，存放到游戏目录之外，然后退出游戏。
2. 从 [版本列表](https://github.com/Hidari1293/Haven/releases) 下载新版 Windows ZIP，先解压到临时目录。
3. 把旧的 `Haven` 改名为 `Haven-old`，将解压出的新版 `Haven` 放到原位置。
4. 启动新版，确认房间布置与收藏正常。需要回退时，退出游戏，换回旧程序并从存档页恢复升级前的备份。

如果进门后发现房间恢复了初始布置，先退出，检查新程序所在的 `Haven` 和原来的 `haven-data` 是否在同一层目录。

![雨滴沿窗玻璃滑下，东京塔映在夜色里](gallery/tower.jpg)

<div align="center">

**晚安，东京。**

[版本记录](https://github.com/Hidari1293/Haven/releases)　 · 　[反馈问题](https://github.com/Hidari1293/Haven/issues)

</div>

[源码运行与开发记录](DEVELOPMENT.md) · [Godot 工程](game/project.godot) · [实机测试](game/tests/visual_probe.gd)

上方下载为已发布的 Windows 预览版，当前开发进度见源码与开发记录。
