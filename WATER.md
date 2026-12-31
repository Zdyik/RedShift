# REDSHIFT · 水花与回流

[八组同机位对照](全地图水效对照.html?v=14)　·　[左右同步视频](qa/liquids14/REDSHIFT-comparison.mp4)　·　[全幅实录](qa/liquids14/REDSHIFT-motion.mp4)　·　[技术参考、帧耗时和局限](WATER_REVIEW_14.md)

## 第十四轮 · 从接触到退水

- [入水事件](game/scripts/water_entry.gd)在浅水触发时向下探测一次。水柱高度和岸坡限制初始水量及喷射方向。落在干地的水滴不会在水中产生额外波纹。[水冠](game/shaders/water_entry.gdshader)和脱开的水珠之间增加六段截面的水束，颈部收缩后两端各自回落。
- [镜岚尾浪](game/worlds/jing/crest_parcels.gdshader)依据实际时间戳和实时船位插值。[近场水面](game/worlds/jing/river_displacement.gdshaderinc)与[水下视角](game/worlds/jing/river_medium.gdshader)使用相互对应的分段网格。[急流撞石](game/worlds/jing/spring_strike.gdshader)依照石面方向分配来流速度。
- [布鲁梅尔](game/worlds/brumere/surf.gdshader)在桩脚和岸线重建最近几次浪头留下的泡沫。[湖面](game/worlds/brumere/estuary.gdshader)分开计算水下气泡、表层白沫与反射光斑。[维斯珀](game/shaders/vesper/breakwater.gdshaderinc)用同一次撞堤的落点驱动外翻、二次喷溅和退水。

## 第十三轮 · 撞击、破碎与回落

[八组同机位对照](全地图水效对照.html?v=13)　·　[16 秒实机片段](qa/liquids13/REDSHIFT-volume.mp4)　·　[逐镜回看、碰撞测试和性能](WATER_REVIEW_13.md)

先看[海堤](qa/liquids13/vesper/after/wall/61.jpg)的水头能否遮住后排飞沫，再看[入水](qa/liquids13/brumere/after/splash/27.jpg)时水冠如何从根部到自由边变薄、拉断。[浅岸](qa/liquids13/brumere/after/shore/32.jpg)和[桩脚](qa/liquids13/brumere/after/pile/75.jpg)用贴近水面的镜头检查侧向厚度。按空格暂停，用逗号、句号逐帧对照，双击画面放大。

- [入水事件](game/scripts/water_entry.gd)和[水花材质](game/shaders/water_entry.gdshader)共用局部坐标。两圈闭合水壁、自由边脱开的水团和残沫沿不同轨迹运动。每次触发时用八条短射线找最近的陡直静态碰撞面，三颗重滴仍按各自落点向水面写入冲量。
- [桩脚和浅岸](game/worlds/brumere/surf.gd)根据受压位置生成闭合浪头和分叉。[维斯珀浪头](game/shaders/vesper/breaker_body.gdshader)以环形横截面卷起，通过深度缓冲遮挡远侧碎沫。[镜岚水束](game/worlds/jing/breaking_water.gd)把水股和飞珠分开建模。
- 采集脚本分别在 [入水](game/tests/entry_volume.gd)、[桩脚](game/tests/brumere_volume.gd)、[镜岚](game/tests/jing_volume.gd)、[海港](game/tests/vesper_volume.gd)。保留两版原始帧后运行 `tools/pack_splash.ps1 -Volume` 重建本轮对照。旧版用 `-Materials`。

[十一组同步对照](全地图水效对照.html?v=12)　·　[22 秒实机片段](qa/liquids12/REDSHIFT-materials.mp4)　·　[逐镜差距、对照来源与 GPU 记录](WATER_REVIEW_12.md)

## 第十二轮 · 湖岸、江流与雨夜

按空格暂停，双击放大，再用逗号和句号逐帧观察。建议先看 [浅滩](qa/liquids12/brumere/after/shallows/24.jpg) 的石色和波谷，再看 [港口](qa/liquids12/vesper/after/harbor/96.jpg) 的堤灯与 [雨滴](qa/liquids12/vesper/after/bead/50.jpg) 的回弹。两段微距分别按 240 和 600 Hz 固定步长采集，其余镜头按 60 Hz 采集。播放速率统一为每秒 60 帧。

- [布鲁梅尔](game/worlds/brumere/estuary.gdshader)从观察空间恢复像素覆盖的水面距离，用它过滤三组风纹。远处的反光会被浪坡切碎。栈桥水色取海床测深，避免木桩截断视线时整条水面跟着变绿。短光程保留石子原色，岸边最后一层水膜渐隐。[水底折射](game/worlds/brumere/shore_optics.gdshaderinc)限制跨轮廓的偏移和屏幕边缘错误取样。[重滴](game/shaders/water_entry.gdshader)估算光线穿过球面的出射方向。
- [镜岚江面](game/worlds/jing/photo_water.gdshader)处理桥影命中与失配的过渡。[溪流](game/worlds/jing/mistfall.gdshader)按坡面校正泡沫尺度，区分表面薄膜和水下气泡。
- [维斯珀港](game/shaders/vesper/sea.gdshader)将冷色天空和堤灯映在不同坡度的水面。[卷浪](game/shaders/vesper/spindrift.gdshader)沿运动方向回看 0.29 秒前的挤压程度，分段调整前探距离、翻卷角度及泡沫出现的时机。[雨街](game/shaders/vesper/pavement.gdshader)保留积水分布，水珠和射流在波面上留下倒影。
- 画面复查脚本包括[湖岸](game/tests/lake_material.gd)、[回落水滴](game/tests/return_drop.gd)、[石桥与山溪](game/tests/jing_material.gd)、[海港](game/tests/vesper_material.gd)、[雨街](game/tests/rain_material.gd)。合成时运行 `tools/pack_splash.ps1 -Materials`，可用 `-Encoder` 指定本机 FFmpeg。旧版镜头另用 `-Breakup`。

[第十一轮九组同步对照](全地图水效对照.html?v=11)　·　[18 秒实机片段](qa/liquids11/REDSHIFT-breakup.mp4)　·　[素材与许可](game/WATER_LICENSES.txt)

## 第十一轮 · 从水滴回弹到浪峰破碎

建议先点开第二组湖面，按空格暂停，逗号和句号逐帧移动。双击可以放大落点，拖动竖线对比同一时刻。观察 [落水](qa/liquids11/brumere/after/return/23.jpg)、[水冠](qa/liquids11/brumere/after/return/30.jpg)、[射流缩颈](qa/liquids11/brumere/after/return/51.jpg)、[顶端断滴](qa/liquids11/brumere/after/return/58.jpg) 和 [二次细波](qa/liquids11/brumere/after/return/109.jpg)。第一、三组雨滴使用游戏里的雨场，第二组在真实湖面定点施加一次涉水冲量，便于追踪同一颗回落水滴。

| 片段 | 改动和观察点 |
|---|---|
| 00:00 路缘积水，慢放十倍 | [三维落滴](game/shaders/vesper/impact.gdshader)和雨纹共用格点与时钟。近处保留雨滴体积，触水后展开有高低差的七瓣水冠，中央回弹、缩颈、断滴。路灯、夜景和屏幕折射随曲面方向变化。 |
| 00:02 湖面重滴，慢放四倍 | [涉水飞溅](game/shaders/water_entry.gdshader)里的三颗重滴各自回落，依据水面高度修正最后一段轨迹。落点随水流平移。对[局部波场](game/scripts/water_field.gd)的冲量每颗只注入一次，布鲁梅尔的细小回落环只影响法线。 |
| 00:04 薄水膜，慢放十倍 | 与路缘共用[水冠和射流](game/shaders/drop_impact.gdshaderinc)。按地表高度图、粗糙度和积水分布估算水膜，削弱浅处回弹。排水篦子上不生成水柱，保留原有地面反光。高档近景使用 9×9 格实例，远处渐变到原有轻量雨滴。 |
| 00:06 浪峰，00:08 撞堤 | 维斯珀的[破浪](game/shaders/vesper/spindrift.gdshader)按局部峰值和风浪压缩定位。水片根部埋入海面，边缘翻卷开裂。泡团、堤面反弹飞沫和细雾分别更新。 |
| 00:10 浅滩，00:12 桩脚 | 布鲁梅尔的[近场几何](game/worlds/brumere/surf.gd)按浪压激活。每个近处发射源最多 24 段卷唇、68 组三瓣泡团，在空中拉长、触水时压扁，再随退浪漂移。 |
| 00:14 船尾，00:16 溪石 | 镜岚的[立体泡团](game/worlds/jing/crest_parcels.gdshader)分别沿船迹和溪流轨迹运动。主壳、两侧泡瓣、四颗小滴分时分离。三轴采样减轻水膜转向时的纹理拉伸。 |

### 依据与适用范围

- 落滴的阶段顺序参考 Nishio 等的水滴撞击实验与 SPH 对照，结合高速入水的轴对称算例检查空腔、冠缘和水柱的先后关系。[实验与模拟](https://ir.library.osaka-u.ac.jp/repo/ouka/all/82379/IntJNumerMethodsFluids_63_12_1435.pdf) · [Basilisk 深水落滴算例](https://basilisk.fr/sandbox/HuiW/Dropimpact/axidrop.c)
- 对照了异种液池的研究代码，液体性质和实时预算不匹配，未引入其求解器。[DropImpactViscousPool](https://github.com/rcsc-group/DropImpactViscousPool)
- 破浪的相位、泡团与喷雾分层参考实时渲染演讲、影视白水项目与开源海面框架。[Horizon Forbidden West 技术讲义](https://advances.realtimerendering.com/s2022/SIGGRAPH2022-Advances-Water-Malan.pdf) · [Wētā FX 白水演示](https://www.wetafx.co.nz/videos/guided-bubbles-and-wet-foam-for-realistic-whitewater-simulation) · [Crest 浅水与岸线](https://github.com/wave-harmonic/crest/blob/master/docs/user/shallows-and-shorelines.rst)
- 本轮自写网格和着色器，继续使用工程里的夜景与泡沫素材。射流采用预设截面和分段时序，飞行段按重力计算。凹坑细节由局部波场和法线表现，水柱无法随意分裂、合并或精确守恒体积。强浪中的最细雾滴仍是面向镜头的粒子，极近处偶尔能看到泡团重复或水膜拉伸。

### 复测与预算

本机 Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600×900。表内为每个镜头 120 帧的整帧 GPU 中位耗时，单位毫秒。单次读数有波动，小幅下降不能证明提速。

| 镜头 | 改前 | 改后 |
|---|---:|---:|
| 路缘积水 | 6.222 | 6.341 |
| 薄水膜 | 5.982 | 6.090 |
| 浪峰 | 4.386 | 4.367 |
| 拍堤 | 5.810 | 5.864 |
| 浅滩 | 10.040 | 9.840 |
| 桩脚 | 10.500 | 10.520 |
| 船尾 | 9.913 | 10.076 |
| 溪石 | 13.272 | 13.734 |
| 湖面重滴，录图期间 | 19.016 | 20.804 |

湖面微距另做了一次[关闭存图的复测](qa/liquids11/return_timing.log)，GPU 中位数为 19.269 毫秒，P90 为 20.178 毫秒。该机位仍超过 60 帧每秒所需的 16.67 毫秒预算。固定步长用于对齐画面。片段按 60 fps 编码，未插帧，前三组标注了慢放倍率。雨滴以 600 Hz、湖面以 240 Hz 采样，其余以 60 Hz 采样。湖面求解器仍以 60 Hz 更新。

复录时从项目根目录使用 Godot 的 `--path game --resolution 1600x900 --disable-vsync`，另加下表参数。保留改前帧，用 [pack_splash.ps1](tools/pack_splash.ps1) 的 `-Breakup` 选项生成九个上下对照源和一条改后合片。

| 场景 | 参数 |
|---|---|
| 雨滴 | `--fixed-fps 600 -s res://tests/worthington.gd -- review after` |
| 湖面 | `--fixed-fps 240 -s res://tests/return_drop.gd -- after` |
| 海港 | `--fixed-fps 60 -s res://tests/vesper_breakup.gd -- review after` |
| 浅滩与桩脚 | `--fixed-fps 60 -s res://tests/brumere_breakup.gd -- after` |
| 船尾与溪石 | `--fixed-fps 60 -s res://tests/jing_breakup.gd -- after wake whitewater` |

## 第十轮 · 从湖面到杯中

[十三组同步对照](全地图水效对照.html?v=10)　·　[52 秒实机片段](qa/liquids10/REDSHIFT-response.mp4)

先看第一个镜头的 [入水瞬间](qa/liquids10/brumere/after/impact/37.jpg) 和 [深水冲刺](qa/liquids10/brumere/after/impact/62.jpg)，再切到第二个镜头。点两次倍速切换至 0.25 倍，沿着一列细波看它经过交点后如何继续向外传。双击放大局部，空格暂停，逗号和句号切换前后帧。

| 时间 | 实机观察点 | 本轮修改 |
|---|---|---|
| 00:00 | 脚触水、腰部推水、停步后的回落 | [入水事件](game/scripts/water_entry.gd)优先处理回落冲量，再把身体推力分到两侧。[飞溅](game/shaders/water_entry.gdshader)分为内侧高水缘、低而快的外层水膜、成簇飞沫和随流展开的残沫。三颗代表性重滴各自触发一次次生水花。 |
| 00:04 | [两列波交汇](qa/liquids10/brumere/after/cross/30.jpg) | 在湖上相距 1.14 米的两点施加等幅下压，使用游戏的[实时波场](game/scripts/water_field.gd)。长波和短波分速传播，波坡控制天空倒影和折射。 |
| 00:08 | [贴水看湖](qa/liquids10/brumere/after/wind/44.jpg) | [风浪](game/worlds/brumere/inland.gdshaderinc)增加长周期起伏和短浪脊。法线包含阵风包络和相位变化的导数，几何、水线和潜水镜头共用位移。 |
| 00:12 | [金属箍外沿](qa/liquids10/brumere/after/spray/108.jpg) | [桩侧水舌](game/worlds/brumere/surf.gdshader)向外翻，细滴随风偏转并逐渐减速。按[落水带](game/worlds/brumere/swell.gdshaderinc)的位置和时刻向两侧传播回波。 |
| 00:16 | [浅海卵石](qa/liquids10/brumere/after/dive/60.jpg) | 水上折射和潜水共用[聚光纹理](game/shaders/dive_flux.gdshaderinc)，[接收面](game/worlds/brumere/receiver_flux.gdshaderinc)用波坡偏移光斑，按交互波场造成的光束截面积变化调节亮度。 |
| 00:20 | [转向时的船尾](qa/liquids10/jing/after/river/60.jpg) | 镜岚[航行波场](game/worlds/jing/river_motion.gd)接入开阔水面传播，修正[横向浪脊](game/worlds/jing/river_displacement.gdshaderinc)、船头假环和均匀的泡沫带。 |
| 00:24、00:28 | [瀑布](qa/liquids10/jing/after/fall/52.jpg)和[溪石](qa/liquids10/jing/after/rock/48.jpg) | [水帘](game/worlds/jing/mistfall.gdshader)按离崖时刻下落、收束和分股，补足瀑口下的支撑岩面。[山溪](game/worlds/jing/spring_strike.gdshader)减少悬空的水片，缩短飞沫拖线。 |
| 00:32、00:36 | [夜港风浪](qa/liquids10/vesper/after/port/50.jpg)和[海堤](qa/liquids10/vesper/after/wall/42.jpg) | [交错风浪](game/shaders/vesper/breakwater.gdshaderinc)增大了波峰与波谷的高度差，浪尖压缩时形成白沫，调整[贴堤飞溅](game/shaders/vesper/shore_spray.gdshader)的外折和落水遮挡。 |
| 00:40 | [路灯下的积水](qa/liquids10/vesper/after/rain/67.jpg) | [近景水冠](game/shaders/vesper/drizzle.gdshader)和[路面波纹](game/shaders/vesper/pavement.gdshader)共用落点。保留积水范围、遮雨判定、街景反射和原有脚步传播。 |
| 00:44、00:48 | [水渠](qa/liquids10/station/after/canal/35.jpg)和[茶杯](qa/liquids10/station/after/cup/17.jpg) | [水渠细波](game/shaders/channel_surface.gdshaderinc)随流移动。[拿取惯性](game/scripts/cargo_hold.gd)驱动茶汤回荡，[容器材质](game/shaders/cargo_finish.gdshader)表现杯沿湿线、茶汤光程和瓶颈液位。测试用实际商品网格，按固定轨迹移动茶杯。 |

### 求解与参考

开阔水面沿用 256 × 256 的滑动高度场和 60 Hz 固定步长。将六格邻域内的离散传播算子重新拟合到 q tanh(2.4q)，q 为每格的弧度数。拟合按 19 个方向采样，保留轴向、对角和偏轴项。用格子边界的通量积分注入范围为原接触半径 1.62 倍的垂直速度，使脚离水后仍有外传动量。薄层积水保留旧系数。布鲁梅尔高画质另外保留最多六组带符号的[细波](game/worlds/brumere/estuary.gdshader)，按重力与表面张力色散关系计算相速和群速。它们改变表面法线，碰撞仍取主波场。

调研了 [Water Wave Packets 论文](https://visualcomputing.ist.ac.at/publications/2017/WWP/)与[作者开源实现](https://github.com/jeschke/water-wave-packets)、[GPU Gems 水面几何和法线](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)、[APS 入水高速摄影](https://gfm.aps.org/meetings/dfd-2015/55f5266469702d060d400300)、[FLIP Fluids 白水实现](https://github.com/rlguy/Blender-FLIP-Fluids/blob/master/src/engine/diffuseparticlesimulation.cpp)、[WebGL Water 聚光](https://github.com/evanw/webgl-water/blob/master/renderer.js)、[Crest 泡沫](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/OceanFoam.hlsl)、[动态雨水](https://seblagarde.wordpress.com/2013/01/03/water-drop-2b-dynamic-rain-and-its-effects/)和 [NASA 容器晃动实验](https://ntrs.nasa.gov/api/citations/19690005221/downloads/19690005221.pdf#page=11)。本轮沿用已有资源和网格，自行编写新增算法，未导入外部素材或第三方代码。

### 实测与限制

[GPU 高度读回](qa/liquids10/wave_test.log)使用两个等幅波源，比较触发一秒后中线两侧的有符号位移和。同相为单源的 1.99998 倍，反相残差为 0。单源净位移与总绝对位移之比约为 0.0064%。这些结果仅覆盖[指定的对称测试](game/tests/water_packets.gd)。另复测了[薄层水](qa/liquids10/thin_test.log)、[角色和马蹄](qa/liquids10/water_entry_response.log)、[湿材质](qa/liquids10/brumere_wet.log)、[峡谷](qa/liquids10/gorge_impact.log)、[低画质潜水](qa/liquids10/brumere_dive_low.log)、[雨水](qa/liquids10/vesper/rain.log)和[容器](qa/liquids10/vessel_liquids.log)。

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900，完整视口 GPU 时间，不含截图回读。[布鲁梅尔新版 P50 / P90](qa/liquids10/response_bench.log)分别为入水 14.71 / 17.41、双波源 12.55 / 16.47、湖面 9.41 / 9.88、拍桩 9.81 / 10.17、水下 8.53 / 8.73 毫秒。镜岚[改前](qa/liquids10/jing/before_bench.log)与[改后](qa/liquids10/jing/after_bench_lip.log)的中位耗时分别为行船 9.70 → 9.36、瀑布 10.33 → 11.10、撞石 11.62 → 11.96 毫秒。单次测量，允许并行渲染，不能保证所有场景稳定 60 帧。

录制脚本为[布鲁梅尔](game/tests/liquid_response.gd)、[镜岚](game/tests/jing_liquid.gd)、[维斯珀](game/tests/vesper_liquid.gd)和[空间站](game/tests/station_liquid.gd)。每个机位前后各 120 帧，固定 30 Hz，使用 [pack_splash.ps1](tools/pack_splash.ps1) 的 `-Response` 选项合成。近看个别水膜和瀑布仍可见分片，屏幕空间反射受取景范围限制。瓶内液位采用解析近似，杯子没有真实溢流。现有瀑布在云层中消散，没有新增冲击池。

## 第九轮 · 撞桩、上滩、撞石与拍堤

[九组同步对照](全地图水效对照.html?v=9)　·　[36 秒实机片段](qa/liquids9/REDSHIFT-impact.mp4)

先看第二个镜头的金属箍。切换到 0.25 倍速，看迎水侧怎样先堆高，水花怎样越过箍边，最后哪些水滴落在退浪上。空格暂停，按逗号或句号逐帧比较前后两张原图。两侧固定同机位、同一段游戏时间，双击可放大。

| 片段 | 这次解决的问题 | 在游戏里的做法 |
|---|---|---|
| 00:00、00:04 · [正面](qa/liquids9/brumere/after/bow/63.jpg)与[侧面](qa/liquids9/brumere/after/side/55.jpg) | 浪在桩身周围同时抬头，水花掠过抱箍后突然断掉 | [桩前冲击](game/worlds/brumere/swell.gdshaderinc)根据波高和上升速度判定来浪，向桩肩延时传播。桩上水迹、水面隆起、反向波包和[贴壁水膜](game/worlds/brumere/surf.gdshader)共用相位。水膜从加宽的金属箍外侧甩出，细滴按束离开，较重的滴沿重力抛物线回落。近景对 16 个候选大滴的落水时间各修正两次，在落点展开短暂的溅水边缘。 |
| 00:08 · [砾滩](qa/liquids9/brumere/after/swash/79.jpg) | 破浪线贴死在平均水位，退水后没有残沫 | 沿[实测岸坡](game/worlds/brumere/surf.gd)修正起浪点。浅水带用[当前与稍早的浪头](game/worlds/brumere/estuary.gdshader)分开驱动上冲和回流，在退水时拉开碎沫。 |
| 00:12、00:16 · [峡谷岩肩](qa/liquids9/gorge/after/shoulder/42.jpg)与[夹缝](qa/liquids9/gorge/after/split/42.jpg) | 岩前两套喷溅重叠，部分喷口偏离岩面 | 从场景岩体[烘焙](game/worlds/brumere/bake_gorge_faces.gd) 2.5 厘米间距的[局部高度图](game/worlds/brumere/gorge_faces.res)，扫描迎流点与两侧[转向处](game/worlds/brumere/river_bursts.gd)。删除旧海岸喷口，按流速在表面法线和切线上的分量分别控制[顶起和偏转](game/worlds/brumere/river_bursts.gdshader)。 |
| 00:20、00:24 · [镜岚山溪](qa/liquids9/jing/after/strike/48.jpg)与[分流](qa/liquids9/jing/after/split/58.jpg) | 急流遇石时缺少迎水面蓄高，喷沫和流向脱节 | [浅水流场](game/worlds/jing/spring_domain.gdshaderinc)与[石侧飞沫](game/worlds/jing/spring_strike.gdshader)共享撞击时刻和强度。两侧水束分开抛出，落水后碎泡随流移动。保留湿石材质。 |
| 00:28、00:32 · [夜港](qa/liquids9/vesper/after/breaker/43.jpg)与[俯看回浪](qa/liquids9/vesper/after/wash/52.jpg) | 白点先于浪头出现，浪落回去后海面没有反应 | [沿墙的撞击时刻](game/shaders/vesper/breakwater.gdshaderinc)同时驱动堆高、[贴墙水舌和外卷水缘](game/shaders/vesper/shore_spray.gdshader)。[海面](game/shaders/vesper/sea.gdshader)在估算落点产生短凹槽、外扩波峰和反向拖曳的泡沫。 |

### 实验、实拍与开源参考

- 对照 Watanabe 与 Ingram 的[直墙撞浪连续照片，第 3 页图 1](https://eprints.lib.hokudai.ac.jp/repo/huscap/all/63046/RSPA_flipthrough_final.pdf#page=3)区分贴壁直冲、水缘伸长和破碎。可对看 [GWK 直墙水槽](https://www.youtube.com/watch?v=NQKaJIvTPJg)、[USGS 海滩上冲实录](https://www.usgs.gov/media/videos/wave-runup-during-tropical-storm-colin-madeira-beach-florida)及[河道撞石实拍](https://www.pexels.com/video/water-splashing-over-rocks-in-a-river-20597839/)。
- [Chentanez 与 Müller 的混合水面](https://matthias-research.github.io/pages/publications/hfFluid.pdf)、[实时卷浪演示](https://calumleask.co.uk/projects/breaking-waves/)和[波粒子研究](https://www.cemyuksel.com/research/waveparticles/)提供了把水面高度、离面水舌和边界反射分开计算的思路。这里仍使用游戏原有的海浪相位和山溪流场。
- 比较了 [Crest 的浅水处理](https://github.com/wave-harmonic/crest/blob/master/docs/user/shallows-and-shorelines.rst)、[泡沫更新](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/Resources/UpdateFoam.compute)、[FLIP Fluids 白水参数](https://github.com/rlguy/Blender-FLIP-Fluids/wiki/Domain-Whitewater-Settings)和[飞沫、泡沫、气泡的分类方法](https://cg.informatik.uni-freiburg.de/publications/2012_CGI_sprayFoamBubbles.pdf)。本轮复用项目现有网格、流场和材质，自行编写着色逻辑，没有引入外部视频、贴图、插件或第三方源码。

### 复测与边界

[布鲁梅尔](game/tests/breaker_impact.gd)、[峡谷](game/tests/gorge_impact.gd)、[镜岚](game/tests/jing_strike.gd)和[夜港](game/tests/vesper_impact.gd)以 1600 × 900、固定 30 Hz 记录每组前后各 120 帧。用 [pack_splash.ps1](tools/pack_splash.ps1) 的 `-Impacts` 选项生成对照与合片。前版帧保留在各自的 `before` 目录，重录新版请使用 `after`。

Godot 4.8 Forward+，RTX 5070 Ti Laptop，1600 × 900。另跑 `breaker_impact.gd -- bench` 读取完整视口的 GPU 时间，关闭截图回读，每个机位 120 帧。单次[改前记录](qa/liquids9/early_gpu.log)与[改后记录](qa/liquids9/final_gpu.log)含场景其余绘制，差值会受运行环境影响，无法据此推算整场游戏帧率。

| 机位 | 改前 P50 / P90（毫秒） | 改后 P50 / P90（毫秒） |
|---|---:|---:|
| 正面撞桩 | 10.95 / 11.66 | 10.64 / 11.62 |
| 侧面绕流 | 10.13 / 10.30 | 9.85 / 10.08 |
| 碎浪上滩 | 10.06 / 10.25 | 9.99 / 10.27 |

[发射与低画质检查](qa/liquids9/brumere_surf.log)覆盖干桩、岸坡、坐标重定位、重滴与二次溅水的对应关系。密集细滴仅在高画质近景启用，7.5 米外淡出。[峡谷检查](qa/liquids9/gorge_impact.log)核对了 70 个岩面喷口及离场停用，[山溪检查](qa/liquids9/jing_strike.log)确认 7 块迎水石激活。另复测了[岸线](qa/liquids9/brumere_edges.log)、[水下切换](qa/liquids9/brumere_dive.log)、[湿润材质](qa/liquids9/brumere_wet.log)、[角色入水](qa/liquids9/water_entry_response.log)、[山溪](qa/liquids9/spring_flow.log)和[港口](qa/liquids9/vesper_harbor.log)。

这套算法以局部高度场和弹道近似碰撞。堤浪用水舌的平均落点，山溪用浅水场中的石体轮廓，峡谷的高度图无法表达悬挑下方的空隙。很近的慢放中，个别水膜边缘仍可看出网格，少量飞沫会拉成长亮线。没有逐滴求解三维压力、空气卷入或流体体积守恒。

## 第八轮 · 从海床到雨夜街头

[十组同步对照](全地图水效对照.html?v=8)　·　[30 秒实机片段](qa/liquids8/REDSHIFT-wet.mp4)

第一个镜头从上一轮结尾的机位开始。双击画面放大两倍，拖动分界线比较。空格暂停，逗号、句号逐帧看两边的原始截图。

| 时间 | 建议观察 | 实现 |
|---|---|---|
| 00:00、00:03 | [布鲁梅尔海床](qa/liquids8/bed/after/stone/45.jpg)和[近景卵石](qa/liquids8/bed/after/shingle/45.jpg)的接触阴影 | [独立卵石](game/worlds/brumere/shingle.gd)按脚下地形三角形落位，限制相互穿插。按长短轴记录遮蔽范围。水上折射和潜水视角共用[扫描河床与近距视差](game/worlds/brumere/ground_layers.gdshaderinc)。 |
| 00:06 | [镜岚河底](qa/liquids8/jing/after/gravel/45.jpg)横移时的轮廓 | [近场三维石群](game/worlds/jing/river_gravel.gd)跟随地形，在 3.55 至 5.6 米之间逐渐过渡到细砾扫描材质。两地共用[水下受光](game/shaders/dive_medium.gdshaderinc)，减弱背光面的焦散。 |
| 00:09、00:12 | [岸石与睡莲](qa/liquids8/jing/after/shore/45.jpg)、[溪流飞沫](qa/liquids8/jing/after/spray/45.jpg) | [岸石湿痕](game/worlds/jing/bank_film.gdshaderinc)随水位变化，溪石按附近流速、水深和卷气估计飞溅。清除了穿出石头的芦苇。 |
| 00:15、00:18 | [退浪挂珠](qa/liquids8/brumere/after/collar/56.jpg)和[灯下栈板](qa/liquids8/brumere/after/deck/64.jpg) | 桩身按当下与此前两次浪高保留湿痕。[灯沿落滴](game/worlds/brumere/lamp_flow.gdshaderinc)与木板涟漪共用时间和落点。板缝蓄水，薄水层透出木纹。 |
| 00:21、00:24、00:27 | [排水篦](qa/liquids8/vesper/after/kerb/60.jpg)、[车窗](qa/liquids8/vesper/after/taxi/30.jpg)和[高层玻璃](qa/liquids8/vesper/after/pane/30.jpg) | [湿膜](game/shaders/vesper/rain_skin.gdshaderinc)与原有积水分开处理。玻璃水珠按[两次折射](game/shaders/vesper/rain_glass.gdshaderinc)改变背景，大小水珠沿重力方向汇合、下滑并留痕。 |

### 调研与复用

原版海床混用了铁路道砟和岸上带苔碎岩，近看会出现重复尖角。比较 [River Small Rocks](https://polyhaven.com/a/river_small_rocks)、[Clean Pebbles](https://polyhaven.com/a/clean_pebbles) 和 [Ganges River Pebbles](https://polyhaven.com/a/ganges_river_pebbles) 后，选用 Amal Kumar 拍摄的第三套素材。已从官方源下载并逐一校验[四张 2K 贴图](game/assets/water/bed)，按 [CC0](https://polyhaven.com/license) 使用。木材、锈铁和岩面复用项目已有扫描资源。铁路道砟与内陆碎石仍用原来的材质。

对照 [Terrain3D](https://github.com/TokisanGames/Terrain3D) 与 [ProtonScatter](https://github.com/HungryProton/scatter) 的地形散布方案，保留游戏自己的地形分块和原点移动机制。湿痕参考 [Lagarde 的湿表面研究](https://seblagarde.wordpress.com/2013/03/19/water-drop-3a-physically-based-wet-surfaces/)和 [WetSurfaceShader](https://github.com/Ikaroon/WetSurfaceShader)。雨珠参考 [RainEffect](https://github.com/codrops/RainEffect)、[Godot Rain Shader](https://github.com/Lexpartizan/Godot_rain_shader) 和 [Raindrops Glass](https://godotshaders.com/shader/raindrops-glass/)。本轮着色与布置代码自行实现，无新增插件依赖。

### 验证与限制

10 组各 90 帧 × 两版，录制分辨率 1600 × 900，游戏时间每秒 30 帧。使用 [bed_wet](game/tests/bed_wet.gd)、[jing_wet](game/tests/jing_wet.gd)、[brumere_wet](game/tests/brumere_wet.gd) 和 [vesper_wet](game/tests/vesper_wet.gd) 录制，用 [pack_splash.ps1](tools/pack_splash.ps1) 的 `-Wet` 选项打包。本地 `qa/liquids8` 含两版截图与录像。

在 RTX 5070 Ti Laptop、Godot 4.8 Vulkan Forward+ 下关闭垂直同步，使用相同运动路径，另跑 90 帧、不回读图像。[整帧 GPU 耗时 P50 / P90](qa/liquids8/bed_bench.log)分别为海床 8.445 / 8.920 毫秒、近景 6.500 / 6.657 毫秒。仅测新版，不能推断帧率提升。四张共享扫描图约占 21.3 MiB 显存，布鲁梅尔高画质额外使用 4 MiB 卵石遮蔽索引。

[卵石回读测试](qa/liquids8/bed_gpu.log)检查两种三角形、负坐标、跨格遮蔽与实例变换。[码头回归](qa/liquids8/brumere/verify.log)覆盖 28 根桩、10 盏灯与两次原点移动。细小砂砾保留为材质细节，近景卵石没有独立碰撞体。木板倒影按附近栏杆、灯柱和救生圈的几何计算。玻璃折射受屏内不透明背景限制。表面挂水与流痕用局部模型近似，未逐滴模拟全场碰撞和蒸发。

## 第七轮 · 把细波与大浪分开计算

[十组水面细节对照](全地图水效对照.html?v=7)　·　[20 秒实机画面](qa/liquids7/REDSHIFT-water-60.mp4)

建议先看 00:02 栈桥、00:08 船尾、00:14 堤浪和 00:18 水下碎石。对照页可以双击放大两倍，按空格暂停，用逗号、句号逐帧看浪尖和反光。每组 120 帧，按每秒 60 帧采集游戏时间，未插帧。录制时逐帧回读画面，性能另测。

### 已落地的改动

- **波纹与高光**　保留大浪、流场和角色扰动。把 9,124 个有方向和相位的重力毛细波分量离线合成到[共享波谱](tools/ripple_spectrum.cpp)。原始波面每格 7.5 毫米，均方根高度约 1.93 毫米。游戏中[按流向移动采样](game/shaders/ripple_spectrum.gdshaderinc)，根据像素覆盖范围过滤坡度，未能分辨的细波能量转入高光展宽，降低远景亮点闪烁。
- **布鲁梅尔**　[湖面与急滩](game/worlds/brumere/estuary.gdshader)随流速改变细波运动，泡沫按[泡孔距离与厚度](game/worlds/brumere/bake_froth.gd)分出亮边和水隙。压缩倒影搜索开销，减少水下地形的重复取样。
- **镜岚**　[船尾浪](game/worlds/jing/river_surface.gdshaderinc)用两种尺度的气泡控制泡壁与破口，倒影按投影深度判定。山溪在[流场网格](game/worlds/jing/mistfall.gdshader)上回溯起点，水舌和泡沫顺着水速转向。
- **维斯珀**　[海面](game/shaders/vesper/sea.gdshader)在一次波面计算中同时求高度与法线。近堤先检验画面中的真实倒影，再用港灯和环境补足屏外部分。采用专用海面照明，减掉被堤墙遮住的逐灯计算。沿用已有地面积水材质。
- **水下**　按同一波谱的法线每格折射 16 条光线，预计算两个接收平面的光通量。运行时用[实际主光方向、覆盖水深和接收面朝向](game/shaders/dive_medium.gdshaderinc)选择光斑，远处做过滤。沿视线直接积分三组[体积光条带](game/shaders/dive_optics.gdshaderinc)，缩短[水面背侧反射](game/shaders/dive_surface.gdshaderinc)越出屏幕后的搜索。
- **交互波**　[局部求解器](game/scripts/water_field.gd)复用绑定资源，在一条计算命令列表里做连续步进与输出，步间保留同步。两步加一次输出的中位时间从 41.525 降至 33.000 微秒，含 CPU 提交和摊销的回读。去掉耗时字段后，[旧版](qa/liquids7/field/before.json)与[新版](qa/liquids7/field/after.json)记录完全一致。这一项的 20.5% 节省仅限求解器。

### 方案与素材筛选

参考 [GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves)、[FFT-Ocean-Godot](https://github.com/rdgh0st/FFT-Ocean-Godot) 的频谱生成，以及 [Crest](https://github.com/wave-harmonic/crest) 的分层水面和泡沫。河沟弯道、碰撞、潮位与角色交互仍使用本作的地图数据。短波采用深水色散关系 ω² = gk + σk³/ρ，有限水深和黏性耗散未在该层逐格求解。[重力与表面张力](https://farside.ph.utexas.edu/teaching/336L/Fluid/node157.html)

高光采用简化的坡度方差，保留总方差，舍去各向异性协方差。参见[从几何过渡到反射分布](https://diglib.eg.org/items/fb727c69-2be2-4edd-833e-f7a9baea9b63)和 [LEAN Mapping](https://userpages.cs.umbc.edu/olano/papers/lean/)。另外对照了 [AMD 屏幕空间反射](https://gpuopen.com/manuals/fidelityfx_sdk/techniques/stochastic-screen-space-reflections/)与 [NVIDIA 水下焦散](https://developer.nvidia.com/blog/generating-ray-traced-caustic-effects-in-unreal-engine-4-part-2)，本作只取投影深度检验和光通量投射的思路。

比较了 Poly Haven 的 [Damp Sand](https://polyhaven.com/a/damp_sand) 和 [Sand 02](https://polyhaven.com/a/sand_02)。它们适合岸线底材，无法提供随流场变化的泡壁与反光。本轮新增资源自行生成，没有引入外部插件或新下载的贴图。共享波谱与焦散共占约 16 MiB 显存，另计各地图泡沫贴图。基础纹理周期为 0.96 米、128 帧，加入随流平移和坐标扭曲后，长时间观察同一位置仍可能辨出重复。屏外倒影、复杂遮挡与翻卷水体内部的气泡仍是近似。

### 实测的整帧成本

Godot 4.8，Vulkan Forward+，RTX 5070 Ti Laptop，1600 × 900。关垂直同步，同一进程交错使用旧版和新版的水体相关着色器。下表单位为毫秒，数字越低越好。P50 为中位耗时，P90 反映较慢的帧。每组的显示精度用于核对日志，百分之一毫秒的差距不代表可感知的提升。

| 场景 | P50 旧 → 新 | P90 旧 → 新 |
|---|---:|---:|
| 布鲁梅尔 · 湖面 | 12.681 → 12.526 | 16.537 → 12.783 |
| 布鲁梅尔 · 栈桥 | 13.687 → 11.546 | 13.949 → 11.995 |
| 布鲁梅尔 · 急滩 | 6.749 → 6.435 | 7.223 → 6.670 |
| 镜岚 · 石桥河面 | 7.598 → 7.225 | 7.726 → 7.337 |
| 镜岚 · 高速船尾 | 9.459 → 9.001 | 9.626 → 9.508 |
| 镜岚 · 山溪 | 11.179 → 11.184 | 11.308 → 11.696 |
| 维斯珀 · 港口 | 6.152 → 5.386 | 6.286 → 5.494 |
| 维斯珀 · 堤浪 | 6.387 → 5.682 | 6.620 → 5.928 |
| 水下 · 仰望 | 7.764 → 7.785 | 7.884 → 7.920 |
| 水下 · 碎石 | 9.227 → 9.156 | 9.330 → 9.236 |

**怎么看结果**　港口和堤浪分别节省约 12.5% 和 11.0%。栈桥的旧版两次 P50 分别为 15.342 和 12.032 毫秒。用较快的旧版对比较慢的新版 11.556 毫秒，仍节省约 4%。湖面与水下中位数改善很小。山溪 P50 持平、P90 多了 0.388 毫秒，隐藏水面后新版场景仍需 10.535 毫秒。这里的剩余瓶颈主要在水面以外。实拍中远楼广告窗偶有异步差异。

**如何复查**　[布鲁梅尔](qa/liquids7/brumere/pairedbench.log)和[水下](qa/liquids7/sub_fixed.log)固定世界时相，分别取每版 2 和 4 个 120 帧区间的分位数均值，后者只替换水下着色器。镜岚[河面与船尾](qa/liquids7/jing/after_bench.log)、[最终山溪](qa/liquids7/brook_current.log)交错采样各 4 × 30 帧，取合并分位数。[维斯珀](qa/liquids7/vesper/paired_benchmark.json)各 2 × 120 帧，合并统计。对照脚本使用本机保留的旧着色器快照。各测试均不读回画面，使用 [RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) 视口计时。[固定时间步](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)只保证模拟步长。地图流送、玩家移动、CPU 争用和其他硬件都可能改变实际帧率。

脚本入口为 [brumere_fidelity](game/tests/brumere_fidelity.gd)、[jing_fidelity](game/tests/jing_fidelity.gd)、[vesper_fidelity](game/tests/vesper_fidelity.gd) 和 [dive_fidelity](game/tests/dive_fidelity.gd)。[波场回读](qa/liquids7/wave_verify.log)另测双源相长、相消、跨格输运、起跳入水和闲置恢复。

### 重建共享资源

在项目根目录准备好 `qa/liquids7`，以 C++17 编译生成器。最后一步用可用的渲染设备运行 Godot 4.8，打包后会回读第 0、47 和 127 层核对数据。游戏直接读取生成的两个资源，游玩时无需编译器。

```powershell
g++ -O3 -std=c++17 tools/ripple_spectrum.cpp -o qa/liquids7/spectrum.exe
./qa/liquids7/spectrum.exe qa/liquids7/spectrum.rgba qa/liquids7/focus.rg
godot --path game --resolution 320x180 --audio-driver Dummy --script res://tests/bake_ripple_spectrum.gd
```

## 第六轮 · 从水下看世界

[九组水下对照](全地图水效对照.html?v=6)　·　[水下实机 31 秒](qa/liquids6/REDSHIFT-underwater.mp4)

在镜岚或布鲁梅尔走到齐腰深的河水、湖水或近岸海水中。按 **V** 切至第一人称，按住 **C** 将视点探入水下，可以移动鼠标观察，松开后浮出。第三人称镜头随摇臂越过水线时也会自动切换。保留原有涉水深度、地形碰撞和第三人称控制。维斯珀仍有封闭海堤，港外镜头通过场景相机拍摄。当前未增加游泳、潜行移动或氧气玩法。

### 建议复查的镜头

| 合片时间 | 场景 | 观察点 |
| --- | --- | --- |
| 00:00–00:09 | 镜岚 | 从船底仰望时能透过波浪看见天空和桥拱。切到第二组第 40 帧检查水线，再沿河床看草叶、砂脊和卵石 |
| 00:09–00:18 | 布鲁梅尔 | 栈桥立柱在水面上下连续，斜视时能看到石滩在水面下侧的倒影。第四组第 50 帧是半浸视角 |
| 00:18–00:27 | 维斯珀 | 入水后雨丝和堤浪留在水面上方。堤脚延至海床，水下灯光照亮碎石，抬头可见折射的高架灯带 |
| 00:27–00:31 | 布鲁梅尔低地湖 | 使用玩家自己的相机按住 C、抬头、松开出水。这个新增操作只有改后实拍 |

前九组使用同路径的场景相机，改前、改后每组各 90 帧，共 1,620 张原始图。合片为改后画面，另含 120 帧玩家操作，总计 930 帧，1600 × 900、30 fps。对照页支持分屏拖动、¼ 倍速和逐帧原图。录像与原图位于本机 qa 目录。

### 为什么以前会像穿模

原有河海表面只绘制朝上的一面。从水下观察时，镜头看到未经过水体衰减的天空、建筑和地面。部分场景还缺少海床或水下堤脚，单独调整颜色无法补上这些几何。

- **跨越水线**　[相机与水面绑定](game/scripts/dive_view.gd)取当前视口的相机，在近裁剪面分区计算浸水范围。各地图按实际水面顶点、网格对角线及波场插值，镜头倾斜和世界原点移动都能跟随。水下散射先覆盖不透明场景，再由真正的水面覆盖穿出水体的视线。水上侧保留各地图原有材质。
- **从水下仰望**　[水面背面](game/shaders/dive_surface.gdshaderinc)复用同一张位移网格，按局部法线计算水向空气的折射、菲涅耳反射和全反射。折射采样用场景深度校正。船体或桥桩遮挡采样点时，利用附近的遮挡颜色限制亮度，避免亮天空勾边。背面单独控制空气雾，消除远处发白的水平线。
- **水中视距**　[水体光学](game/shaders/dive_optics.gdshaderinc)与[水下介质](game/shaders/dive_medium.gdshaderinc)按每条视线在水中的米数分别计算三个颜色通道的衰减与散射。折射光方向随场景主光源变化，焦散调制已有光照，水下物体在阴影中仍能保持暗部。[悬浮微粒](game/shaders/dive_drift.gdshader)在场景坐标中漂移。内河、河口和夜港使用不同参数。
- **可见几何**　镜岚补了船底结构、泥砂和水草，布鲁梅尔补了水下石滩，维斯珀补了海床、堤脚与局部灯光。同步处理雨线、喷雾和岸浪下缘。保留浅渠和地面积水原有表现。

### 外部研究与取舍

| 参考实现或资料 | 用在项目里的部分 |
| --- | --- |
| [Crest 水下渲染](https://github.com/wave-harmonic/crest/blob/master/docs/user/underwater.rst)与[水线着色器](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/Underwater/UnderwaterEffectShared.hlsl) | 分开处理水面下侧、浸水区域与镜头接触边缘。针对现有 Godot 网格计算近裁剪面的交线 |
| [WebGL Water 渲染器](https://github.com/evanw/webgl-water/blob/master/renderer.js)与[斯涅尔窗口和全反射](https://physics.wm.edu/~inovikova/phys213/lecturenotes/TIR0831.pdf#page=2) | 水的相对折射率近似取 1.333。平静水面的临界角约为相对法线 48.6°，水面起伏会改变局部出射方向 |
| [水下成像模型，CVPR 2018](https://openaccess.thecvf.com/content_cvpr_2018/papers/Akkaynak_A_Revised_Underwater_CVPR_2018_paper.pdf)与 [GPU Gems 水下焦散](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-2-rendering-water-caustics) | 直达光和后向散射分别估计。沿折射后的光方向将动态亮纹投到真实深度位置 |
| [GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves)、[Godot 4 Ocean FFT](https://github.com/tessarakkt/godot4-oceanfft)与 [URPUnderwaterEffects](https://github.com/End3r6/URPUnderwaterEffects) | 评估过整体替换海面和额外水下渲染通道。项目已有交互波场、船浪、河床及岸线接触，选择在现有波面上增加水下光学，避免两套高度不一致 |
| [Godot 深度重建](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html)、[屏幕纹理限制](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)与 [Forward+ 渲染源码](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl) | 处理反向 Z 深度、透明绘制顺序、近裁剪面和水下空气雾 |

以上方法在本项目中独立实现，未加入第三方运行时插件。复用了已有扫描材质。屏幕空间反射和折射只能取得画面内的不透明场景，离屏内容、重叠透明层和近物轮廓仍有近似。焦散、光束和浑浊度用于实时渲染，参数未经实地水样标定。

### 实测与复查

[镜岚](qa/liquids6/jing_dive.log)按 V 切入第一人称后，镜头高度从 +0.771 米降到 −0.544 米，再回到 +0.771 米。[布鲁梅尔](qa/liquids6/brumere_dive.log)同项实测为 +0.690、−0.625、+0.690 米。两次测试角色碰撞体均未移动。[低地湖](qa/liquids6/lake_final.log)另测了旱地、第三人称、相机避障、入水和恢复。[维斯珀](qa/liquids6/vesper_dive.log)验证了三档画质的海床显隐、原点变换和喷雾停用。

RTX 5070 Ti Laptop、Vulkan Forward+、1600 × 900 下，布鲁梅尔三个机位[改前](qa/liquids6/brumere/before.log)和[改后](qa/liquids6/brumere_final.log)的整帧 GPU 中位耗时如下。测试在镜头路径结束后停止截图并采样，包含场景几何、散射和水面着色的共同开销。

| 镜头 | 改前 | 改后 | 改后 P90 |
| --- | ---: | ---: | ---: |
| 栈桥入水 | 8.30 ms | 10.45 ms | 10.52 ms |
| 海床近景 | 7.14 ms | 8.70 ms | 8.73 ms |
| 仰视栈桥 | 4.64 ms | 7.20 ms | 7.23 ms |

在仓库根目录使用 Godot 4.8 复查。最后两条录制玩家操作、合成已有三地机位和第一人称录像，会覆盖对应的本机 QA 结果。

```powershell
godot --headless --path game --fixed-fps 60 -s res://tests/jing_dive.gd -- verify
godot --headless --path game --fixed-fps 60 -s res://tests/brumere_dive.gd -- verify
godot --headless --path game --fixed-fps 60 -s res://tests/vesper_dive.gd -- verify
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy -s res://tests/lake_dive.gd -- movie
./tools/pack_splash.ps1 -Underwater -Encoder ffmpeg
```

## 第五轮 · 高速水流、破碎和回流

[十组急流同步对照](全地图水效对照.html?v=5)　·　[实机 40 秒](qa/liquids5/REDSHIFT-rapids.mp4)

建议先看 00:04 石缝分流、00:08 瀑口、00:12 空中分股、00:20 急滩撞石、00:28 桥墩和 00:32 船尾。对照页可选 ¼ 倍速，暂停后逐帧看白沫是否跟着水走。十个机位各有前后两段 120 帧实机画面，分辨率为 1600 × 900，每秒 30 帧。录像和原始帧位于本机 qa 目录。

### 问题与修改

旧山溪用整张连续网格向下延伸，横向各处速度接近，水和泡沫随同一张表面移动。它没有独立的真实黏度参数。石前壅水、石后回流、白沫漂移和水帘断开需要分别处理。

| 检查项 | 本轮实现 | 观察方法 |
| --- | --- | --- |
| 山溪能否在狭缝加速 | [浅水求解器](tools/spring_flow.cpp)在 4 × 7.5 米的参考河段上使用 128 × 240 网格，间距 3.125 厘米。按河床、岸形和 12 块石头做静水重构，用 HLL 通量推进水深和两个方向的动量 | 石前水位抬升，石侧拉开速度差，石后出现局部逆流 |
| 白沫是否一直粘在石头上 | [烘焙脚本](game/tests/bake_spring.gd)存储半精度流场及 768 条轨迹，每条以 1/120 秒步长追踪 1.6 秒。[山溪](game/worlds/jing/spring_falls.gd)分批生成白沫，沿轨迹输送并消散 | 跟踪一片白沫，它会离开产生它的石缝 |
| 水帘能否离石和断开 | 瀑口划分为 32 股，分别取出口速度，按重力下落。按毛细时间尺度打散成水丝和液滴，保留股间空隙 | 在斜下方观察水帘轮廓和透出的背景 |
| 峡谷急滩能否绕石和溅起 | 布鲁梅尔西侧高架桥下新增 20 × 48 米浅滩。[峡谷流场](game/worlds/brumere/bake_gorge.gd)按水深和 33 块石头计算 12.5 厘米网格的流向，另加经验尾流与驻波。512 条轨迹和 45 处撞水源驱动碎波、飞滴和回落白沫 | 沿岸从上游望向石群，再贴水看下游 |
| 桥墩和高速船是否拖出整块白斑 | [镜岚河流](game/worlds/jing/river_motion.gd)按墩侧分流、背水涡对和局部回流改变速度。船首分批抛出水滴，船尾波随航迹分离 | 比较桥墩两侧与背水区，跟踪离船后的尾浪 |
| 帧率是否改变水纹位置 | [局部波场](game/scripts/water_field.gd)以 1/60 秒子步传输扰动，细小冲击按网格面通量分配。内部双缓冲升至 RG32F，显示仍用 RGBA16F。每次最多追赶 8 步，积压上限 250 毫秒 | 以相同流速在 10、15、20、30、60 Hz 及突然卡顿后比较位置和干涉 |

### 物性和开源方案取舍

以约 20 °C 的淡水为参考，取密度 998.2 kg/m³、动力黏度 0.0010016 Pa·s、表面张力 0.07274 N/m。黏度通过雷诺数参与阻力计算，河床粗糙度设定阻力下限。弗劳德数描述流速与浅水波速的关系，韦伯数反映惯性与表面张力的相对大小。两者与局部压缩、剪切和涡量共同影响卷气，水丝破碎时间按 √(ρr³/σ) 缩放。卷气量与可见水滴大小仍需按镜头调节。[IAPWS 液态水性质](https://iapws.org/public/documents/fKF3T/LiquidWater.pdf) · [黏度](https://iapws.org/public/documents/3pv80/FundGuide26.pdf#page=6) · [表面张力](https://iapws.org/public/documents/CH-L9/Surf-H2O-2014.pdf#page=4) · [液膜破碎研究](https://www.cambridge.org/core/journals/journal-of-fluid-mechanics/article/abs/life-of-a-flapping-liquid-sheet/4D9C391D97656037DAF17AD1F4FA5C15)

- 参考 [Basilisk 的河床处理](https://basilisk.fr/src/saint-venant.h)和 [Clawpack 的 HLL 方法](https://www.clawpack.org/dev/riemann/Shallow_water_Riemann_solvers.html)自写离线求解器。静态河床可预先计算，游戏直接读入 [spring_flow.res](game/worlds/jing/spring_flow.res)。
- 对照 [Waterways](https://github.com/Arnklit/Waterways/blob/master/addons/waterways/shaders/river.shader)、[Valve 水流渲染](https://cdn.akamai.steamstatic.com/apps/valve/2010/siggraph2010_vlachos_waterflow.pdf)与 [Crest 泡沫](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/OceanFoam.hlsl)，将流向采样、法线细节和泡沫寿命分开。河床复用项目已有的 Poly Haven Gravel Stones 素材。
- 研究了 [FLIP Fluids 的白水分类](https://github.com/rlguy/Blender-FLIP-Fluids/wiki/Domain-Whitewater-Settings)和 [SPlisHSPlasH](https://github.com/InteractiveComputerGraphics/SPlisHSPlasH)。本轮采用局部流场、独立水丝和飞滴，未将完整三维粒子求解器加入游戏运行时。

### 实测与边界

- [山溪计算记录](qa/liquids5/solution.log)覆盖 54 秒、31,635 个自适应时间步。末 20 秒平均断面流量约 0.566 m³/s，断面间差异 0.178%，最高局部速度 4.445 m/s，最快反向速度 0.454 m/s。断面差异用来检查流量稳定性，不能当作与真实河流的误差。[游戏内数据检查](qa/liquids5/spring_flow.log)覆盖水深、流速、泡沫路径和瀑口几何。
- [峡谷检查](qa/liquids5/gorge/verify.log)测得局部峰值 4.27 m/s。山溪参考河段会按场景缩放，峡谷和桥墩也各有简化。移动障碍不会触发整段河床重新求解，飞滴未逐颗计算碰撞。地面积水保留原有材质。
- 在约 4.55 m/s 的匀速测试中，10 Hz 更新一秒后的扰动位置偏差从约 1.74 米降至 1 毫米以内。五档更新频率、同相叠加、反相抵消和 200 毫秒卡顿均通过。这项测试只测局部匀速输送。[修改前](qa/liquids5/field/before.json) · [修改后](qa/liquids5/field/after.json) · [GPU 测试](qa/liquids5/field/after.log)
- 每个活动波场增加约 0.5 MiB 显存。RTX 5070 Ti Laptop、Vulkan Forward+、1600 × 900 下，[山溪四机位](qa/liquids5/spring_bench.log)关闭截图回读后整帧 GPU 中位耗时 9.55–12.10 ms。[峡谷修改前](qa/liquids5/gorge/before.log)三个机位为 7.00、6.36、7.01 ms，[修改后](qa/liquids5/gorge/after.log)为 8.02、7.11、8.42 ms。数据包含场景和几何变化。

### 在仓库根目录复查

将 godot 替换为本机 Godot 4.8 可执行文件。第一行直接进入西侧高架桥的急滩岸边。

```powershell
godot --path game res://worlds/brumere/brumere.tscn -- rapids
godot --headless --path game -s res://tests/spring_flow.gd
godot --headless --fixed-fps 60 --path game -s res://tests/gorge_rapids.gd -- verify rapids
godot --path game --resolution 320x180 --fixed-fps 60 -s res://tests/water_field_currents.gd
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy -s res://tests/spring_rapids.gd -- bench
```

只有修改参考河床或求解参数后才需要重新烘焙。以下命令会覆盖山溪流场资源。

```powershell
New-Item -ItemType Directory -Force qa/liquids5
g++ -O3 -std=c++17 tools/spring_flow.cpp -o qa/liquids5/spring_flow.exe
./qa/liquids5/spring_flow.exe qa/liquids5/spring.bin
godot --headless --path game -s res://tests/bake_spring.gd
```

## 第四轮 · 水和模型如何相接

[十五组同步对照](全地图水效对照.html?v=4)　·　[岸线实机 60 秒](qa/liquids4/REDSHIFT-waterline.mp4)　·　[湖河与海岸 40 秒](qa/liquids3/REDSHIFT-splash.mp4)　·　[峡谷河心 8 秒](qa/liquids3/REDSHIFT-gorge.mp4)

先看合片的 **0 秒岸石、4 秒铁桩、20 秒湖边、24 秒涉水、28 秒船壳和 44 秒浅渠**。在对照页选择相应镜头，暂停后拖动时间条可以直接查原始帧。前后用相同相机脚本，涉水用相同的移动输入。各组分别启动游戏，风浪相位和植被位置可能有少量差异。历史对照保留在页面顶部。

| 检查项 | 具体改动 | 复查位置 |
|---|---|---|
| ☑ 水下轮廓 | 布鲁梅尔从不透明场景的深度和颜色读取水下模型。用不同的红、绿、蓝吸收率随光程衰减，水底焦散跟随折射点。高画质中心 6 米内水面顶点间距约 8.3 厘米。 | [旧版小腿](qa/liquids4/lake/before/wade/52.jpg) · [新版小腿](qa/liquids4/lake/after/wade/52.jpg) |
| ☑ 折射与遮挡 | 二次投影检查折射采样点的实际高度和视线方向，排除岸上物体。码头另做光线与直径 85 厘米桩身的求交，消除退浪时水下整条青色直边。 | [铁桩第 75 帧](qa/liquids4/brumere/after/pier/75.jpg) · [贴水抬镜](qa/liquids4/lake/after/reeds/84.jpg) |
| ☑ 根部倒影和接触阴影 | 近景反射从水线附近起步，交点再做五次二分细化。码头上方的甲板阻挡天光。镜岚分别处理船壳下方、拱桥与石墩的反光。空间站从石块的三角形截面取得浅渠边界，加入茎叶投影和浮叶起伏。 | [船壳](qa/liquids4/jing/after/hull/54.jpg) · [桥墩](qa/liquids4/jing/after/pier/43.jpg) · [浅渠](qa/liquids4/station/after/canal/62.jpg) |
| ☑ 吸水与退水 | 潮线随当前波高和脚步扰动移动。岸石、铁件和地表再查 0.33、0.83 秒前的浪高，把偏亮的薄膜与较暗的湿痕分开。布鲁梅尔的布衣和皮革另存相对玩家的浸湿高度，上岸后以每秒约 3 厘米回落。平地原有的积水单独保留。 | [衣摆](qa/liquids4/lake/after/wade/94.jpg) · [碎石滩](qa/liquids4/brumere/after/shingle/60.jpg) |
| ☑ 爬水、绕流和泡沫 | 用六种岸石各 32 层三角形截面生成距离图。高画质按石块的尺度、坡度和瞬时水位插值，驱动局部爬水和回波。桩脚、湿面和飞沫共享迎流高度。近景用有空隙的泡膜、滞留气泡与分散水珠，平静处只留小弯月面。 | [岸石](qa/liquids4/brumere/after/stone/15.jpg) · [急流](qa/liquids4/jing/after/bank/45.jpg) · [荷叶](qa/liquids4/jing/after/shore/56.jpg) |
| ☑ 动态复查 | 15 组各 4 秒，前后合计 3,600 张 1600 × 900 原始帧。包括贴水、横移、俯视、逆光与角色下水。检查三档湖边画质和多次世界原点移动。 | [湖边录像日志](qa/liquids4/lake_final.log) · [重基](qa/liquids4/brumere/bindings.log) · [码头穿行](qa/liquids4/brumere/coast.log) |

### 参考与取舍

- **浅湖与砾石滩**。对照[麦克唐纳湖卵石岸](https://www.nps.gov/places/north-lake-mcdonald-view.htm)以及 PBS 的[平缓湖浪](https://www.pbs.org/video/calming-waves-on-lake-superior-p4rq0m/)和[强风大浪](https://www.pbs.org/video/powerful-waves-on-lake-superior-w4j7gf/)，分开设置静水透底与冲击白水。实际使用仓库已有的 [Poly Haven Gravel Stones](https://polyhaven.com/a/gravel_stones) 四张 2K 贴图，按 [CC0](https://polyhaven.com/license) 使用。参考 [Terrain3D](https://github.com/TokisanGames/Terrain3D/blob/main/src/shaders/main.glsl) 的地形取样和 [Lagarde 的湿表面研究](https://seblagarde.wordpress.com/2013/04/14/water-drop-3b-physically-based-wet-surfaces/)。
- **破浪与沿岸水流**。根据[《地平线 西之绝境》SIGGRAPH 水体演讲](https://advances.realtimerendering.com/s2022/SIGGRAPH2022-Advances-Water-Malan.pdf)中破浪形态、泡沫生成与运动分开控制的思路，将起浪、水舌、残沫拆开。参照 [Crest 的表面泡沫和水下气泡](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/OceanFoam.hlsl)与 [Waterways 的河道流向处理](https://github.com/Arnklit/Waterways/blob/master/addons/waterways/shaders/river.shader)。保留现有波场和河道坐标，按本游戏的世界原点、波高和浅岸数据重新实现。
- **透射与倒影**。比较 [Crest 的折射保护](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/OceanEmission.hlsl)、[Godot Realistic Water](https://github.com/godot-extended-libraries/godot-realistic-water/blob/4/realistic_water_shader/art/water/Water.gdshader)、[GodotSSRWater](https://github.com/marcelb/GodotSSRWater) 和 [Alex Tardif 的水面实现](https://alextardif.com/Water.html)。结合 [Godot 屏幕纹理的采样时机](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)使用场景深度、视野边缘淡出和环境反射补偿。新着色逻辑为本项目自写。
- **视频索引**。检索了[前 Rockstar 美术讲解溪流和流向图](https://www.youtube.com/watch?v=0-0TiHcbSCk)、[《地平线》湖河与瀑布](https://www.youtube.com/watch?v=vGRRp1NEiIU)、[《神秘海域》水体技术](https://gdcvault.com/play/1015936/Water-Technology-of)、[UE 水深材质](https://www.youtube.com/watch?v=TObymSnTwV0)和[河水材质制作](https://www.youtube.com/watch?v=Et_-Mhu7aCo)。部分视频只能读取简介和章节。实现依据可读的技术演讲、开源代码和本地实机对照。

### 测量和复现

Godot 4.8，Forward+，RTX 5070 Ti Laptop，1600 × 900。下列是整幅视口 GPU 耗时，单位毫秒。测量时不读回截图。数字不包括 CPU 负载，运行中仍会受并行任务和温度影响。

| 镜头 | 高画质中位数 / P90 | 中画质中位数 / P90 | 低画质中位数 / P90 |
|---|---|---|---|
| 沿湖岸抬镜 | [13.51 / 15.43](qa/liquids4/bench_high.log) | [11.33 / 12.51](qa/liquids4/bench_medium.log) | [12.31 / 14.32](qa/liquids4/bench_low.log) |
| 入水、停步和继续涉水 | 11.69 / 13.01 | 10.09 / 10.78 | 11.67 / 12.10 |

这次低档读数比中档高。海岸五组镜头的 GPU 中位数[改前](qa/liquids4/brumere/before.log)为 7.02–8.96 毫秒，[改后](qa/liquids4/brumere/after.log)为 9.43–10.79 毫秒。桩脚由 8.32 增到 10.79 毫秒。[空间站浅渠](qa/liquids4/station/after.log)由 5.89 增到 7.07 毫秒。镜岚录像含逐帧读回，未据此推算帧率。

[GPU 波场 15 项](qa/liquids4/wave_final.log)全部通过。在受控的双波源测试里，同相波中心线响应为单源的 2.005 倍，反相残差为 0。回归另覆盖[脚步和入水 11 项](qa/liquids4/water_entry_response.log)、[岸边飞沫 10 项](qa/liquids4/brumere_surf.log)、[空间站 15 项](qa/liquids4/station_edges.log)、[雨水排水 21 项](qa/liquids4/vesper_rain.log)、[海堤 24 项](qa/liquids4/vesper_harbor.log)、[镜岚山谷](qa/liquids4/jing/valley_lily_final.log)和[城镇地面接触](qa/liquids4/contact_recheck.log)。

从仓库根目录以 `Godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy` 加下面的参数可复拍。原始帧和视频在本机 `qa/liquids4/`，不随游戏导出。请保留 `before` 目录。

| 拍摄 | 参数 |
|---|---|
| 岸石、铁桩、香蒲和滩地 | `-s res://tests/brumere_edges.gd -- after` |
| 低地湖和涉水 | `-s res://tests/lake_edges.gd -- movie`，计时用 `-- bench quality=high` 替换 `-- movie`，可选 `medium` 与 `low` |
| 镜岚 | `-s res://tests/jinglan_edges.gd -- after hull pier bank shore` |
| 空间站 | `-s res://tests/station_edges.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1` |

原始帧齐全后运行 `./tools/pack_splash.ps1 -Waterline -Encoder <ffmpeg 路径>`。更新岸石模型后可用 `Godot --headless --path game -s res://tests/brumere_sections.gd` 重建截面。

**仍有局限**　离开屏幕或被前景挡住的反射物只能使用环境光和局部遮挡补偿，贴水看树影偶尔仍有断带。潮痕和回波是局部近似。急流极近处能看到水片棱角，镜岚有少量植被穿石。没有做三维体积流体求解。

## 第三轮 · 大水面的改进清单

这轮针对水面以上的动作和水流的方向。先看船头与桥墩，再用半速看入水后的半秒。十组镜头都有本轮改动前的基线。另拍的峡谷河段只有新版。实机画面直接来自 Godot 4.8 Forward+，1600 × 900，30 帧每秒，无声。每组对照的两个版本独立运行，读入资源和动态光照的相位可能略有差别。

- [x] **湖心与浅岸**。布鲁梅尔低地湖，坐标约为 (3600, 2476)。几组风浪在移动的阵风中叠加。用同一高度和上升速度控制几何、反射、岸边水舌、碎滴与退水湿痕。岸线从地形三角形求交，平坦深水、干地不生成岸边水花。[湖岸实拍](qa/liquids3/lake/after/shore/33.jpg)
- [x] **河道与桥墩**。布鲁梅尔峡谷里，沿弯曲主流搬运水面起伏，河岸细纹减速，涡流打断泡带。镜岚桥墩前堆水并分成两支斜浪，墩侧局部溅出水片和水珠。人在明显的水流中停步后仍有绕流。[峡谷实拍](qa/liquids3/REDSHIFT-gorge.mp4) · [桥墩](qa/liquids3/jing/after/pier/15.jpg)
- [x] **跳入、涉水与马蹄**。两个大世界共用 `water_entry.gd`。落水看入水前的竖直速度，行走看相对水速、深度和左右步，齐腰深时额外推水。水片边缘先拉薄再穿孔，体积水滴沿速度方向拉长。每次冲击取三股主要回落水团，把对应的落点与时刻反馈给原有波场。浮沫随流漂移、衰减。城市湿路、站内水渠与稻田沿用原有触发逻辑。[同一跑跳输入的第 38 帧](qa/liquids3/lake/after/entry/38.jpg)
- [x] **行船**。船首按航速破水，水舌分裂，细滴沿重力轨迹运动。船尾沿历史航迹传播主峰和次峰，转向时保留原先的尾流。复拍后降低了靠近甲板的浪头，保留舷侧可见的间隙。[船头](qa/liquids3/jing/after/wake/28.jpg) · [船尾](qa/liquids3/jing/after/wake/93.jpg)
- [x] **溪石与瀑口**。岩面撞击处增加反弹水滴，跌水边缘错开水舌。复查发现镜岚的浮岛泉水下方是街巷和屋顶，水流在接地前散成雾。这里保留空中雾化，没有实际接水潭可触发落水飞溅。[瀑口](qa/liquids3/jing/after/brook/15.jpg) · [浮岛全景](qa/liquids3/jing/after/falls/0.jpg)
- [x] **河口、桩脚与海堤**。布鲁梅尔用来浪的相位和上升速度驱动绕桩、破碎、回落与残沫。维斯珀加密近岸几何，来浪、反射浪、撞墙水舌和细滴错峰出现。维斯珀镜头置于海堤外侧，内街仍会被原有堤墙遮挡。[拍岸](qa/liquids3/brumere/after/shore/48.jpg) · [撞桩](qa/liquids3/brumere/after/pier/56.jpg) · [撞墙](qa/liquids3/vesper/after/harbor/27.jpg)

### 参照与取舍

视频检索按水域拆分。部分网站只能读取公开说明、章节或预览，未完整播放所有视频。另查阅实验论文的高速摄影序列、源码和项目文档。外部素材没有混入实机片段。

| 研究对象 | 参考 | 对应选择 |
|---|---|---|
| 湖岸、急流与桩体 | [苏必利尔湖岸](https://www.pbs.org/video/calming-waves-on-lake-superior-p4rq0m/)、[湖岸浅浪](https://www.pexels.com/video/small-waves-crashing-against-rocks-on-a-lake-16979835/)、[American Whitewater 回流](https://www.youtube.com/watch?v=wBXVLADwBNA)、[桩体爬升](https://www.youtube.com/watch?v=vyErv-2t6s4) | 分开风浪、下游输运和障碍物局部上冲。平静湖心保留倒影。 |
| 船行、溪石和海堤 | [船舷波](https://www.youtube.com/watch?v=F25dKLy7efI)、[桥墩水槽](https://www.youtube.com/watch?v=Up2dts_BSp0)、[溪流慢镜](https://www.youtube.com/watch?v=kD3JRpqJYsI)、[Dawlish 海堤](https://www.youtube.com/watch?v=C2urjoPk9Do) | 压力隆起与窄小离水飞沫共用冲击源，避免整条边线同时泛白。 |
| 入水与液膜破裂 | [Peters 等的高速摄影，图 1](https://ivopeters.org/wp-content/uploads/2014/11/2013-splash-wave-and-crown-breakup-after-disc-impact-on-a-liquid-surface.pdf)、[APS 入水实验](https://gfm.aps.org/meetings/dfd-2019/5d7f606d199e4c429a9b2ff5)、[卡马格马群涉水](https://www.youtube.com/watch?v=pozL3-S_ObE) | 参考由连续水片到断裂液滴的动作次序。人和马采用不同触发间距与发射位置。 |
| 大水体局部细节 | [Chentanez 与 Müller](https://matthias-research.github.io/pages/publications/hfFluid.pdf)、[FLIP Fluids](https://github.com/rlguy/Blender-FLIP-Fluids/blob/master/src/engine/diffuseparticlesimulation.cpp)、[SPlisHSPlasH FoamGenerator](https://github.com/InteractiveComputerGraphics/SPlisHSPlasH/blob/master/doc/FoamGenerator.md) | 采用高度场、局部水片、飞滴、浮沫的分层方案。大规模三维粒子求解和离线后处理没有引入游戏。 |
| 实时渲染 | [GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves)、[Crest 泡沫更新](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/Resources/UpdateFoam.compute)、[Crest 物体与水的交互](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Scripts/Interaction/SphereWaterInteraction.cs) | 在撞击点附近才分配绘制批次，按水体相对速度发射，远处衰减。此次新增几何与着色为项目内实现。 |

### 验收记录

| 项目 | 结果 |
|---|---|
| GPU 波场 | [15 项通过](qa/liquids3/field_final.log)。两个同相波源的中心线响应为单源的 2.005 倍，反相残差 0。分数网格平流的测试误差为 0。这些数值只对应受控的双波源测试。 |
| 交互与场景 | [涉水 11 项](qa/liquids3/water_entry_response.log)、[岸线 10 项](qa/liquids3/brumere_surf.log)、[海堤 24 项](qa/liquids3/vesper_harbor.log)、[原有雨水与排水 21 项](qa/liquids3/vesper_rain.log)通过。[镜岚山谷检查](qa/liquids3/jinglan_valley.log)无失败。 |
| 实机性能 | RTX 5070 Ti Laptop，1600 × 900，关闭截图读回。湖岸与跑跳镜头的视口 GPU 中位数为 [11.73 和 11.52 毫秒](qa/liquids3/lake_bench.log)，维斯珀海侧近景、广角为 [5.78 和 5.37 毫秒](qa/liquids3/vesper/bench.log)。单独开关布鲁梅尔破浪几何，岸边 6.96 → 6.98 毫秒，桩边 8.71 → 8.79 毫秒，[各增加一次绘制](qa/liquids3/brumere/after_final.log)。这是指定镜头的样本，截帧时重复的计时值未用作帧率依据。 |

**边界**　这一版按现有地形和河道近似流动，水花主要来自局部几何与弹道。只有代表性的回落水团会向波场反馈，细滴没有逐颗检测任意动态物体，也不模拟洪水改道或水量守恒。低画质缩减或关闭部分飞沫。原有地面积水材质未在本轮重做。

**复拍**　从仓库根目录运行 Godot，以下镜头脚本统一加 `--path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --audio-driver Dummy`。运行当前版本时不要写入之前的基线目录。历史画面保存在本机 `qa/liquids3`，该目录不随 Git 分发。

```text
-s res://tests/lake_contact.gd -- movie
-s res://tests/lake_contact.gd -- gorge movie
-s res://tests/jinglan_splash_views.gd -- wake pier brook
-s res://tests/brumere_surf_views.gd -- after
-s res://tests/vesper_harbor_views.gd -- review
```

两组原始帧齐全后用 [打包脚本](tools/pack_splash.ps1) 生成对照视频与合片。湖岸、海堤计时另传 `bench`，关闭实时读图。GPU 波场测试用 `--fixed-fps 60 --resolution 320x180 -s res://tests/water_field.gd`。

## 第二轮 · 追踪水流

[第二轮对照](全地图水效对照.html?v=2)　·　[24.5 秒实机片段](qa/liquids2/REDSHIFT-flow.mp4)

对照页有 20 个机位。其中 7 段把上一版和新版各自的同一帧上下拼接编码，再由浏览器按分界线裁切显示。可暂停、半速或逐帧拖动。两次运行各自采集，天气、人物和光照动画相位可能略有偏差。视频由游戏直接出图，没有补帧或后期添加水效。

| 时间 | 机位 | 观察方法 |
| --- | --- | --- |
| 00:00 | 维斯珀排水沟 | 从远离格栅的一端跟住一簇亮沫，看它沿沟前进并转向栅口。 |
| 00:03 | 镜岚石桥 | 以桥墩为参照，看迎流面白沫分开，绕过桥墩后卷回。 |
| 00:06 | 空间站双波源测试 | 脚本在游戏水渠内同时施加相距 1.06 米的两个脉冲，再重复一次。观察中间条纹和下游漂移。 |
| 00:10 | 空间站自然涉水 | 实际移动输入触发落脚、弹滴、波纹和渠底亮斑。 |
| 00:14 | 镜岚船迹 | 转弯、减速、停车时，白沫仍随水搬移。 |
| 00:17 | 镜岚瀑布 | 看崖边水流如何越过乱石、加速落下并碎成水雾。 |
| 00:20 | 维斯珀雨街 | 同一处积水里叠加落雨和踩水的影响。 |
| 00:23 | 布鲁梅尔海湾 | 迎浪一侧水花聚集，背流侧出现交替尾迹。 |

### 实现和检验

**波纹干涉**　旧主雨圈的最大直径约 38.4 厘米，相邻落点最小间距约 38.67 厘米。现在[雨滴着色器](game/shaders/rain_events.gdshaderinc)查询相邻落点，叠加有方向的坡度后再算光照。空间站地面的积水范围、反射遮罩和砖缝仍沿用原来的规则。

**波速与方向**　[GPU 波场](game/scripts/water_field.gd)由四邻域更新改为半径六格的离散卷积。不同波长具有不同的传播速度。将水流分解为整格平移和不足一格的采样偏移，避免重复插值抹平细小波纹。最后一次写入完成后才从同一张高度图求坡度。网格为 256 × 256，60 Hz，状态与输出图仍合计 1 MiB。超出范围的长波和微波由各地材质计算。

[系数复核工具](tools/fit_water.py)在 17 个角度、94 个频率上拟合无量纲重力波响应 q tanh(1.8q)。1.8 是以格距计的有效深度，实际地形水深另用于着色和近岸过渡。工具检查 19 组系数与着色器一致性。在所测 q ≤ 2.5 的频率范围内，同一波长不同方向的最大频率差约 0.118%。这项检查针对离散算子。

[GPU 回读](qa/liquids2/solver.log)在静水中分别施加一次脉冲、一对同号脉冲和一对反号脉冲。约一秒后，中线绝对高度和的比值为 2.005，反向脉冲在中线的残差为零。同一扰动随水移动 6 格和 −3 格后，测试区域内高度逐点吻合。波动停止注入后，后一次采样的全图坡度平方和降至前一次的 6.54%。这些数字来自特定输入，不能外推到任意海况。

**实际流动**　维斯珀用水量和流速累计距离，搬运悬浮泥沙与浮沫。格栅前的同机位画面以 0.1 秒为间隔测量，纹理朝排水口移动约 39 毫米，即约 0.39 米/秒。可用[局部位移复测](qa/liquids2/vesper/travel.ps1)检查。镜岚河面沿河道弯曲，泡沫按各自位置的流速移动，过桥分流。布鲁梅尔按海湾潮流和河谷中心线分别计算流向。空间站两条渠反向循环，花园溪流根据河宽调节速度。

**立体感和光照**　空间站以[随视点加密的网格](game/shaders/channel_surface.gdshaderinc)代替平面。水波同时影响几何、折射、反光和水底受光面积。渠床从步道下挖 15.2 厘米，水面离底约 17.7 厘米。玩家从一岸穿过水渠再走上另一岸，摄像机没有被阻挡，过桥保持干燥。60 和 120 FPS 均记录两步，采样的最大下压量均约 4.91 厘米。落脚时的[水滴](game/scripts/channel_spray.gd)按当地重力做抛体运动。

**适用范围**　输运采用局部流速、河道解析流线和沟渠剖面。水流与水量没有在全地图三维网格上联立求解。反射可见范围、泡沫、焦散和水下散射仍有实时渲染近似。双波源镜头是专门的测试输入。其余机位展示游戏中的行走、划船和环境效果。杯碗沿用第一轮实现。

### 同机位开销

Godot 4.8，Vulkan Forward+，RTX 5070 Ti Laptop GPU，1600 × 900。单位为毫秒，取整个视口的 GPU 时间。不同场景使用各自原有的测试脚本，绝对值和排序可能随系统负载改变。

| 取样 | 上一版 | 第二轮 |
| --- | ---: | ---: |
| 维斯珀 9 个机位的中位数 | 5.83 | 6.03 |
| 空间站夜市积水 | 4.71 | 4.80 |
| 空间站浅渠 | 5.01 | 5.86 |
| 空间站双波源 | 3.48 | 3.84 |
| 空间站涉水 | 4.24 | 4.74 |
| 镜岚写实版桥墩 | 8.32 | 8.49 |
| 镜岚写实版固定船迹 | 8.14 | 8.34 |
| 布鲁梅尔外海 | 3.45 | 5.12 |
| 布鲁梅尔栈桥下 | 5.96 | 8.52 |

本机镜岚的详细日志在首次绘制时提示图像格式不匹配。单独启用 TAA 的[无水立方体场景](qa/liquids2/taa.log)也复现相同提示，[关闭 TAA 的对照](qa/liquids2/empty_scene.log)及[波场单测](qa/liquids2/solver_verbose.log)均未出现。保留了镜岚原有抗锯齿设置。

### 研究与取舍

- 研究了 [Tessendorf 的交互水面论文](https://jtessen.people.clemson.edu/reports/papers_files/Interactive_Water_Surfaces.pdf)和 [skunami.js 的 iWave 两步计算](https://github.com/skeelogy/skunami.js/blob/master/skunami.js#L556-L624)。本项目自行拟合系数，在共享内存中复用邻域样本，并独立计算末帧法线。
- 对照 [WebGL Water 的折射光束面积法](https://github.com/evanw/webgl-water/blob/master/renderer.js#L225-L285)和 [GPU Gems 水面几何](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models)。渠底使用面积行列式近似聚光，在连续坡度上求导，以减轻网格方角。
- 研究了 [Crest 水流、波形和泡沫的分层](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/Ocean.shader)、[泡沫着色器](https://github.com/wave-harmonic/crest/blob/master/crest/Assets/Crest/Crest/Shaders/OceanFoam.hlsl)及 [three.js Water](https://github.com/mrdoob/three.js/blob/dev/examples/jsm/objects/Water.js)。项目内沿用 Godot 渲染管线和已有的 PSRDnoise。河道坐标、桩边绕流和岸线采样按各自关卡重写。
- 根据[落滴实现](https://github.com/jeantimex/threejs-water/blob/main/src/shaders/WaterRipple.frag)和[流向贴图示例](https://github.com/lettier/3d-game-shaders-for-beginners/blob/master/sections/flow-mapping.md)比较注入及漂沫搬运。沟渠的方程和渲染代码在本项目内实现。
- 影像对照包括[双点波源水槽](https://www.youtube.com/watch?v=UMkAXvWIRY4)、[水槽干涉演示](https://www.youtube.com/watch?v=OnFodIGcL2s)、[桩后涡脱落](https://www.youtube.com/watch?v=_Hbbkd2d3H8)和[碎浪实验](https://www.youtube.com/watch?v=3_WQdo7OGFQ)。外部视频检索使用公开说明、章节与可用预览，未逐部完整观看。

### 第二轮复测

在项目根目录运行。以下命令生成新版机位，旧版素材保留在本机 qa/liquids2 内。两版画面都在时可重新编码。归档素材由 Git 忽略。

~~~powershell
python tools/fit_water.py
$capture = @('--path','game','--resolution','1600x900','--fixed-fps','30','--disable-vsync','--audio-driver','Dummy')
godot @capture -s res://tests/water_field.gd
godot @capture -s res://tests/ch01_wave_review.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 movie=1
godot @capture -s res://tests/ch01_wave_review.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 market=1
godot @capture -s res://tests/vesper_liquids.gd -- review movie interference drain
godot @capture -s res://tests/jinglan_photo.gd -- base photo river_audit
godot @capture -s res://tests/jinglan_wake_motion.gd -- river_audit
godot --path game --resolution 1600x900 --fixed-fps 60 --audio-driver Dummy -s res://tests/brumere_liquids.gd -- review movie
./tools/pack_flow.ps1 -Encoder ffmpeg
~~~

---

# 第一轮记录 · 历史版本

[第一轮对照](全地图水效对照.html?v=1)　·　[第一轮 15 秒实机片段](qa/liquids/REDSHIFT-water.mp4)

以下为第一轮交付时的实现、读数与复拍参数。第二轮已替换当时的波动算法、法线时序、空间站渠床和部分拍摄路径。

对照页含 17 组同机位截图和 4 张补拍近景。建议先看上层浅渠的水底，再把夜市积水的分界线拖到两端，检查灯光倒影、砖缝和排水口周围的干湿分界。镜岚采用写实光照版截图，普通版也接入了河水、船迹和瀑布改动。人物、雨丝和水面的动画相位可能相差几帧。

| 视频时间 | 地点 | 观察重点 |
| --- | --- | --- |
| 00:00 | 维斯珀 | 鞋底落到路缘低处，水纹在抬脚后扩散 |
| 00:03 | 空间站 | 玩家穿过透明浅渠，渠底光纹受波面扰动 |
| 00:06 | 镜岚 | 船转弯、减速、停船，白沫沿旧航迹逐渐消散 |
| 00:09 | 镜岚 | 水流越过崖口后拉伸、分股和雾化 |
| 00:12 | 布鲁梅尔 | 栈桥反光被长浪切开，桩脚附近出现小尺度水纹 |

## 哪些现象会随玩家改变

**雨和路面积水**　空间站沿用地砖高度、排水格栅和原积水范围。地面与霓虹反射使用相同的水深和坡度，避免倒影与水洼错位。近处的雨丝、落点、弹起的小滴与波纹共享事件时钟。维斯珀保留湿脚印和原有排水系统，按 24 Hz 更新八组沟渠及路缘剖面，分别记录地表水、孔隙余水和泥沙。低画质跳过沟渠计算。雨窗中的汇滴与下滑为玻璃材质中的程序动画。

**浅渠、河面与海湾**　[局部波场](game/scripts/water_field.gd)以 60 Hz 更新 256 × 256 个格点的高度和竖直速度。脚底、马蹄、船头与桨叶按接触位置施加扰动。中心下陷的同时外缘抬高，相交的波可以叠加。格点按整格平移，旧波留在世界坐标中。离开模拟区或切换场景会清空旧数据，最后一次扰动后 4.8 秒休眠。没有可用的 RenderingDevice 时保留基础材质和程序波浪。

空间站的格距为 4 厘米，布鲁梅尔为 6.5 厘米，镜岚为 12.5 厘米。每个活动波场的两张 RG16F 状态图和一张 RGBA16F 输出图合计 1 MiB，游戏过程无需回读。坡度来自上一步的相邻高度，快速撞击时反光可比位移迟一个模拟步。模拟范围以外的水纹、焦散、反射与折射使用各地的近似光照和地形数据。

**镜岚**　[水流与船迹](game/worlds/jing/river_motion.gd)保留最近 12 个船位，泡沫寿命约 1.72 秒。切到鸟瞰时停止产生船首水花，原有尾迹继续消退。桥墩下游有碎浪，写实版另有水田扰动。悬山水帘沿用原关卡设计，在屋顶上方散作雾气。

**布鲁梅尔**　[海湾](game/worlds/brumere/estuary.gdshader)沿用 11 公里覆盖范围，加密近岸几何。浅滩水深取自 4 米地形碰撞网格，按同一三角形插值。水面格点随人移动，不必等下一批地形加载。脚穿过水面即起波，湿街仍需接地才会触发。

**杯碗和瓶装饮料**　[杯沿曲面和液面](game/shaders/vessel_surface.gdshaderinc)与内壁相接。手持时从手腕位移估计加速度，以容器尺寸和液深驱动有阻尼的晃动。静置液面的细纹、气泡和浮油由材质生成。瓶身采用有色玻璃近似，未模拟倾倒、洒出和饮用后的体积变化。

整套实现针对可见水面。它不计算全地图的三维流体、整城雨水收支或水位上涨对角色碰撞的影响。

## 实测

Godot 4.8 stable，Vulkan Forward+，RTX 5070 Ti Laptop GPU，截图 1600 × 900。固定时间步用于复现，表中为引擎测得的视口 GPU 时间，不能直接换算成玩家帧率。单次运行会受时钟频率和后台负载影响。

| 同机位 | 改前 ms | 改后 ms | 绘制调用数变化 |
| --- | ---: | ---: | ---: |
| 维斯珀长街 | 6.14 | 6.14 | 0 |
| 维斯珀路缘 | 6.04 | 6.10 | 0 |
| 维斯珀街口 | 6.02 | 6.18 | 0 |
| 路沟落脚前 | 5.81 | 5.93 | 0 |
| 路沟踩水 | 5.79 | 5.95 | 0 |
| 脚印残留 | 5.76 | 5.91 | 0 |
| 积水恢复 | 5.82 | 5.86 | 0 |
| 空间站夜市 | 4.68 | 4.81 | +1 |
| 空间站积水 | 4.65 | 4.71 | +1 |
| 空间站排水口 | 3.88 | 3.87 | +1 |
| 空间站浅渠 | 4.89 | 4.99 | 0 |

维斯珀七个视角的差值均值约 +0.10 ms。空间站新增一次近景雨滴批量绘制。没有对所有地图、天气、画质和硬件做性能普查。画质以同机位对照和连续帧为准。

- [波场回读](game/tests/water_field.gd)检查下压、外缘、传播、衰减、滚动、传送、休眠及触底前入水。空间站同一路线分别以 60 和 120 FPS 运行，均记录两步，采样最低位移均约 −2.25 厘米。
- [维斯珀雨水](game/tests/vesper_rain.gd)覆盖雨棚、海堤、排水、原点切换和低画质回退。[容器测试](game/tests/vessel_liquids.gd)覆盖几何和不同时间步的晃动。
- [镜岚行船](game/tests/jinglan_wake_motion.gd)实测从 8.8 米/秒停车及鸟瞰时泡沫消退。[海岸测试](game/tests/brumere_liquids.gd)检查实测水深和原点切换时的网格对齐。另跑过约 2.18 公里的连续海岸路线，三次切换原点，未丢失地面接触。

## 开源取舍

| 方案 | 用途与取舍 |
| --- | --- |
| [Evan Wallace 的 WebGL Water](https://github.com/evanw/webgl-water/blob/master/water.js) | 适配高度与速度的邻域迭代。加入滚动网格、吸收边界、正负成对的扰动和固定时间步。 |
| [Godot Compute Texture](https://github.com/godotengine/godot-demo-projects/tree/master/compute/texture) | 适配渲染线程上的纹理与计算管线，复用游戏中的 rs_core。两项改编均保留 [MIT 声明](game/WATER_LICENSES.txt)。 |
| [PSRDnoise](https://github.com/stegu/psrdnoise/blob/main/src/psrdnoise2.glsl) 与 [Poly Haven Mud Forest](https://polyhaven.com/a/mud_forest) | 复用项目已有的波面梯度和湿泥扫描，扩展到河口与浅滩。[源码许可](game/worlds/jing/psrdnoise2.gdshaderinc)和[材质记录](game/worlds/jing/materials/SOURCES.md)随项目保留。 |
| [three.js 雨滴示例](https://threejs.org/examples/webgpu_compute_particles_rain.html) 与 [Waterways](https://github.com/Arnklit/Waterways) | 参考落雨、落点和水流泡沫的关联。关卡已有曲面重力和程序河道，沿用各地图自己的坐标及河道定义。 |
| [GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves) 与 [瓶中液体着色器](https://github.com/Lexpartizan/Lexpartizan_godot-bootle-shader) | 比较大海频谱方案及独立瓶体材质。本次优先近岸接触、河网和成批道具，没有引入整套插件。 |

## 影像与技术参考

按现象筛选了以下视频、演讲和实验。检索依据包括公开视频说明、章节、可见画面和技术讲义，未逐部完整播放。项目内的画面均由游戏引擎生成，未抽取参考游戏的素材。

- 雨街倒影与路面分层参考[夜城雨夜步行](https://www.youtube.com/watch?v=EgSPSMqYBYw)和[雨水材质分解](https://www.youtube.com/watch?v=tUemJLSaFxw)。落点外缘和次生小滴参考[水滴撞击](https://www.youtube.com/watch?v=YlsGXk7jxDE)及[每秒 5000 帧的液滴碰撞](https://www.youtube.com/watch?v=cNI-LIVs-to)。
- 扰动和航迹参考[高度场水面实验](https://www.youtube.com/watch?v=hswBi5wcqAA)、[Atlas 的交互水面演讲](https://www.youtube.com/watch?v=Dqld965-Vv0)和[Sea of Thieves 技术美术演讲](https://www.youtube.com/watch?v=y9BOz2dFZzs)。
- 海岸光照和近远层次参考[Guerrilla 的 SIGGRAPH 讲义](https://advances.realtimerendering.com/s2022/SIGGRAPH2022-Advances-Water-Malan.pdf)、[Horizon Forbidden West 水边实机](https://www.youtube.com/watch?v=M3Lbyn-c7Hw)和[游戏水效演变](https://www.youtube.com/watch?v=JW9UZeTnVhk)。
- 河流绕障和破碎水帘参考[Waterways 演示](https://www.youtube.com/watch?v=t54jUPFtRO8)、[Fluid Flux 河道](https://www.youtube.com/watch?v=cgoQ2bet5NE)和[Uncharted 3 洪水特效演讲](https://www.youtube.com/watch?v=t8vplu0JXR4)。
- 手持液面参考[步行时咖啡的晃动](https://www.youtube.com/watch?v=vVbI6engWhU)、[杯体共振实验](https://www.youtube.com/watch?v=eWSx-JvvuPQ)、[Godot 瓶体演示](https://www.youtube.com/watch?v=KsbmwZwHbZI)和[咖啡杯晃动研究](https://journals.aps.org/pre/abstract/10.1103/PhysRevE.85.046117)。

## 复拍

在仓库根目录运行。先用 Godot 导入项目，下面的 godot 代表本机 Godot 4.8 可执行文件。素材写入已被 Git 忽略的 qa/liquids。本机保留改前截图，重新拍摄改后画面不会覆盖改前目录。视频只拼接五段各 90 帧的画面，无声，无插帧。

~~~powershell
$capture = @('--path','game','--resolution','1600x900','--fixed-fps','30','--disable-vsync','--audio-driver','Dummy')
godot @capture -s res://tests/vesper_liquids.gd -- review movie
godot @capture -s res://tests/ch01_liquids.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 movie=1
godot @capture -s res://tests/jinglan_photo.gd -- photo liquids movie only=river,wake,brook,tower,tea_table
godot @capture -s res://tests/jinglan_wake_motion.gd -- review
godot @capture -s res://tests/brumere_liquids.gd -- review movie
./tools/pack_liquids.ps1 -Encoder ffmpeg
godot @capture -s res://tests/water_field.gd
godot --headless --path game --fixed-fps 60 -s res://tests/vesper_rain.gd
godot --headless --path game --fixed-fps 60 -s res://tests/vessel_liquids.gd
~~~
