# 局部体积光、空气散射与环境风场

三颗行星现已在局部雾场上叠加持续变化的天气，日照、湿度、风和降水也会响应。[天气系统与验证](PLANET_WEATHER.md) · [实机画面对照](行星天气实机对照.html)

[打开 26 个机位和遮光实验](风场与局部体积光实机对照.html)　·　[查看原始实机帧](qa/evidence/air/)

## 新版 · 随时间聚散的雾

[镜岚渡口 44 秒时间轴](风场与局部体积光实机对照.html#jing_port.weather)　·　[榕谷浓淡对照](风场与局部体积光实机对照.html#jing_fig.pair)　·　[布吕梅尔林间逆光](风场与局部体积光实机对照.html#brumere_wood.weather)

原先的局部雾有固定密度下限，风只能改变内部纹理。现在[天气时钟](game/scripts/air_cycle.gd)在固定机位也会推进。雾从上风一侧聚起，再沿风向退去。最薄的部分先消散，局部雾体的密度可以降到零。远处山谷的水汽晚一些退，保留远近层次。四个地区的平均间隔设为 37 至 49 秒，间隔和强度会缓慢变化，日照、曝光和水面材质保持独立。

- 镜岚的江面、树下、远山雾带、距离雾与高度雾共同变化。切换昼夜和跨区移动时不重启这一过程。
- 布吕梅尔的低雾也会退去，站房、林地和河口有不同的湿度基准，机车蒸汽独立保留。
- 空间站去掉了机库全舱的常驻雾。进气口粉尘、水道湿气与灯下微尘经过后，局部空间可以完全恢复清晰。
- 维斯珀保留基础雨幕，主要变化发生在街灯下和街谷内。进入商铺后，室内原有能见度保持稳定。

### 固定机位验证

每个机位先确认静止时天气时钟会走，再锁定镜头、物体和光源，用游戏内同一套散射计算推进 44 秒天气。每 0.5 秒记录一张 1280 × 720 原画面，共 8 组、712 帧。时间轴默认 4 倍速，支持调整速度、暂停和跳到聚雾或消散时刻。对照中的两张图都开着散射。拍摄时间是本次采样的相对时间，其他时刻进入地图时可能看到不同的阶段。

表格选取第一阵雾中画面变化最大的时刻和随后的清透时刻。亮度差取每张图与起始画面的平均绝对差，明暗对比取画面亮度标准差，亮度范围为 0 至 255。两项都按每 6 个像素采样，记录来自压缩前的渲染结果。消散时亮度差回落、明暗对比恢复，说明画面确实经历了聚雾和放晴。

| 镜头 | 聚雾 | 消散 | 聚雾亮度差 | 消散亮度差 | 明暗对比变化 | 记录 |
|---|---:|---:|---:|---:|---:|---|
| [榕谷 · 穿林光](风场与局部体积光实机对照.html#jing_fig.pair) | 8.5 秒 | 29.5 秒 | 16.07 | 0.44 | 59.1 → 67.2 | [逐帧数据](qa/evidence/air/front/jing_fig/readings.csv) |
| [渡口 · 薄暮](风场与局部体积光实机对照.html#jing_port.pair) | 11 秒 | 31 秒 | 6.64 | 0.22 | 34.4 → 38.4 | [逐帧数据](qa/evidence/air/front/jing_port/readings.csv) |
| [道岔 · 林间逆光](风场与局部体积光实机对照.html#brumere_wood.pair) | 15.5 秒 | 44 秒 | 15.38 | 0.29 | 26.2 → 34.8 | [逐帧数据](qa/evidence/air/front/brumere_wood/readings.csv) |
| [广场 · 站前远眺](风场与局部体积光实机对照.html#brumere_arrival.pair) | 18.5 秒 | 43 秒 | 6.81 | 0.23 | 30.5 → 35.2 | [逐帧数据](qa/evidence/air/front/brumere_arrival/readings.csv) |
| [河口 · 栈桥](风场与局部体积光实机对照.html#brumere_pier.pair) | 17.5 秒 | 43 秒 | 2.94 | 0.07 | 22.1 → 22.7 | [逐帧数据](qa/evidence/air/front/brumere_pier/readings.csv) |
| [空间站 · 溪谷](风场与局部体积光实机对照.html#station_park.pair) | 19 秒 | 36 秒 | 3.50 | 0.24 | 42.8 → 44.6 | [逐帧数据](qa/evidence/air/front/station_park/readings.csv) |
| [机库 · 顶灯](风场与局部体积光实机对照.html#station_hangar.pair) | 17.5 秒 | 36 秒 | 0.78 | 0.08 | 60.2 → 60.5 | [逐帧数据](qa/evidence/air/front/station_hangar/readings.csv) |
| [雨夜 · 路灯](风场与局部体积光实机对照.html#vesper_lamp.pair) | 9.5 秒 | 26 秒 | 1.81 | 0.25 | 41.0 → 41.9 | [逐帧数据](qa/evidence/air/front/vesper_lamp/readings.csv) |

[五分钟天气演算](qa/trend_air_weather_check.log) 覆盖 4 个地区的聚散间隔、强度变化、静止机位、帧率、暂停和卸载，41 项检查通过。[光学检查](qa/trend_air_optics.log) 187 项通过。[遮挡验证](qa/trend_air_shafts.log) 和 [水面回归](qa/trend_water_gi_check_check.log) 也通过。布吕梅尔原有的退出提示仍在。页面控件已作脚本测试，712 张新增图片均核对了尺寸和可读性，未在内置浏览器内目视检查本地页面。

### 重拍新版天气

在项目根目录使用 Godot 4.8 Forward+。加入 `front` 参数后，输出独立存放在 `qa/evidence/air/front/`。不加此参数，原有脚本会覆盖旧版开关对照原片。

```powershell
$view = @('--path','game','--audio-driver','Dummy','--resolution','1280x720','--windowed','--disable-vsync','--fixed-fps','30')
godot @view -s res://tests/air_jing.gd -- photo quality=high front pick fig port
godot @view -s res://tests/air_brumere.gd -- front pick 6 0 8 wood arrival pier
godot @view -s res://tests/air_station.gd -- test=light ch=1 q=2 docked=1 manual_dialog=1 front pick park hangar
godot @view -s res://tests/air_vesper.gd -- review front pick lamp
godot --headless --path game -s res://tests/air_weather.gd
```

---

## 首版存档 · 局部散射开关与风场

以下为加入天气变化前的原始测量。对照页中可通过“首版散射”查看，画面和数值都对应首版。

- [镜岚榕谷](风场与局部体积光实机对照.html#jing_fig.split) 可以沿左侧垂根拖动分界线，看枝叶间的光与背光处能否分开。初次调试时整幅画面平均亮度变化为 40.2，收薄局部雾后为 17.1。主树干仍能看清树皮。
- [草坡受力](风场与局部体积光实机对照.html#jing_grass.contact) 把自然风和日照固定在同一时刻。点“播放风场”可以看模拟行走轨迹经过后，草尖怎样从偏折回到原位。
- [千愿树木牌](风场与局部体积光实机对照.html#jing_pendant.animate) 和 [空间站灯穗](风场与局部体积光实机对照.html#station_lantern.animate) 适合半速播放。沿绳索从固定端往下看，再观察末端与主体摆动的时间差。
- [空间站水道](风场与局部体积光实机对照.html#station_park.split) 的初版逆光下远楼被染黄，整幅平均亮度变化为 45.7。收窄并减薄沿水道分布的雾体后为 6.6。镜头转向岸边时，比较 [池畔水草](风场与局部体积光实机对照.html#station_pond.animate) 和远楼。

静态对照冻结模拟时间，只切换本轮新增的局部雾体。基础天气、远景大气、天空、投影设置和曝光保持一致。左侧画面已经包含本轮其余改动，不能据此估算整个版本的性能或画质提升。连续帧在恢复模拟后另行拍摄，包含雨丝、行人、车流等自然运动。循环播放末尾会跳回第一帧。

## 场景接入

| 地点 | 空气和直射光 | 风与次级运动 |
|---|---|---|
| 镜岚 | 听雨榕谷、城门、林缘、古树、渡口和低地分开设置湿度。晴天下调整片空气的密度，晨雾和落霞保留独立时段。 | 主枝弯曲、枝梢滞后、叶缘扭转。布幡的褶皱传到下摆。愿牌绕绳端转动，穗尾再跟随。地被拨动和原有脚印共存。 |
| 布吕梅尔 | 车站顶棚、道岔林地、河口和岸线叠加局部湿气。原有低雾更薄，受同一股风驱动。 | 白桦和林下植物分别处理。坡地草尖、芦苇和蕨叶响应高度与脚步，站旗上缘固定。 |
| 空间站 | 园林溪面、商街灯下和机库照明带各自布置散射介质。园林高档启用，外部太空保持清晰。 | 把较弱的通风气流投到弯曲甲板上。水草和岸草随风摆动，双杆旗面两端固定，灯串支线、灯体与穗尾分层运动。 |
| 维斯珀 | 路灯下的薄雾和灯具共用位置及可见性，靠门店和高架处控制雾量。高档位只让最近两盏路灯和一盏店铺补光进入动态投影池。 | 阵风方向跟随雨势，雨树、花箱、月季、街边草和巷灯分别响应。高架植物不会被下方道路上的脚步拨动。 |

## 实现与边界

- [局部雾体](game/scripts/local_air.gd) 使用 [三维雾着色器](game/shaders/local_scatter.gdshader)。椭球软边界内叠加两种尺度的噪声，使用世界轴计算漂移，随场景原点移动。介质不自发光，亮度取决于场景光源、阴影和天光。高画质把体积采样基准从 96 提到 144，深度从 96 层提到 112 层，实际横纵分辨率跟随宽高比。切换场景时恢复渲染器设置。
- [户外雾体管理](game/scripts/scatter_banks.gd) 使用 56 米网格，固定在地形坐标上。距镜头 48 至 88 米逐渐淡出，离开范围后回收复用。雾由地形和地标规则布置，没有进行逐建筑气流求解。很细的叶缝仍受体积采样和光源阴影精度限制。
- [共享风场](game/shaders/air_field.gdshaderinc) 在不同地点组合大尺度风向、阵风和横向扰动。镜岚与布吕梅尔按 512 米、维斯珀按 192 米对齐场景原点切换。分层顶点动作保留固定端。布料和灯穗采用程序化摆动，没有刚体碰撞或布料自碰撞。部分商铺灯罩与支架分属不同模型，保持静止。
- [拨草与回弹](game/scripts/grass_wake.gd) 使用玩家当前脚下位置和 6 个历史位置，每 108 毫秒留一个采样。沿连续线段计算推力，作用半径约 0.64 米。历史压力经过阻尼、反向回摆，在 0.54 秒时衰减完。离地后停止延伸轨迹，传送、卸载和乘坐载具不会划出跨地图长痕。草的短时响应独立于土壤脚印。
- 现有时序抗锯齿继续运行。没有新增硬件光追、逐叶光线追踪或专门的历史脚步运动矢量缓冲。没有修改人物模型。实拍覆盖固定机位，不能据此保证快速转镜、不同显卡和所有天气组合中完全没有闪烁或拖影。

## 首版验证

Godot 4.8 Forward+，Vulkan，RTX 5070 Ti Laptop。主对照为 1280 × 720，固定模拟每秒 30 帧。20 组动态镜头各 36 帧，以每秒 15 帧记录原画中央 640 × 360 区域，单组 2.4 秒。

- [遮挡实验](qa/air_shafts.log) 只让相机看到雾和黑色背景。关灯、移除介质时亮度均为零。高档无遮挡时遮光板对应区域平均为 128.23，装入画面外的遮光板后降至 0，缝隙区从 123.28 保持在 123.28。这个实验刻意去掉环境光，数值只描述该测试场景。
- [草坡实拍](qa/air_jing.log) 使用同一拨草程序注入固定路线。以冻结参考帧为基准，中央区域内亮度变化超过 0.035 的像素数从受力时 44,845 降到松开 1.17 秒后的 190。参考帧中的时序采样仍有少量波动。
- [局部雾和足迹](qa/air_air_check_check.log) 219 项通过，[光学检查](qa/air_optics.log) 187 项通过。[灯具和旗幡](qa/air_anchor.log)、[植被与挂件](qa/air_planet_air_motion_check.log)、[灯池与雾体](qa/air_local_air_city_check.log) 和 [跨地图往返](qa/air_surface_travel_check.log) 均通过。
- [水面反射](qa/air_water_gi_check_check.log) 在 1920 × 1080 下重拍 6 个区域，镜岚和布吕梅尔的反射、接触阴影与稳定性检查均通过。布吕梅尔退出时仍有原项目的 `OpVectorExtractDynamic is not supported yet.` 提示，未见本轮着色器编译错误。
- 对照页的切换、半速、逐帧和原图链接通过脚本检查。页面引用的 76 张图片均已按尺寸和可读性复核。内置浏览器不允许打开本地文件，未做页面目视验收。

### 各机位记录

每个状态等待 48 帧，最后 16 帧取 GPU 渲染耗时中位附近的样本。亮度数值按 0 至 255 表示，每隔 3 像素取样。开关差为两张图的平均绝对亮度差，复拍差为开启后再拍一次的差值。连续帧差为中央区域相邻帧的平均绝对亮度差。两项数值接近时，谨慎区分细微的散射变化与时序采样噪声。高处花箱、长街旗幡等机位主要用来检查运动。

| 镜头 | 开关差 | 复拍差 | 变化超过 2 的占比 | 开启时 GPU 毫秒 | 连续帧差 |
|---|---:|---:|---:|---:|---:|
| [榕谷 · 穿林光](风场与局部体积光实机对照.html#jing_fig.split) | 17.121 | 0.188 | 82.38% | 15.05 | 7.085 |
| [榕谷 · 林下侧光](风场与局部体积光实机对照.html#jing_fern) | 16.348 | 0.201 | 89.04% | 15.36 | 4.034 |
| [草坡 · 拨草回弹](风场与局部体积光实机对照.html#jing_grass) | 0.116 | 0.05 | 0.68% | 13.54 | 6.054 |
| [千愿树 · 木牌与穗](风场与局部体积光实机对照.html#jing_pendant) | 5.876 | 0.271 | 81.08% | 12.81 | 2.23 |
| [河街 · 布幡](风场与局部体积光实机对照.html#jing_pennant) | 2.803 | 0.096 | 24.8% | 9.83 | 3.964 |
| [灯市 · 城门](风场与局部体积光实机对照.html#jing_market) | 3.023 | 0.064 | 56.63% | 11.4 | — |
| [城郊 · 林缘](风场与局部体积光实机对照.html#jing_bough) | 15.985 | 0.169 | 85.52% | 11.06 | 5.625 |
| [千愿树 · 树根](风场与局部体积光实机对照.html#jing_wish) | 13.395 | 0.151 | 71.61% | 13.36 | 1.648 |
| [渡口 · 薄暮](风场与局部体积光实机对照.html#jing_port) | 5.305 | 0.039 | 65.06% | 9.34 | — |
| [车站 · 玻璃顶棚](风场与局部体积光实机对照.html#brumere_shed) | 4.87 | 0.11 | 45.78% | 8.0 | 1.097 |
| [白桦 · 叶簇](风场与局部体积光实机对照.html#brumere_canopy) | 4.314 | 0.193 | 54.21% | 9.63 | 3.849 |
| [道岔 · 林间逆光](风场与局部体积光实机对照.html#brumere_wood) | 11.777 | 0.11 | 89.44% | 10.85 | 2.573 |
| [林地 · 蕨类与草尖](风场与局部体积光实机对照.html#brumere_meadow) | 0.994 | 0.089 | 17.07% | 12.3 | 2.747 |
| [河口 · 栈桥](风场与局部体积光实机对照.html#brumere_pier) | 2.303 | 0.057 | 38.13% | 12.74 | — |
| [广场 · 站前远眺](风场与局部体积光实机对照.html#brumere_arrival) | 0.334 | 0.08 | 4.67% | 6.78 | — |
| [空间站 · 溪谷](风场与局部体积光实机对照.html#station_park.split) | 6.613 | 0.282 | 64.04% | 9.7 | 2.358 |
| [长街 · 节庆旗](风场与局部体积光实机对照.html#station_flag) | 0.089 | 0.06 | 0.71% | 8.06 | 2.035 |
| [长街 · 悬灯](风场与局部体积光实机对照.html#station_lantern) | 0.046 | 0.041 | 0.44% | 7.82 | 1.005 |
| [商业街 · 灯笼](风场与局部体积光实机对照.html#station_street) | 3.958 | 0.069 | 31.99% | 6.42 | — |
| [池边 · 水草](风场与局部体积光实机对照.html#station_pond) | 0.41 | 0.192 | 5.33% | 9.89 | 2.851 |
| [机库 · 顶灯](风场与局部体积光实机对照.html#station_hangar) | 1.07 | 0.137 | 8.63% | 4.2 | — |
| [雨夜 · 路灯](风场与局部体积光实机对照.html#vesper_lamp) | 1.805 | 0.087 | 12.29% | 7.3 | 2.681 |
| [高架 · 雨中月季](风场与局部体积光实机对照.html#vesper_verge) | 0.117 | 0.059 | 0.52% | 4.87 | 5.24 |
| [桥侧 · 沿街花箱](风场与局部体积光实机对照.html#vesper_roses) | 0.116 | 0.069 | 0.63% | 5.45 | 6.995 |
| [街口 · 车流](风场与局部体积光实机对照.html#vesper_street) | 1.581 | 0.074 | 11.85% | 7.07 | 3.123 |
| [巷口 · 余光](风场与局部体积光实机对照.html#vesper_alley) | 0.164 | 0.056 | 2.04% | 6.6 | 1.374 |

## 原有开关对照复拍

在项目根目录运行。下列命令使用可执行文件名 `godot`，可替换为本地 Godot 4.8 路径。新结果会更新 `qa/evidence/air/` 下的对应镜头。

```powershell
$view = @('--path','game','--audio-driver','Dummy','--resolution','1280x720','--windowed','--disable-vsync','--fixed-fps','30')
godot @view -s res://tests/air_jing.gd -- photo quality=high
godot @view -s res://tests/air_brumere.gd
godot @view -s res://tests/air_station.gd -- test=light ch=1 q=2 docked=1 manual_dialog=1
godot @view -s res://tests/air_vesper.gd -- review
godot @view -s res://tests/air_shafts.gd
godot @view -s res://tests/planet_optics.gd
godot @view -s res://tests/station_air_anchors.gd
godot --headless --path game -s res://tests/air_check.gd
godot --headless --path game -s res://tests/planet_air_motion.gd
godot --headless --path game -s res://tests/local_air_city.gd
godot --headless --path game --fixed-fps 60 -s res://tests/surface_travel.gd
$view[5]='1920x1080'
godot @view -s res://tests/water_gi_jing.gd -- photo quality=high air_recheck focus quay river posts prow
godot @view -s res://tests/water_gi_brumere.gd -- quality=high air_recheck focus pier foot
godot --headless --path game -s res://tests/water_gi_check.gd -- air_recheck
```

## 技术参考

Godot 的 [FogVolume](https://docs.godotengine.org/en/4.8/classes/class_fogvolume.html)、[体积雾着色器](https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/fog_shader.html) 和 [体积采样设置](https://docs.godotengine.org/en/4.8/classes/class_renderingserver.html#class-renderingserver-method-environment-set-volumetric-fog-volume-size) 用于核对介质坐标、光照和采样接口。树木分层摆动与叶缘权重参考 NVIDIA GPU Gems 3 的 [树木程序化风场](https://developer.nvidia.com/gpugems/gpugems3/part-i-geometry/chapter-6-gpu-generated-procedural-wind-animations-trees) 和 [植被动画与着色](https://developer.nvidia.com/gpugems/gpugems3/part-iii-rendering/chapter-16-vegetation-procedural-animation-and-shading-crysis)。本轮使用项目已有模型和纹理，没有新增外部运行依赖。
