# REDSHIFT · 环境光照第一轮

**水面更新**　第一轮 SDFGI 曾覆盖水材质自带的倒影。临水码头的图片已更新。[对照修复前后的水面](水面反射实机对照.html#river)　·　[查看回归测试与桩脚遮蔽](WATER_REFLECTION.md)

本轮只处理墙体和地面的漫反射染色，以及低强度的后续反弹。布吕梅尔和镜岚的高画质 Forward+ 路线已接入。空间站、其他星球、人物模型、体积雾和直射光微阴影沿用原设置。

[查看实机对照](间接光实机对照.html)　·　[售票窗口](间接光实机对照.html#hall)　·　[镜岚茶铺](间接光实机对照.html#jing_teahouse)　·　[白桦林缘](间接光实机对照.html#birch)

## 接入方式

- `game/scripts/surface_bounce.gd` 管理每张地图自己的光照。高画质场景准备完毕后开启 SDFGI，镜岚重新布置目的地区块时暂停，退出地图时断开监听。仅在新节点加入时分类，不逐帧扫描整张地图。中低画质、无渲染设备或传入 `-- bounce=off` 时跳过。
- 四级光照网格，最近一级的单元边长 12.5 厘米，环境资源报告的最大距离为 128 米。启用天空采样和探针遮挡，反馈系数为 0.34。这个系数控制上次间接光参与后续计算的强度，不能换算成精确的光线反弹次数。网格尺寸与 512 米的浮动原点步长对齐。原有屏幕空间间接光和近距离遮蔽继续工作。
- 布吕梅尔把车站、街区较厚的砖石和木墙从混合绘制批次里分离，避免让细木条、货架和摆件堵住窗口。针对原有阴天天空校准间接光，环境能量为 2.85，太阳间接光系数为 0.32。镜岚由近中景地形与房舍、楼塔、城墙等主体参与。
- 布吕梅尔的草地在生成草丛时，按四种群落、生长密度和空地记录覆盖率。近景光照使用与地面共用顶点位置的反射面，按覆盖率混合土壤和植被的线性反射色。它只进入阴影与光照计算，相机仍看原来的草地。这个近似以约 4 米的地形网格采样，无法表现单片草叶随风移动的反光。铁路和空地不按整片青草处理。
- 摆动的叶片、列车和小物件可以接收间接光。它们不写进静态距离场，因此无法提供随运动实时变化的遮挡和反弹。本轮没有加入硬件 RTGI、RTAO 或 Lumen。植被的细小直射影仍由原有投影系统处理。

## 验证方法与结果

白球只存在于测试场景。镜头背向砖墙或从草地向上仰拍，关闭 SSIL、SSR 和泛光。接收球不投影，表面为中性无镜面反射材质。测试保持相机、天气、曝光与太阳直射不变，把对应砖材或长草地表的反射色按线性亮度转灰，再恢复原色。每次清空光照历史并等候 120 帧，另做一次去色复测。下表取 1920 × 1080 PNG 中心 64 × 64 像素的通道均值，单位为 0–255 的显示码值，不能解释为物理照度或百分比。

| 同场景差值 | 砖墙旁 | 草地上方 |
|---|---:|---:|
| 恢复反光源颜色后的 RGB 变化 | +25.52，−4.37，−18.51 | −14.24，−2.13，−17.71 |
| 主色偏移 | 红减绿增加 29.89 | 绿减红增加 12.12 |
| 恢复太阳反弹后的 RGB 变化 | +68.06，+37.89，+18.08 | +54.50，+56.89，+38.85 |
| 开启后续反弹后的 RGB 变化 | +4.56，+3.87，+2.80 | +4.70，+6.60，+6.29 |
| 原点切换后最初 12 帧最大通道偏差 | 0.021 | 0.110 |
| 原点切换稳定后最大通道偏差 | 0.006 | 0.120 |

- 染色对照取原色结果减去两次去色结果的均值。草地的绿色偏移是绿色相对于红色和蓝色占比上升。太阳对照仅将太阳的间接光系数设为零，保留直射和天空。反弹对照只将反馈改为零。
- 在不重启 SDFGI 的情况下执行游戏中的 512 米原点平移，保持镜头和球的世界位置，检查最初 12 帧与第 120 帧。此项检验两处静止接收面，不覆盖所有动态天气和高速移动。
- 自动检查要求色差方向正确且达到 3 级，绿蓝差至少 2 级。去色复测 RGB 差向量长度至多 1.5，太阳与反馈响应长度分别至少 2 和 0.3。坐标切换后前 12 帧的单通道均值最大偏差至多 3 级，稳定后 RGB 差向量长度至多 2。
- 实景 12 个机位每组在同一场景切换 SDFGI，保留原有 SSIL、反射、曝光和色调映射。暂停游戏时间，关闭和开启分别等待 56、96 帧再保存 PNG。对照左图仍有原有屏幕空间光照。可在页面按 A / D 切换机位，按 Z 启用放大镜。
- 运行环境为 Godot 4.8 stable，Vulkan Forward+，RTX 5070 Ti Laptop GPU。12 个机位实测开启后显存增加 371–372 MiB。每个状态记录最后 32 帧的 GPU 耗时，单次测试不同机位波动较大，不能据此承诺固定帧率。布吕梅尔售票窗口上方招牌偏暗，建议后续做室内遮蔽时复查。布吕梅尔结束时仍有 `OpVectorExtractDynamic is not supported yet.` 输出，帧图与测量均已写出。
- 画质和生命周期检查覆盖高、中、低、手动关闭及无渲染设备。两张地图的植被、布吕梅尔灯光、跨星球旅行回归通过，GPU 光学测试通过 168 项。

## 复测

在项目根目录运行，使用 Godot 4.8 控制台程序替换下列 `godot`。PNG 输出到 `qa/evidence/bounce/`，查看对照时须保留同目录结构。截图在本地生成，不随游戏打包。

```powershell
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/bounce_receiver.gd -- quality=high
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/bounce_brumere.gd -- quality=high
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/bounce_jing.gd -- quality=high
godot --path game -s res://tests/bounce_lifecycle.gd -- quality=high
godot --path game -s res://tests/bounce_lifecycle.gd -- quality=high bounce=off
```

## 开源技术参考

- 采用引擎自带的 SDFGI，按静态反射源和动态接收物分类，参考 [Godot 的 SDFGI 指南](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_sdfgi.html) 和 [Environment 的反馈说明](https://docs.godotengine.org/en/stable/classes/class_environment.html#class-environment-property-sdfgi-bounce-feedback)。
- 排查地表反光源时查阅了 [Godot 场景剔除源码](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_scene_cull.cpp) 与 [GI 后端](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/environment/gi.cpp)。实测把地表反射面图层清零会丢失贡献，最终保留有效图层，使用仅投影模式。
- 参考了 [Godot 图形设置示例](https://github.com/godotengine/godot-demo-projects/tree/master/3d/graphics_settings) 和 [NVIDIA RTXGI DDGI 算法说明](https://github.com/NVIDIAGameWorks/RTXGI-DDGI/blob/main/docs/Algorithms.md)。本轮没有引入外部二进制依赖、第三方模型或贴图。
