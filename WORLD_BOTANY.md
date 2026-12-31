# 四地植被与实机复查

[打开植被对照](四地植被对照.html)　·　[上轮全地图对照](全地图自然对照.html)　·　[自然环境系统](WORLD_NATURE.md)

本轮有 42 组同机位对照和 13 个单独补拍的机位。拖动分界线对比，A、D 换机位，1 至 4 换地图。缩略图旁的“补拍”只显示本轮实机画面。对照页从本地 `qa/evidence/botany/` 读取 97 张原图。该目录由 Git 忽略，拷贝页面时请一起保留相对目录。两个版本分别运行，风、水、列车与行人的位置会变化。

## 看哪些地方

| 地图 | 树形和选址 | 近景检查 |
| --- | --- | --- |
| [空间站](四地植被对照.html#park_bank) | 溪边垂柳与干地银杏沿环形甲板生长。保留原有树位和碰撞，调整树干上部的分叉与垂梢。 | 溪边有莎草和花穗，背阴处有玉簪，开阔地有三叶草、细草和蒲公英。另检查三种气候区的植株接地。 |
| [布鲁梅尔](四地植被对照.html#brumere_wood) | 铁路旁可见白桦，湿地有多干桤木，暴露的高地有欧洲赤松。 | 到树根处看宽叶、草丛和酢浆草，再到山脊远看林隙。 |
| [维斯珀](四地植被对照.html#vesper_market_bed) | 棕榈与银杏按街区和暴露程度选取。街边雨水花池区分低洼湿处与较干池肩，屋顶使用适应高处的布置。 | 查看扇叶的裂片、下层蕨丛、弯垂的观赏草和花池留空的过水区。 |
| [镜岚](四地植被对照.html#jing_flowers) | 水杉偏好低缓河阶，朴树在中低山坡混生，桧柏出现在高处或迎风岩坡。三种树各有 3 个整树变体。 | 看近处的折弯草叶、干茎、酢浆草、锯齿荨麻和蒲公英。转至水畔看草穗，最后到河湾上空查看树冠轮廓。 |

四张地图新增了 10 个树种配置，银杏在空间站和维斯珀有独立实现。远景仍使用分级网格。近距离的单片小叶、叶脉、法线和枯草会随距离简化。镜岚根据稳定的世界坐标、海拔、坡向和相邻林地选择树种，避免分块重载时重新随机分配。林下群落沿用既有道路和建筑避让。调整集中在植被与渲染，不引入地图内传送。

## 资料和素材

逐叶弯曲、草根遮蔽和远景取舍参考了 GDC 的公开讲座介绍、植被分级图解和开源实现。可查阅 [《对马岛之魂》草地技术](https://www.gdcvault.com/play/1027033/Advanced-Graphics-Summit-Procedural-Grass)、[《地平线》植被制作讲义](https://media.gdcvault.com/gdc2018/presentations/gilbert_sanders_between_tech_and.pdf#page=72)、[Decima 前景草地分析](https://www.guerrilla-games.com/media/News/Files/DecimaSiggraph2017.pdf#page=31) 和 [GodotGrass](https://github.com/2Retr0/GodotGrass)。项目沿用自己的网格和着色器，无需安装新插件。

树形和生境参考了北卡州立大学的[水杉](https://plants.ces.ncsu.edu/plants/metasequoia-glyptostroboides/)、[朴树](https://plants.ces.ncsu.edu/plants/celtis-sinensis/)和[银杏](https://plants.ces.ncsu.edu/plants/ginkgo-biloba/)资料，以及 Woodland Trust 的[湿地林](https://www.woodlandtrust.org.uk/trees-woods-and-wildlife/habitats/wet-woodland/)资料。地形阈值根据游戏的高程和尺度设定。叶面可跨树种复用，具体来源见[镜岚新增的 14 张 CC0 贴图](game/worlds/jing/materials/botany/SOURCES.md)、[布鲁梅尔树冠](game/worlds/brumere/nature/canopy/SOURCES.md)和[林床](game/worlds/brumere/nature/meadow/SOURCES.md)。

## 性能与复测

在 RTX 5070 Ti Laptop GPU、Godot 4.8 Forward+、1600 × 900、关闭垂直同步条件下，镜岚的 18 个配对机位各等待场景稳定后测量 31 帧。每个机位取视口 GPU 时间中位数，再对这 18 个值取中位数，调整前约 9.41 ms，本轮约 10.58 ms。最慢机位本轮为 13.97 ms。画面包含整幅场景，其他同时变化的场景内容、温度和功耗也会影响结果。这组数据无法推断长途移动时的最低帧率。

以下命令在仓库根目录执行，`godot` 指 Godot 4.8 控制台程序。初次运行先导入。修改镜岚新树构造器后用第二条命令重烘焙 9 个网格。原有树种单独烘焙。

```powershell
godot --headless --path game --import
godot --headless --path game -s res://worlds/jing/trees/bake.gd -- native
foreach ($test in 'ch01_botanical','brumere_botanical','vesper_botanical','jinglan_botanical','jinglan_understory','jinglan_ridgeline','surface_travel') {
    godot --headless --path game --fixed-fps 60 -s "res://tests/$test.gd"
}
godot --path game --windowed --resolution 960x540 --fixed-fps 60 -s res://tests/jinglan_nature.gd
```

最后一项从 MultiMesh 回读实例变换，需要实际图形设备。在本机无渲染的后端中，1,091 个实例均误报贴地失败。用 Vulkan 回读后最大垂直误差为 0.00000965 米，全部通过。

下列命令重新拍摄本轮画面并校验对照组。请保留旧版 `*_before` 目录，当前版本无法还原旧版画面。校验脚本检查清单、图像尺寸及每对画面是否完全重复，并将四张缩小的原图排列到 `preview.jpg`。

```powershell
godot --path game --windowed --disable-vsync --resolution 1600x960 --fixed-fps 60 -s res://tests/ch01_nature.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 botany details tag=after
godot --path game --windowed --disable-vsync --resolution 1600x960 --fixed-fps 60 -s res://tests/brumere_forest_review.gd -- botany details tag=after
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/vesper_nature.gd -- botany details tag=after
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 30 -s res://tests/vesper_nature.gd -- review rooftops botany details tag=after
godot --path game --windowed --disable-vsync --resolution 1600x900 --fixed-fps 60 -s res://tests/botany_jing.gd -- botany details tag=after
godot --headless --path game -s res://tests/botany_proof.gd
```
