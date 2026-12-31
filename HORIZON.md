# REDSHIFT · 全游戏远景与长焦验收

[打开实机对照](全游戏远景实机对照.html?first)　·　[21 个转镜区域的数据](qa/evidence/horizon/metrics.json)　·　[实机归档检查](qa/relief_horizon_archive.log)

本轮以高画质为主。覆盖空间站室外街区和三张星球地图，没有改人物建模、地图连通性或星球间加载方式。建议先看[镜岚十度镜头](全游戏远景实机对照.html?first#jing_optic)、[钟楼侧面](全游戏远景实机对照.html?first#brumere_spire)、[空间站住宅街](全游戏远景实机对照.html?first#station_optic)和[维斯珀玻璃塔](全游戏远景实机对照.html?first#vesper_optic)。切换「转镜慢放」可以拖动进度条逐帧检查。

后续改进见[第二轮远景复拍与验收](HORIZON_REFINEMENT.md)。

## 五项要求的进度

| 项目 | 已接入 | 当前边界 |
| --- | --- | --- |
| 远景几何 | 按投影尺寸选择同一网格的多档索引，按视锥和构件宽度筛选实例，重要结构保留立体截面 | Godot 原生索引仍按离散档位切换，未实现 Nanite 逐簇流送、逐三角形剔除或全地图八面体代理。主体仍受各自的流送和裁剪距离约束 |
| 材质和纹理 | 13 条建筑、桥梁、金属与玻璃材质路径接入按屏幕导数过滤的三向扫描细节。地表按像素覆盖调节，湿地接地数据按页预取 | 颜色和法线仍使用常驻纹理及 mip 层级。没有把全游戏改为 RVT，未逐件覆盖全部墙体与金属资产 |
| 远景光影 | 长焦和高处延伸外层级联阴影，新增屏幕空间接触阴影。高空减薄散射，保留原有雾带、港口和林下体积雾。扩大雨夜街区反射数据 | 仍使用级联阴影、残余高度雾和现有反射算法。无虚拟阴影页、公里级距离场投影、全场景硬件追踪或通用辐射缓存 |
| 动态生机 | 飞禽按实例批次绘制，列车整列裁剪，保留转动钟针、飞艇、沿街车流与信号灯 | 轨迹部分仍在 CPU 更新。未将所有动态物体迁到 GPU，也未引入 Niagara |
| 时序抗锯齿 | 高画质户外使用 Godot Forward+ 的 FSR2。修正上一帧深度重投影，加入远处亮度和颜色的历史过滤，支持低内部尺寸重建 | 驾驶舱、站内部分区域和不支持的设备保留原有抗锯齿路径。透明物遮挡、快速运动和极细轮廓仍可能产生残影或跳点 |

## 四地改动与证据

**镜岚**　城镇建筑入场半径从 1,510 米增至 2,160 米，退出半径 2,272 米。39 款建筑原型共享顶点，打包 114 组额外索引，保留飞檐和脊饰。五孔石桥近、中、远分别为 163,352、118,448、81,116 个三角形，保留桥柱、栏芯、拱腹与通行面。地表以像素覆盖控制岩纹、稻田细行和碎石。17 只已有飞禽和 14 只迁徙仙鹤放入 3 个实例批次，保留每只的振翅相位。[几何和飞行检查](qa/jing_horizon_jf.log) · [地图通行](qa/horizon_route_final_jf.log)

**布吕梅尔**　车站远景保留百叶、塔顶收边、钟盘和指针。高架桥拱肋用 1,920、1,152、768、384 个三角形，四档包围盒一致。曾发现最远档拱顶下降约 22 厘米，已固定拱顶和支座。高画质地面相机远裁剪至少 3,180 米，长焦或高空最远 4,500 米。卵石接地数据用原有 4 MiB 的 64 页，按可见位置每帧最多预取两页，核对世界坐标后才复用。长焦时降低近处遮挡引发的误对焦。[拱肋与街区检查](qa/horizon_brumere_profile.log) · [地表页和原点迁移](qa/horizon_brumere_ground.log) · [灯具、变焦与裁剪恢复](qa/relief_hbrum_light.log) · [跨区路线](qa/horizon_brumere_routes.log)

**空间站**　住宅区取消整栋方盒替换。外机、雨篷、广告牌和支架依据镜头投影调整可见范围。住宅街曾在 427 米后用三根粉红棱柱代替每株樱树，与 445 米内的真树交叠。现在同株枝干、花叶和座池分区绘制，延伸至 2,680 米，实际还受镜头与街区可见性约束。[树冠检查](qa/city_horizon_ch01_canopy.log) · [城市投影检查](qa/city_horizon_city_horizon.log)

**维斯珀**　保留主体、连桥、塔冠和警示灯，天轨列车由约 505 米逐节剔除改为最远 960 米整列剔除。原有 1,500 米远裁剪和 225 街区驻留窗口保留。雨夜路面和车辆使用的店招反射数据从 3×3 扩为 5×5，每个单元储存真实店招位置、高度、印刷页和线性颜色，覆盖附近离屏光源。以路面足迹和距离控制反射权重，从原先 79 米内延伸至最多 373 米。额外 16 个街区的反射数据在区块加载完成后重新提交，解决跨区时旧店招滞留。主灯逻辑仍用中心九格。[城市 1,760 区块与缓存检查](qa/relief_horizon_vesper_city.log) · [地面接触](qa/relief_horizon_vesper_contacts.log) · [天轨](qa/city_horizon_vesper_skyrail.log) · [架空线](qa/city_horizon_vesper_rail_wires.log)

## 材质、光影与时序处理

- [三向材质代码](game/shaders/horizon_surface.gdshaderinc)使用上一轮的五层线性扫描数据，8 米和 32 米的重复周期都能整除星球的原点迁移步长。移动空间站使用站体米制坐标。跳过投影权重接近零的轴，避免对平行墙面浪费各向异性采样。粗糙度保留未解析法线的方差，湿面降低额外扰动。灯牌对图集内单独的招牌做覆盖估计，钟盘压低无法分辨的接缝和随机变化。
- [接触阴影](game/scripts/contact_horizon.gd)在不透明深度缓冲上朝主光方向检查最多 12 个样点。根据镜头换算步长，以局部平面排除自身，并限制边缘和高亮处的叠加。星球端从 430 米开始渐退，到 800 米归零，站区为 370–730 米。离屏遮挡物无法通过屏幕空间追踪。受控测试使用 9° 镜头，在 45、275、560 米处分别测到 1,504、4,405、2,022 个采样点变暗，同条件复拍均未测出两级以上的变化。930 米对照组为零。[13 条材质路径与定距检查](qa/relief_hshader.log)
- [历史帧处理](game/scripts/micro_response.gd)将渲染器的反向深度和 Y 轴映射回重投影使用的坐标。转镜时按运动矢量、遮挡变化和局部明暗范围限制旧颜色。相机跳转、原点迁移、焦距突变与错帧时清空对应的历史权重。[历史颜色过滤](game/scripts/horizon_history.gd)需要两张 RGBA16F 缓冲，1600 × 900 约增加 22 MiB，1920 × 1080 约增加 31.6 MiB。没有新增镜头运动模糊。
- 地表锚点测试需要图形设备读取实例。无图形设备的首轮无法取回变换，随后用实机复核了 1,091 个锚点，最大高度误差约 0.01 毫米。[锚点实测](qa/relief_hnature.log) · [六处水面回归](qa/relief_horizon_water.log) · [187 项渲染设置检查](qa/relief_horizon_optics.log) · [跨星球通行](qa/relief_horizon_surface_travel.log) · [实机出发与返回](qa/relief_horizon_excursion.log)

## 实测开销

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900 输出，高画质。固定机位先运行 80 帧，取末 24 帧 GPU 时间排序后的第 13 个，再按地图取中位数。新旧对照使用同一机位和输出尺寸。基线的空间站使用 TAA，三个星球已经启用 FSR2。67% 是内部宽高比例，约为原生像素数量的 45%。这些时间不含整张地图连续移动时的加载、CPU 和显存压力。

| 机位 | 优化前 GPU 毫秒 | 优化后原生尺寸 GPU 毫秒 | 优化后 67% GPU 毫秒 |
| --- | ---: | ---: | ---: |
| 镜岚 7 组 | 7.56 | 10.13 | 7.85 |
| 布吕梅尔 6 组 | 4.56 | 5.98 | 4.34 |
| 空间站 8 组 | 6.29 | 6.53 | 4.99 |
| 维斯珀 6 组 | 3.61 | 5.17 | 4.06 |
| 全部 27 组 | **5.41** | **6.68** | **5.46** |

单个机位有波动。镜岚十度长焦从 3.77 毫秒增加到 10.60 毫秒。维斯珀玻璃幕墙在中途一次测试达到 19.60 毫秒，独立复拍 5.87 毫秒，最终拍摄 5.88 毫秒。固定机位测量不足以承诺全图帧率。布吕梅尔退出时仍可见引擎的 `OpVectorExtractDynamic is not supported yet.` 提示，未见本轮材质编译失败。维斯珀首次基线在写出全部画面并报告完成后未正常退出，已终止该次测试，后续实机运行正常退出。

## 运动结果与限制

每组以固定光心每帧转动约三分之一像素。取中间 768 × 432 区域的 19 帧，间隔三帧按镜头旋转对齐，计算像素亮度残差和 RGB 通道残差的极差。数值为 8 位灰度单位。慢放使用逐帧无损截图，没有插帧。移动的车、鸟、纸鸢和新出现的结构都会影响读数。

与[本轮第一次增加结构后的测量](qa/evidence/horizon/first_pass_metrics.json)相比，21 处的两项残差均有下降。与[优化前的游戏](qa/evidence/horizon/metrics.json)相比，亮度残差下降 11 处，色差残差也下降 11 处。**还有 10 处亮度变化增加，未达到全场景稳定的目标。**

- [维斯珀玻璃塔](全游戏远景实机对照.html?first#vesper_optic)亮度残差 1.53 → 1.36，[镜岚塔楼长焦](全游戏远景实机对照.html?first#jing_optic)为 1.39 → 1.35。
- [空间站住宅街长焦](全游戏远景实机对照.html?first#station_optic)亮度残差 1.14 → 2.69，色差残差 0.89 → 1.94。远处新增的车辆和枝叶带来了实际运动，窗口与高反差边缘仍有波动。[镜岚双塔](全游戏远景实机对照.html?first#jing_pagodas)的取样区有纸鸢穿过，色差残差 3.83 → 4.43。需要在屏蔽运动物的条件下继续分离几何、光照和时序误差。
- 27 组静态机位与短转镜未覆盖全程穿越、所有天气和每一道切换边界。游戏仍有单独距离预算的小件和远景植物。

### 分区复核

把空间站住宅街原有的 452 × 294 像素测量区分成三条相邻区域。使用相同的镜头配准和帧序列，按区域面积计算各部分对亮度残差增量的贡献。三个区的加权均值与原始结果一致。[分区测量数据](qa/evidence/horizon/zone_metrics.json)

| 画面区域 | 旧版亮度残差 | 本轮亮度残差 | 占总增量约 |
| --- | ---: | ---: | ---: |
| 车道与树冠 | 0.68 | 2.88 | 57% |
| 灯杆与阴影 | 1.37 | 1.99 | 7% |
| 右侧建筑 | 1.48 | 2.78 | 37% |

百分比独立取整。车道和树冠是最大来源，建筑区域也需要继续处理。该处横向亮度梯度从 7.17 增至 13.71，说明新增结构让相邻像素的明暗差增大。这个方法只定位变化区域，不能把物体运动、细节增加和闪烁逐一分离。

镜岚双塔另取两段避开纸鸢的塔身，亮度残差分别从 3.57 降至 2.09、2.78 降至 1.59。浮岛红桥栏杆从 3.87 降至 3.06。附加取样仅用于定位问题，不参与原有 21 组统计。

## 复测与参考

测试以项目根目录为起点，`godot` 指 Godot 4.8。普通高画质启动默认使用原生尺寸。游戏参数追加 `-- render_scale=0.67` 可在高画质适用场景使用较低内部尺寸。复拍后应重新读取日志，页面上的时间和数值为本次归档快照。

```text
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_skyline.gd -- photo quality=high horizon tag=after
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/brumere_skyline.gd -- quality=high horizon tag=after
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/vesper_skyline.gd -- review horizon tag=after
godot --path game --audio-driver Dummy --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/ch01_skyline.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 horizon tag=after
godot --path game --headless -s res://tests/horizon_check.gd
godot --path game --windowed --resolution 960x540 -s res://tests/horizon_shaders.gd
node tools/skyline_metrics.cjs --horizon
node tools/skyline_metrics.cjs --horizon --zones
```

在四个实机命令末尾追加 `scaled render_scale=0.67` 会保存各自的低内部尺寸静帧。测量脚本读取 `qa/horizon_<地图>_after.log` 和保留的 `before` 日志，空间站的地图代号为 `ch01`。请勿用当前版本覆盖优化前存档。

实现参考了 [Godot 网格细节和实例优化](https://docs.godotengine.org/en/4.8/tutorials/performance/optimizing_3d_performance.html)、[Forward+ 网格选级源码](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/storage_rd/mesh_storage.h)、[FSR2 与分辨率缩放](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html)、[方向光与级联阴影](https://docs.godotengine.org/en/latest/tutorials/3d/lights_and_shadows.html)和[局部体积雾](https://docs.godotengine.org/en/4.8/classes/class_fogvolume.html)。同时评估了 [Godot 八面体代理项目](https://github.com/wojtekpil/Godot-Octahedral-Impostors)，本轮的塔楼、桥梁和街树继续用实体几何。扫描数据沿用[第四轮材质及许可记录](MATERIAL_RELIEF.md)。
