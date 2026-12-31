# 远景第二轮复拍 · 细线、窗格和转镜

[实机对照](全游戏远景实机对照.html)　·　[原始测量区](qa/evidence/horizon/revised_metrics.json)　·　[局部测量区](qa/evidence/horizon/revised_zone_metrics.json)　·　[逐机位 GPU 数据](qa/evidence/horizon/revised_gpu.json)　·　[第一轮记录](HORIZON.md)

对照页默认左边为上一轮，右边为本轮。「累计变化」显示两轮之前的画面与现在的差别。「转镜慢放」可逐帧拖动，按住 Q 可以临时看完整左图。画面来自同一组镜头的 Godot 实机输出。

## 哪些改善可以复现

在四地 27 个机位拍摄了 54 张静帧和 21 组连续画面。每组 19 帧，新旧使用相同镜头和取样区域。每帧水平转动约三分之一像素，间隔三帧按镜头方向对齐，测量亮度残差和 RGB 差值的极差。采用 8 位显示值，越低表示同一位置的帧间变化越小。车辆、纸鸢、树叶等实际运动仍会进入统计。[归档检查](qa/horizon_archive_revised_check.log)

**21 组亮度和色差残差都比上一轮低**。逐机位计算相对变化再取中位数，亮度残差下降 14.6%，色差残差下降 6.9%。横向相邻像素亮度梯度也下降 5.7%，区域亮度标准差下降 0.7%。一些细小边缘会偏软。若与两轮工作前的最初版本比较，仍有空间站住宅街长焦和镜岚浮岛俯瞰两处的亮度变化高于最初值。

| 代表视角 | 上轮亮度残差 | 本轮亮度残差 | 上轮横向梯度 | 本轮横向梯度 |
| --- | ---: | ---: | ---: | ---: |
| [空间站住宅街](全游戏远景实机对照.html?motion#station_optic) | 2.690 | 2.559 | 8.80 | 9.38 |
| [镜岚城楼](全游戏远景实机对照.html?motion#jing_optic) | 1.350 | 0.959 | 5.85 | 5.29 |
| [镜岚石桥](全游戏远景实机对照.html?motion#jing_bridge) | 1.542 | 1.112 | 4.83 | 4.54 |
| [布吕梅尔钟塔](全游戏远景实机对照.html?motion#brumere_optic) | 1.003 | 0.887 | 3.70 | 3.56 |
| [维斯珀玻璃塔](全游戏远景实机对照.html?motion#vesper_optic) | 1.362 | 1.166 | 5.02 | 4.80 |

### 空间站仍需注意的区域

住宅街的右侧建筑亮度残差从 2.78 降到 2.21。单独看远端外墙，残差从 2.87 降到 2.22，横向梯度从 14.02 到 14.05。车道与树冠区域从 2.88 升到 3.32，横向梯度从 4.32 升到 6.06。移除旧平面后，观察区能看见原来被遮住的标线、车轮和灯杆。不能据此把多出来的变化全部算作物体运动或全部算作闪烁。

## 本轮实现

- **历史帧与运动矢量**　[相机重投影](game/scripts/micro_response.gd)先计算相对位移，再转换坐标，降低大世界坐标相减的误差。Godot 的渲染投影带有采样偏移，速度通道已扣除偏移，现将两者换算到同一光栅位置。[颜色处理](game/scripts/horizon_history.gd)逐个检查四个深度样本，使用五次双线性读取近似三次插值，并按局部色度、遮挡变化和速度限制历史权重。只有细线两侧都能找到背景时才允许局部补偿。前景快速移开时丢弃旧颜色。[响应掩码](game/shaders/compute/micro_response.glsl)区分多点同向变化和交替闪动。沿用两张历史颜色缓冲，没有增加全屏模糊。
- **空间站和维斯珀**　[构件调度](game/scripts/city_horizon.gd)用局部坐标打散同尺寸零件的进入时刻，为进入和退出设置不同阈值。256 个等宽构件按每步 0.001 像素/米拉近，每步最多进入 3 个。[车辆](game/scripts/traffic_flow.gd)尽量保持跨帧的实例编号，减少车辆移出视锥时其他车辆运动向量错配。站区不再用 427 米外的简化平面盖住路面。[标线](game/shaders/relay_lane.gdshader)计算像素实际覆盖的油漆面积，停车灯和立柱保留实体。首次试拍遇到站区材质参数槽不足，改为按材料分组共享，复拍未再报错。[连续性 11,040 项](qa/horizon_city_continuity_check.log) · [城市 1,666 项](qa/horizon_city_horizon_check.log)
- **镜岚**　39 个原型从 114 组额外索引增至 222 组。屋面、梁架、细雕与外轮廓分开切换。五孔桥从三档增到五档，三角形数依次为 163,352、136,832、118,448、100,132、81,116。十度镜头的整帧图元计数从 12,806,682 降至 6,382,256。原型统计中的顶点与索引等数组合计约 289 MiB，这不是全场景显存读数。[几何与索引检查](qa/horizon_jing_horizon_check.log)
- **布吕梅尔**　车站四档都保留玻璃、拱窗与站棚，街区保留突窗、老虎窗、跨街廊桥和部分屋顶设施。调整钟盘、瓦纹和窗格的细线过滤。验证 5 座车站和 120 个街区，覆盖 370 处突窗、756 扇老虎窗及切换边界。[连续性 733 项](qa/horizon_brumere_horizon_continuity_check.log)
- **维斯珀架空电线**　[线缆几何](game/scripts/vesper/rail_wires.gd)标注弧形跨线和接触线的物理半径。[材质](game/shaders/vesper/rail_wires.gdshader)在直径小于 0.95 像素时沿圆截面法线增宽，半径最多增加 84% 且不超过 3.7 厘米，压低细金属切面的亮斑。代价是极细电线看上去略粗。没有改变近处接触点或支架。[接触网和净空 197,450 项](qa/horizon_vesper_rail_wires_check.log)

## 细线与遮挡的独立验证

[架空线试验](game/tests/horizon_cables.gd)在 216 米处使用 13 根实体圆导线，原始投影宽度为 0.65 输出像素，画面上下移动 32 帧。检测目标高度上下共 3 像素内最深的线条像素，若与浅色背景的红通道差不足 24 级，记为弱对比点。每档各 102,752 个取样。关闭和开启补偿使用同一套时序重建，结果只说明该受控条件下的可辨度。

| 输出 960 × 540 | 未补偿弱对比点 | 补偿后弱对比点 | 平均对比度 |
| --- | ---: | ---: | ---: |
| [原生尺寸](qa/horizon_wires_native.log) | 12,856 | 0 | 38.31 → 64.30 |
| [67% 内部尺寸](qa/horizon_wires_scaled.log) | 38,142 | 32 | 27.31 → 62.96 |

[通用栏杆试验](game/tests/horizon_temporal.gd)使用无专属增宽的实体栏杆。原生尺寸下，1.25 和 2.4 像素栏杆平移残差从 6.46、9.42 降到 4.39、4.82。2.4 像素栏杆的边缘梯度也从 44.61 降到 37.79。**0.65 像素栏杆仍有问题**，平移残差原生从 5.39 到 5.48，67% 内部尺寸从 3.58 到 4.20。该档的边缘梯度分别从 9.18、7.21 升到 10.46、8.35。前景移开和镜头跳切后，在指定位置均未测出亮度残留。这个试验不能证明所有运动物都没有残影。[上轮原生](qa/horizon_rails_previous.log) · [上轮 67%](qa/horizon_rails_previous_scaled.log) · [本轮原生](qa/horizon_rails_final.log) · [本轮 67%](qa/horizon_rails_final_scaled.log)

## 性能与回归

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900，固定高画质机位。每个镜头预热到第 80 帧，取末 24 帧 GPU 耗时排序后第 13 个，再按地图取中位数。67% 指内部宽和高各为输出的约 67%。统计不包含整个游戏的 CPU、流送与顿帧情况，不能折算为全图稳定帧率。

| GPU 毫秒 | 上轮原生 | 本轮原生 | 本轮 67% |
| --- | ---: | ---: | ---: |
| 空间站 | 6.53 | 7.18 | 5.95 |
| 镜岚 | 10.13 | 9.63 | 7.96 |
| 布吕梅尔 | 5.98 | 6.20 | 4.78 |
| 维斯珀 | 5.17 | 5.91 | 4.28 |
| 全部 27 处 | 6.68 | 7.09 | 5.08 |

镜岚十度长焦从 10.60 毫秒降到 8.81 毫秒，暮色机位从 9.62 毫秒升到 12.18 毫秒。空间站近景 67% 的一次读数为 10.85 毫秒，超过同机位原生 8.58 毫秒。低内部分辨率并非每个机位都更快。复拍过程中遇到一次窗口高度偏差 1 像素，已重新渲染并复验全部输出尺寸。布吕梅尔仍有既有的 `OpVectorExtractDynamic is not supported yet.` 驱动提示。

[六处水面](qa/horizon_water_revised.log)、[13 条材质和定距接触阴影](qa/horizon_shaders_revised.log)、[187 项渲染设置](qa/horizon_optics_revised.log)、[实机星球间往返与采样恢复](qa/horizon_travel_revised.log)通过。

仍为 Godot 原生分级网格与 FSR2 管线。离散档位、屏幕空间遮挡和反射范围仍有限。没有加入 Nanite、全场景八面体代理、完整 RVT、VSM、公里级距离场阴影或硬件光追。未调整角色模型和星球内连通方式。

## 复测

在[第一轮](HORIZON.md)四条实机命令的游戏参数末尾追加 `refine`，再追加 `scaled render_scale=0.67` 可另拍低内部尺寸版本。使用 `qa/horizon_<地图>_revised.log` 和 `qa/horizon_<地图>_revised_scaled.log` 保存控制台输出，空间站地图代号为 `ch01`。截图与测量在 `qa/evidence/horizon`。对照页内的性能数据和图注为本次归档值。

```text
godot --path game --headless -s res://tests/horizon_check.gd -- refine
node tools/skyline_metrics.cjs --horizon --refine
node tools/skyline_metrics.cjs --horizon --refine --zones
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 960x540 --fixed-fps 30 -s res://tests/horizon_temporal.gd
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 960x540 --fixed-fps 30 -s res://tests/horizon_cables.gd
```

最后两条命令另加 `-- scaled` 可验证较低内部尺寸。

本轮核对了 Godot 的[投影矩阵构造](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/storage_rd/render_scene_data_rd.cpp)和[速度输出](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl)，并参考 [AMD FSR2 集成文档](https://gpuopen.com/manuals/fidelityfx_sdk/techniques/super-resolution-temporal/)、[时序抗锯齿研究综述](https://research.nvidia.com/labs/rtr/publication/yang2020survey/)及 [Playdead 时序重投影开源项目](https://github.com/playdeadgames/temporal)。本次使用项目内实现，没有引入第三方运行库。
