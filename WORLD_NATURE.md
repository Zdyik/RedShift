# 四张地图的自然环境

从项目根目录打开[全地图自然对照](全地图自然对照.html)，拖动分界线检查同一机位，按 1 到 4 切换地图，A 和 D 切换镜头。右侧可选缩略图，页脚另有两处高层花槽和三处海岸原图。

[四地实机缩略图](qa/evidence/maps/preview.jpg)从左上至右下依次为空间站、布鲁梅尔、维斯珀和镜岚。对照页使用本机 `qa/evidence/maps` 下的原图。这个目录由 Git 忽略，复制对照页时需要一起保留，游戏运行不依赖截图。两次录制中风、天气、列车和背景陈设可能不同。

| 地图与启动入口 | 画面重点 | 机位 |
| --- | --- | --- |
| [空间站](Run_Game.bat) | 环形花园、居住区行道树、草坪和水岸。橡树、白桦、花树、橘树以及棕榈、旱地树和雪松使用分层枝叶。树脚遮蔽根据实际种植点生成。 | 10 |
| [布鲁梅尔](Run_Brumere.bat) | 林地与铁路沿线的树根、弯曲的冷杉枝梢、山脊林带和岩面裂隙。潮岸按水位变化表现湿痕。 | 7，另有 3 张海岸图 |
| [维斯珀](Run_Vesper.bat) | 六区广场和露台使用随风摆动的树冠，街边雨池加入起伏的湿土、积水和湿石。近处的高层花槽带有分叉灌木、蕨叶和碎石。 | 5，另有 2 张高层图 |
| [镜岚](Run_Jinglan.bat) 与 [第一人称入口](Run_Jinglan_Photo.bat) | 两个入口共享竹林、千愿树和浮岛种植。竹节有细纤维和蜡质反光，古树主枝沿弧线连续生长。蕨丛和灵草避开桥口、水道、殿门与祭台。 | 11 |

## 共享资产与取舍

- [空间站树冠](game/scripts/relay_canopy.gd)使用空间站自身的局部重力和树种。近处有折叠叶片与弯曲花瓣，远处通过索引简化保留主枝末端。
- [维斯珀树木](game/scripts/vesper/rain_arbor.gd)复用镜岚整树和枝簇，雨水材质、风场和距离分档在城市内独立设置。[雨池](game/scripts/vesper/rain_bed.gd)使用花槽局部坐标放置植株。
- [布鲁梅尔林地](game/worlds/brumere/woodland.gd)根据生境分簇。[林下遮蔽](game/worlds/brumere/crown_cover.gd)在远处用近似软影控制开销。[岩石](game/worlds/brumere/outcrop_scan.gdshader)的视觉位移不改变原有碰撞。
- [镜岚植被](game/worlds/jing/flora.gd)的近处竹丛每簇有 2,304 片独立叶片。进入近景模型的简化档时，每片叶子由四个三角面降为两个。更远的两档使用扫描枝簇。[浮岛及树下种植](game/worlds/jing/shrine_understory.gd)按固定种子和植物种类合批。[千愿树](game/worlds/jing/vow_tree.gd)共用一套树干、花冠和愿牌网格。
- 这次调整保留了星球内的连续行走和原有星际切换。验证取样覆盖代表性机位和程序生成规则。极远处仍有简化，移动时可能看到细枝密度变化。

## 复核

在项目根目录使用 Godot 4.8。首次启动前运行 `godot --headless --path game --import`。下面的测试分别检查空间站七类树冠、布鲁梅尔林地、维斯珀六区、镜岚植被与跨星球往返。

```powershell
foreach ($test in 'ch01_canopy','brumere_forests','vesper_biomes','jinglan_trees','jinglan_understory','jinglan_sanctuary','surface_travel') {
    godot --headless --path game --audio-driver Dummy --fixed-fps 60 -s "res://tests/$test.gd"
    if ($LASTEXITCODE -ne 0) { throw $test }
}
```

下面的图形测试刷新调整后画面，保留原始基线。请分别运行。最后一项校验 33 组图片的完整性、分辨率和前后文件是否相同，并生成缩略图。

```powershell
godot --path game --windowed --disable-vsync --resolution 1600x960 --fixed-fps 60 -s res://tests/ch01_nature.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 allworlds tag=after
godot --path game --windowed --disable-vsync --resolution 1600x960 --fixed-fps 60 -s res://tests/brumere_forest_review.gd -- allworlds tag=after
godot --path game --windowed --disable-vsync --resolution 1600x960 --fixed-fps 60 -s res://tests/brumere_nature.gd -- coast_review
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/vesper_nature.gd -- allworlds tag=after
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/vesper_nature.gd -- review rooftops
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 60 -s res://tests/maps_jing.gd -- allworlds tag=after
godot --path game --headless -s res://tests/maps_proof.gd
```

## 性能抽样

在 RTX 5070 Ti Laptop、Forward+ 下，布鲁梅尔高山与山口机位的 GPU 帧耗时中位数曾分别达到 20.94 和 17.21 毫秒，单独复跑是 10.93 和 8.39 毫秒。同一版山脊林海为 7.81 毫秒，旧版为 4.54 毫秒。镜岚最后一轮竹叶特写为 9.99 毫秒。各机位仅取短时间窗口，后台任务也会影响数值。持续帧率、快速穿林时的加载峰值及低显存设备表现仍需实地测试。
