# 雪人必须死 · 冰点假日

![雪人站在汽水码头](docs/title.png)

雪人只有一个夏天，也只有 100 点雪。拿出 18 点铺一座冰桥，还是冒险跳上海边的栈道？沿着汽水码头、落日跳岛和星夜灯塔一路跑进冷库。

**Windows x64 单人小游戏** · 中文界面 · 本地存档 · 全程离线

## 开始游戏

解压 Windows 版，双击 Snowmelt.exe。主菜单按 Enter 出发，第一次移动或跳跃后才开始融化。冰晶补 17 点雪，海星补 10 点。蓝绿色的遮阳区可以歇脚。落水或融化后，按 Enter 从最近的复活点继续。

| 按键 | 动作 |
| --- | --- |
| WASD / 方向键 | 移动 |
| 空格 / Shift | 跳跃 / 冲刺穿过螃蟹，红白热管需要跳过 |
| J | 对准白箭头，在黄黑线前铺桥 |
| 鼠标右键拖动 / C | 环顾 / 回正 |
| P / R / Tab | 暂停 / 重开 / 返回选关 |
| ← → / B | 主菜单选关 / 查看集章册 |
| T / G | 通关后从主菜单开始一命竞速 / 切换最佳影子 |
| F1 / M / F11 / Q | 手册 / 声音 / 全屏 / 主菜单退出 |

| 汽水码头 | 落日跳岛 | 星夜灯塔 |
| --- | --- | --- |
| ![跳过螃蟹](docs/jump.png) | ![黄昏冰桥](docs/sunset.png) | ![月下栈道](docs/night.png) |

## 三种挑战

- **金皇冠**　分多次收齐三关的九颗海星，雪人就会戴上皇冠。
- **海岸金章**　同一关一次收齐三颗海星，不铺桥、不复活，抵达冷库。集章册里的最快用时与最高剩雪分别记录。
- **一命竞速**　连续跑完三关，失误后从第一关重来。完成后可与个人最佳影子同场竞速。单关耗时满 180 秒时仅记录成绩。

![海岸集章册](docs/album.png)

## 开发与测试

用 Godot 4.8 标准版导入 Game/project.godot，等待资源导入完成后按 F5。界面使用系统中文字体。Art 包含 Blender 源文件和重建脚本，直接运行游戏无需 Blender。重建会覆盖资源，请在独立副本里执行。

在 Game 目录运行以下命令。Windows 上可将 godot 换成 Godot 控制台程序的完整路径。导出需要安装匹配版本的 Windows 模板。

~~~sh
godot --headless --import
godot --headless --fixed-fps 60 -s verify.gd
godot --headless --export-release "Windows Desktop" ../Snowmelt.exe
~~~

关卡布局在 assets/routes.json，玩法在 pier.gd，界面在 hud.gd，竞速轨迹在 relay.gd。存档位置为 Godot 用户目录下的 ice_postcard.cfg。旧版成绩可以沿用，新增金章需要重新挑战。

引擎及第三方组件声明见 [Godot-Notices.txt](Godot-Notices.txt)。项目代码、美术和音频未另行授予开放许可。
