# 布雾星 · 相机直拍观感检查

这里保留上一轮的检查记录。最新结果见[五城街景和实物细节](BRUMERE_STREETLIFE.md)以及[本轮实机对照](qa/evidence/brumere/streetlife/index.html)。

[打开 63 组前后对照](qa/evidence/brumere/camera/index.html) · [启动布雾星](Run_Brumere.bat) · [地图、按键与测试](BRUMERE.md)

**看起来最像实景的是阴天街面上的中景。** 在[烬堡街口](qa/evidence/brumere/camera/street_1.png)，近处湿石、灯下砖墙和雾后的厂房已经能读成三个距离层次。把视线移到[广场全景](qa/evidence/brumere/camera/arrival.png)，相似的窗格、过于整齐的街道和缺少行人的空地仍然很显眼。走到[驾驶位](qa/evidence/brumere/camera/driver_wide.png)，木、铜和皮革在同一束光下的反应已经有区别，圆管、接缝和座垫的轮廓仍然偏规整。

检查以玩家眼高、日常视角下的可见问题为准。下表按影响范围排序。勾选表示已改动并检查实机画面，仍有差距的部分单列在后面。对照页里拖动分隔线可观察改动，标为“补拍”的机位只有本轮画面。

## 逐项改进

| 完成 | 之前容易穿帮的地方 | 这次在游戏里改了什么 | 建议放大看的位置 |
| --- | --- | --- | --- |
| ☑ 01 | 背光木柜和驾驶位大片死黑，灯芯周围泛白 | 改用 AgX 色调映射，补足暗部环境光，压低辉光和暗角，控制局部锐化 | [驾驶位](qa/evidence/brumere/camera/index.html#driver_wide)的椅背与表壳 |
| ☑ 02 | 天空颜色单一，远处建筑像贴在同一层灰幕上 | 混合两套阴云天空，调整云层、低雾和高处的明暗过渡，保留煤气灯的暖色 | [雾铎入口](qa/evidence/brumere/camera/index.html#arrival)的屋脊、飞艇与钟楼 |
| ☑ 03 | 近看仪表时背景与主体同样抢眼 | 高画质用三条视线测距，平滑跟焦。近处轻微虚化远景，走远和俯瞰时恢复清晰。避免重复抗锯齿 | [仪表特写](qa/evidence/brumere/camera/regulator.png)与[俯瞰](qa/evidence/brumere/camera/survey_test.png) |
| ☑ 04 | 车轮、椅脚和柜上小物像悬空 | 加入局部接触阴影，站前使用反射探针补充屏幕外景物的反光 | [候客车](qa/evidence/brumere/camera/waiting.png)的轮底和车身 |
| ☑ 05 | 黄铜、皮革、瓷器和油漆的高光宽度接近 | 分开调整微表面法线与粗糙度，区分经常触摸处的亮铜和凹槽内的氧化层 | [茶具](qa/evidence/brumere/camera/index.html#tea_wide)与[驾驶舱](qa/evidence/brumere/camera/index.html#driver) |
| ☑ 06 | 表盘字挤在一起，玻璃有突兀白斑，机械零件太简略 | 重新排刻度、数字和单位，细化表玻璃边缘、方向盘、螺钉槽、铭牌及压票机弹簧 | [调节器](qa/evidence/brumere/camera/regulator.png)与[压票机](qa/evidence/brumere/camera/press.png) |
| ☑ 07 | 柜台像整块木箱，小件没有用途痕迹 | 补抽屉分缝、票柜编号、时刻表、行李缝线和吊牌，调整灯下纸面和茶水反光 | [售票亭](qa/evidence/brumere/camera/index.html#booking_wide)与[行李](qa/evidence/brumere/camera/index.html#cases) |
| ☑ 08 | 砖墙整片重复，橱窗缺纵深 | 混用六种砖石扫描，增补窗框、窗台、雨痕和弧形布篷。橱窗用视差模拟内景和帘幕 | [药房](qa/evidence/brumere/camera/index.html#apothecary)与[街角](qa/evidence/brumere/camera/corner.png) |
| ☑ 09 | 车站砖块尺度失真，钟面分格压字 | 调整站房砌体比例和积灰，重排罗马数字和分格，让转动指针在背光玻璃前形成清晰剪影 | [站房](qa/evidence/brumere/camera/station.png)与[钟面](qa/evidence/brumere/camera/clock.png) |
| ☑ 10 | 湿路面反光太均匀，轨道像连续挤出的模型 | 分开处理石缝、崩边、湿车辙和墙根积垢，补钢轨接缝、扣件、枕木错位和道砟变化 | [路面](qa/evidence/brumere/camera/index.html#paving)与[枕木](qa/evidence/brumere/camera/sleepers.png) |
| ☑ 11 | 山坡植被轮廓重复，岩壁和栈桥缺少尺度参照 | 改变树冠和弯曲程度，增加蕨类、石楠、碎石和岩苔。栈桥使用旧木板纹理和钉头，调整河口波纹 | [山岭](qa/evidence/brumere/camera/index.html#arrival_7)、[栈桥](qa/evidence/brumere/camera/timber.png)与[岸边](qa/evidence/brumere/camera/quayside.png) |

## 离直拍还有多远

- **差距最大的是城市生活和空间布局。** 广场没有行人，街边车主要是静态陈设，连排房在长街和高处暴露出模块重复。优先需要不同开间、屋顶、街角布局和有日常活动的人群。
- **近距离仍有明显建模痕迹。** 大量物件边缘太直，软垫缺少受力形变。橱窗用视差近似室内，侧看时还会穿帮，店铺仍不可进入。
- **运动中要继续检验光影。** 局部阴影和静态探针无法完整反映移动物体，屏幕空间反射也会丢失画面外的细节。对焦依赖碰撞面，透过玻璃或细栏杆时可能选错主体。静帧无法证明行走时没有闪烁或焦点跳动。

## 实测与代价

Godot 4.8，Vulkan Forward+，RTX 5070 Ti Laptop GPU，1600 × 900。63 组旧版与本轮输出使用相同机位，包含地图和界面。蒸汽、列车、云雾、飞艇的相位可能不同。另外 12 个补拍机位及 5 张画质与俯瞰检查图不参与前后统计。

| 项目 | 上一轮 | 本轮 |
| --- | ---: | ---: |
| 全部采样中 RGB 三通道均低于 8 | 9.10% | 0.53% |
| 全部采样中 RGB 三通道均高于 247 | 0.012% | 0.025% |
| 雾铎入口平均亮度指数，0 至 255 | 87.21 | 84.13 |
| 每帧平均绘制调用 | 750.6 | 768.7 |
| 每帧平均提交图元 | 281.8 万 | 304.6 万 |

[亮度采样](qa/evidence/brumere/camera/levels.csv)从像素 (6, 6) 起，在两个方向每隔 12 像素取一点，每版共 628,425 点。亮度指数按 sRGB 编码值加权，权重依次为 0.2126、0.7152、0.0722。它只帮助定位丢失的暗部和高光，不能换算成真实感评分。[渲染计数](qa/evidence/brumere/camera/draws.csv)显示平均绘制调用增加约 2.4%，提交图元增加约 8.1%。尚未测量持续游玩的帧率变化。

[高](qa/evidence/brumere/camera/lens_high.log)、[中](qa/evidence/brumere/camera/lens_medium.log)、[低](qa/evidence/brumere/camera/lens_low.log)三档均通过相机检查。高档仪表机位对焦约 1.08 米，中低档关闭近摄景深和站前反射探针。离开星球时恢复视口设置。[全线检查](qa/evidence/brumere/camera/brumere_routes.log)通过 15,829 个铁路顶点。[雾铎至烬堡](qa/evidence/brumere/camera/brumere_crossing.log)连续实跑 24.64 公里，[岬港至盐湾](qa/evidence/brumere/camera/brumere_coast.log)约 2.18 公里，均未失去地面接触或切换场景。

## 复拍

在工程根目录执行。保留 `-- camera` 可将输出写到 `qa/evidence/brumere/camera/`，保留上轮对照原图。下列命令更新画面，表中的统计来自本轮留档。

```sh
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_views.gd -- camera
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_optics.gd -- camera
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- camera quality=high
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- camera quality=medium
godot --path game --audio-driver Dummy --resolution 1600x900 -s res://tests/brumere_camera.gd -- camera quality=low
```

本轮复用工程内的[天空、岩壁和旧木板](game/worlds/jing/materials/SOURCES.md)及[砖石与其他表面扫描](game/assets/surfaces/SOURCES.md)。
