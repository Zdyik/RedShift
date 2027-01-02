# 镜岚 · 云海与仙境

[八组参考与实拍](镜岚云海与仙境实机对照.html)　[56 秒无声实机短片](qa/evidence/jing_azure/Cloudflight.mp4)

从绛京按 6 标记太虚宫，按 R 御剑，到岛根附近从下向上穿过云层。绕到背阳一侧看瀑布，沿悬桥上方回望城池。U、I、O 依次标记凌霄剑宗、百草丹谷、摘星阁。按 N 切换午后、落霞、星夜和晨雾。标记只指路，飞行仍在镜岚连续地图内进行。

## 参考图怎样用在实景里

- 晴空、晚霞、晨岚分别对照云峰形体、向阳的透光边和背阴的冷色。八张生成参考保存在 `qa/evidence/jing_azure/reference/`。另生成了两张云峰素材 `sky_anvil.png`、`sky_castle.png` 放在 `game/worlds/jing/materials/`。只取轮廓和明暗，远天按太阳方向、天色和天气重新着色。两种轮廓会复用，远天没有逐朵可穿行的体积。
- 高空云与岛间云共用 `cloud_banks.gd` 的 96³ 双通道密度纹理。高空云在约 1280 至 2690 米的弯曲层中积分。普通与高画质每条视线最多采样 14 和 32 步，放在 [Godot 天空着色器的半分辨率通道](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/sky_shader.html) 中。日月、星河和远天云峰在主通道合成。高画质地表以相同世界坐标和时间采样两层云影，普通档地表保留简化阴影。水面反射的高画质天空使用 8 步近似，间接光环境贴图按时间、距离和天气更新，有一定延迟。
- 太虚宫和穿云参考强调岛根时隐时现、桥面仍可辨认。`mountain_sea.gdshader` 让岩壁深度截断采样，并估算六岛对云体的遮光。近云两档上限为 23 和 38 步，远谷为 15 步。清理旧岛高度残留的 13 片雾。太虚宫与百草丹谷共 12 处出水口加入分流与飞沫，雾虹只在晴天合适视角可见。
- 三宗门各有谷底、松林、背坡与桥下的局部云雾。高画质另有岩架、高松与山门处的细雾。看剑宗悬剑周围的流光、丹谷药鼎的烟缕与花圃浮光、摘星阁浑天仪上的七星与环形光轨。悬剑是陈设，不增加拾取或战斗规则。

## 复拍和复测

取景脚本挂载镜岚场景，停用角色操作，隐藏界面，固定机位与时段。风、云和烟没有逐帧对齐。改前组包含本轮开始时的 25 个机位和上轮同场景的 31 个机位。雾虹近景与月夜星台是新补拍。普通和高画质各有 58 张 1600 × 900 实拍。短片按固定时间步长录制，含 13 段镜头和 1680 帧。片段之间切换机位，8 至 15 秒为连续升空镜头。

在项目根目录用 Godot 4.8 控制台程序运行。下列命令以 godot 表示本机程序。第一条不会覆盖截图，第二、三条会重拍对应目录。

```text
godot --path game --windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 -s res://tests/jing_azure.gd -- photo quality=high bench pick arch falls stream cradle veil cliff dawn aroma midnight
godot --path game --windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 -s res://tests/jing_azure.gd -- photo quality=high
godot --path game --windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 -s res://tests/jing_azure.gd -- base
```

`jing_azure_film.gd` 按高画质命令运行会在实拍目录写入临时 MJPEG 帧流。需按每秒 30 帧编码为 MP4 才能在对照页播放。保留 `qa/evidence/jing_azure` 与页面的相对位置。

Godot 4.8，Vulkan Forward+，RTX 5070 Ti Laptop，1600 × 900。以下为高画质预热后每个机位连续 150 帧的整个视口 GPU 耗时，单位毫秒。此项不覆盖玩家操作、CPU 流送和所有天气。过程记录见 `qa/azure_bench.log`。

| 机位 | 中位数 | P90 | P99 |
| --- | ---: | ---: | ---: |
| 晴空 | 11.01 | 12.89 | 13.78 |
| 岛下穿云 | 11.85 | 12.58 | 13.79 |
| 夕照飞泉 | 15.35 | 16.15 | 17.42 |
| 飞瀑近景 | 15.50 | 16.19 | 17.98 |
| 云中悬桥 | 13.86 | 14.47 | 15.64 |
| 晨间悬桥 | 14.10 | 14.21 | 14.28 |
| 炉烟近景 | 20.70 | 21.69 | 23.81 |
| 月夜星台 | 18.21 | 19.15 | 21.14 |
| 六岛全景 | 14.38 | 15.16 | 15.79 |

首次连续取景时夕照飞泉与云中悬桥出现 49.55 和 41.60 毫秒的短窗口中位数，独立复测没有复现，原因未确定。炉烟与星台仍超过每帧 16.67 毫秒。单独开关飞瀑与飞沫时，飞瀑近景的中位数从 15.03 增至 15.69 毫秒，雾虹近景从 15.11 增至 15.58 毫秒。

云体、太虚宫、升空、宗门环境、两档宗门通行、12 处出水口及天气检查通过。可复用 `game/tests/` 下的 `jing_billows.gd`、`jing_taixu.gd`、`jing_orders.gd`、`jing_summit_weather.gd`、`jing_spray.gd`、`jing_spray_cost.gd`、`air_weather.gd` 和 `planet_weather.gd`。
