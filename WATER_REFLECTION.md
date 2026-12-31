# REDSHIFT · 水面反射修复与桩脚遮蔽

[查看石拱桥](水面反射实机对照.html#river)　·　[查看青窑埠](水面反射实机对照.html#quay)　·　[查看布吕梅尔栈桥](水面反射实机对照.html#pier)　·　[只比较接触阴影](水面反射实机对照.html#prow_contact)

## 第一轮回归

高画质开启 SDFGI 后，镜岚石拱桥下面出现了矩形色块，青窑埠和布吕梅尔的桩柱在水中变成笔直的长条。第一轮测了画外反光，却没有单独检验水体倒影的轮廓。之前的码头对照现已换成修复版，问题画面保存在新对照页的左侧。

同一场景切换实例设置，复现了以下差异。

- 保持 `GI_MODE_DISABLED` 时，前向渲染会把当前像素后方不透明物体的间接镜面反射写到透明水面上。原先传给 `RADIANCE` 的自定义倒影受到了覆盖。
- 改为 `GI_MODE_DYNAMIC` 后，石桥下的矩形消失，但水面同样丢失了精细的拱洞和木桩倒影。
- 最终仅在启用间接光的水材质中使用 `ambient_light_disabled`，独立计算水面的环境反光。原有屏幕射线命中时采用实际岸景，未命中时按反射方向采样与当前天空共用的 HDR 贴图，并用水面视角、粗糙度与镜面强度调节混合。保留直射光、高光、波面法线、泡沫、透射、水下视角和大气雾。陆地 SDFGI 仍然开启。

渲染顺序可查阅 [Godot 4.8 Forward+ 的间接光实例标志](https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp#L958-L987) 和 [透明材质的自定义反光与后续 GI 合成](https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl#L1597-L1914)。未引入外部二进制依赖。

## 第二轮的局部接触阴影

- 镜岚的分水尖按石桥实际断面计算。对每个朝水面采样点的竖直面计算投影立体角，考虑尖端两侧斜面、水位、露出高度和距离。桥洞中央不生成遮挡。
- 青窑埠按低平台、长栈桥和靠岸高桩的不同间距计算。布吕梅尔沿用潮水模拟的桩位和 0.425 米半径。采用有限高度圆柱估算天空可见比例，波面升降时同步调整。
- 两地只减少被遮挡方向上的天空反光和局部漫反射补光。已命中真实场景的反射光不会再被这项遮蔽压暗。该方法用场景几何尺寸近似局部可见性，参考 [GPU Gems 2 的几何遮蔽方法](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-14-dynamic-ambient-occlusion-and) 和 [可见角度与薄物体遮蔽研究](https://arxiv.org/abs/2301.11376)。

## 实机复测

Godot 4.8 stable，Vulkan Forward+，RTX 5070 Ti Laptop GPU，1920 × 1080，固定 60 Hz 模拟步长。全部 13 个机位分别输出旧水面关闭 GI、旧水面开启 GI、修复版开启 GI。每组内冻结游戏时间，同机位每个状态等候 96 帧，保持 FSR2 采样相位一致。7 个机位额外关闭水边遮蔽并复测。页面单列其中 4 个近景专门观察接触阴影。

以关闭 SDFGI 的旧水面为参照，在固定矩形内取 8 位显示图亮度逐像素绝对差的均值。单位为 0–255 的显示码值。这个指标用于捕捉倒影回归，不能代表物理亮度或整幅画面的真实度。

| 局部区域 | 第一轮开启 SDFGI | 修复后开启 SDFGI |
|---|---:|---:|
| 青窑埠木桩下方 | 47.03 | 2.08 |
| 石拱桥下 | 14.45 | 1.64 |
| 布吕梅尔铁桩下方 | 8.15 | 1.07 |
| 栈桥下近景 | 43.54 | 2.23 |
| 石墩尖端 | 10.15 | 4.68 |
| 铁桩水线 | 7.70 | 2.33 |

独立切换接触遮蔽时，石墩尖端附近平均变化 2.296 级，木桩和铁桩近景分别为 0.215、0.738 级，石拱桥外的对照水域小于 0.001 级。以上 6 个区域的重复对照平均误差最高 0.005 级。光学回归 184 项通过。两张地图的潜水和回到水面、入水反馈、波场与波包测试、跨星球旅行也通过。布吕梅尔进程结束时仍有此前出现的 `OpVectorExtractDynamic is not supported yet.` 输出。

## 复测入口

在项目根目录运行下列命令。截图输出到 `qa/evidence/water_gi/`。测试使用本地存档隔离时，可在运行前指定独立的 Godot 用户目录。

```powershell
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/water_gi_jing.gd -- quality=high
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/water_gi_brumere.gd -- quality=high
godot --path game --headless -s res://tests/water_gi_check.gd
godot --path game --windowed --fixed-fps 60 -s res://tests/planet_optics.gd
```

## 边界

本轮仅调整镜岚、布吕梅尔的水面及指定桥墩、栈桥附近的环境遮蔽。高画质用独立的水面环境光近似，屏幕外建筑仍无法完整映入水面。天空方向采样、漫反射补光和粗糙度处理与原生预滤波天空存在差异。关闭 SDFGI 的常规材质继续走原有反光路径。树冠、树根、室内角落的精细遮蔽和尚未开始的人物建模均不在本轮范围内。
