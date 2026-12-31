# 镜岚 · 听雨榕谷

> 这里记录旧版分布与模型数据。当前版本仅在绛京桥外的湿润凹地保留少量大叶植物，详见[本轮生境和枝干调整](JINGLAN_FOREST.md)与[相同机位的变化](镜岚林地质感对照.html)。

[实机对照](听雨榕谷实机对照.html)　·　[海芋叶面](听雨榕谷实机对照.html#calathea)　·　[普通朴树的变化](听雨榕谷实机对照.html#shoot)　·　[上轮四地植被](WORLD_BOTANY.md)

在镜岚按 J 标记林口，再按一次可取消。从绛京沿南侧大道过桥，按指引走到林间。坐标为 X 31、Z 901。标记只更新罗盘，不移动角色。按 V 切到第一人称，N 切换时辰。实机页面可用 A 和 D 更换机位，Z 开关原图放大镜。两侧均可单独打开原图。共有 12 组同机位与 17 张补拍，包含一个被岩石遮挡的检查机位。两次运行中的风、行人和云层会移动。

## 林地的变化

- [群落布置](game/worlds/jing/rainforest.gd)在两座沿河城市南侧生成湿润河岸，并在东南部适宜的丘陵村落周边生成林斑。地面海拔、坡度、道路和农田会限制生长。主林区再沿步道安排树冠、叶丛和空隙。采用原来的 64 米分区流送，林内没有加载切换。
- [大叶模型](game/worlds/jing/trees/rain_blades.gd)共有四种生长形态。三维叶面沿弧线弯曲，叶柄接在叶基。海芋有向后延伸的两裂，芭蕉具有假茎、层叠叶鞘和由外缘向内收窄的裂口。另有圆叶竹芋和树干附生叶。[材质记录](game/worlds/jing/materials/monsoon/SOURCES.md)列出原始扫描和替代材料。
- [榕树构造器](game/worlds/jing/trees/banyan.gd)提供三种树形。近景每株 89,376 个三角面，含斜枝、板根、气根与垂藤。五个附生点随主干旋转和缩放。[林床模型](game/worlds/jing/trees/rain_litter.gd)包含卷蕨、湿枯叶、幼苗和红鹤蕉。
- 朴树、枫树、垂柳和花树的枝梢使用单独建模的叶片。纹理包含 18 种不同轮廓，具体数量和使用范围见[叶面与枝梢数据](game/worlds/jing/materials/canopy_detail/SOURCES.md)。普通乔木沿用原树位和主干。近景新榕树有独立树干碰撞，叶、蕨和细枝可穿过。
- 近处的渲染批次按 32 米小区分组。林床、大叶、榕树的细节切换分别以批次中心约 29、43、51 米为界，两个等级共用包围盒。更远处继续使用街区的中远景模型。密集的枝叶偶尔相交，转头或经过切换边界仍可能看见细节变化。

## 取材依据

- 参考了对象之间按半径关联、重点地段手工修整的做法。[Massive 的 Snowdrop 雨林制作说明](https://www.massive.se/article/crafting-pandoras-breathtaking-landscape-with-snowdrop/)
- 查阅了茂密植被的遮挡开销、动画几何和分级处理资料。[Guerrilla 的 GDC 讲义](https://media.gdcvault.com/GDC%2B2022/Speaker%2BSlides/AdventuresWithDeferred_McLaren_James.pdf#page=6)　[《神秘海域 4》技术美术讲座公开介绍](https://www.youtube.com/watch?v=aZJQuHZQakQ)　[环境制作讲座](https://www.youtube.com/watch?v=bEIX-EQNZuQ)
- 比对了程序化枝杈、叶片顶点风动和场景组织方式。[tree-gen](https://github.com/TheRealSarin/tree-gen)　[EZ Tree](https://github.com/dgreenheck/ez-tree)　[Casual Forest](https://github.com/xsharov/casual-forest)。项目未引入这些工程的运行依赖。
- 参照真实植物的叶序、叶形、分支和生境。[海芋](https://plants.ces.ncsu.edu/plants/alocasia/common-name/giant-taro/)　[芭蕉](https://plants.ces.ncsu.edu/plants/musa-basjoo/common-name/basjoo-banana-tree/)　[孟加拉榕](https://plants.ces.ncsu.edu/plants/ficus-benghalensis/common-name/bengal-fig/)

## 复查与性能

Godot 4.8 Forward+，RTX 5070 Ti Laptop GPU，1920 × 1080，垂直同步关闭。每次取景等待相机和分区稳定，再采样 31 帧，取视口 GPU 渲染时间中位数。旧版本只有一轮基线，新版本使用实拍和另外两轮复测，每个机位取三轮中位数。下表中 12 个机位的整体中位数从 15.14 ms 变为 16.69 ms。单轮中榕树树干机位最高达到 41.75 ms，另两轮为 18.56 和 17.05 ms。结果有波动，无法代表连续骑行、奔跑或低配置设备的帧率。

| 机位 | 上轮 ms | 本轮 ms |
| --- | ---: | ---: |
| [城门外圃](听雨榕谷实机对照.html#gate) | 10.59 | 11.13 |
| [岩后遮挡](听雨榕谷实机对照.html#bank) | 16.64 | 17.96 |
| [南岸林口](听雨榕谷实机对照.html#approach) | 13.63 | 16.13 |
| [穿行叶下](听雨榕谷实机对照.html#grove) | 15.02 | 19.25 |
| [榕树长枝](听雨榕谷实机对照.html#branch) | 11.19 | 15.20 |
| [气根与树干](听雨榕谷实机对照.html#trunk) | 17.85 | 18.56 |
| [原树荫机位](听雨榕谷实机对照.html#shade) | 17.67 | 17.25 |
| [林间缓坡](听雨榕谷实机对照.html#stream) | 15.51 | 21.38 |
| [跨过林冠](听雨榕谷实机对照.html#valley) | 12.96 | 14.91 |
| [回望绛京](听雨榕谷实机对照.html#road) | 14.14 | 22.00 |
| [朴树枝端](听雨榕谷实机对照.html#shoot) | 15.26 | 14.89 |
| [山前朴树](听雨榕谷实机对照.html#hardwood) | 16.23 | 14.02 |

四个代表性分区的布置回归覆盖 24 棵榕树、120 处附生叶丛、214 丛海芋和 50 株芭蕉。这些数字仅适用于样本。测试同时检查叶片纹理范围、各级网格、地形高度、避让道路、重复加载及 J 键的标记行为。

在项目根目录执行以下命令。浏览页需要本地的 `qa/evidence/monsoon/{before,after}` 原图，Git 忽略了这个目录。复拍本轮不会重建旧版本基线。单独跑耗时测量可将 `-- details` 换成 `-- timing`，不写入照片。

```powershell
godot --headless --path game --import
foreach ($name in 'jinglan_monsoon','jing_banyan','jing_litter','jinglan_laminae','jinglan_botanical','jinglan_trees','jinglan_biomes','jinglan_understory','jinglan_ridgeline','surface_travel') {
    godot --headless --path game --fixed-fps 60 -s "res://tests/$name.gd"
}
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan.gd -- photo
godot --windowed --path game --fixed-fps 60 -s res://tests/jinglan_nature.gd
godot --windowed --path game --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/monsoon_review.gd -- details tag=after
godot --headless --path game -s res://tests/monsoon_proof.gd
```

修改榕树构造器后，用 `godot --headless --path game -s res://tests/jing_banyan.gd -- bake` 更新三个近景网格。普通乔木的重建步骤见[整树资源说明](game/worlds/jing/trees/SOURCES.md)。
