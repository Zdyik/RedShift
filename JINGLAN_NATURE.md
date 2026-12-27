# 镜岚 · 山野光影

[31 组实机对照](镜岚山野对照.html)　[第一人称进入镜岚](Run_Jinglan_Photo.bat)　[图像来源](game/worlds/jing/materials/forest/SOURCES.md)　[上轮器物与街景](JINGLAN_ARTISAN.md)

左列为本轮开工前，右列为调整后。三行依次是绛京南道、山溪浅滩和清晨的松竹林。所有图像均取自游戏主视口。

![南道、浅滩和晨雾，左旧右新](qa/evidence/jing_nature/preview.png)

## 怎么看这组对照

从绛京南门出发，沿南道过石桥。离开南门约 310 米是湿泥车辙，再向南走近百米，路侧便是松竹林。游戏中按 N 切换时辰。打开对照页后，拖动竖线比较同一机位，按 A 和 D 选取前后机位，按 1 至 3 切换同一片林地的早、中、晚三张照片。

## 从参考画面到实机

[Road to Vostok 官方图库](https://roadtovostok.com/screenshots) 的第 3、5、11、12 张分别可观察道路边界、湿地反光、雾中林线和斜射树影。以下是对画面关系的观察和镜岚的实现选择。涉及原作技术的公开依据为开发者的 [Godot Port Update #10](https://www.patreon.com/roadtovostok/posts/godot-port-10-94873896)，其中描述了草丛分块、按距离淡出和远树光照调整。

| 观察 | 镜岚的处理 | 推荐查看 |
| --- | --- | --- |
| 远近树冠有大小和空隙的变化，林下有第二层矮木 | 交错针叶束、枯枝与松果，树下长出幼松、弯竹、散生蕨和矮灌。压低远树几何量，保留松竹和秋叶的地方特征 | [秋林](镜岚山野对照.html#grove)、[松竹林](镜岚山野对照.html#thicket) |
| 草叶和小穗各有高低，草根与泥土在明暗上连着 | 根据坡向、凹地、林地和海拔变化高低与枯绿。每 2 米方格的近草为 960 个三角形，投影只保留 156 个，25 米左右交给 52 个三角形的中景草。投影在 12 米内逐渐淡出，中景草最远约 62 米 | [草根](镜岚山野对照.html#stump)、[浅滩](镜岚山野对照.html#wild) |
| 亮处只占湿路的一部分，碎石和土脊切断水面 | 先插值采样点到路心的偏移向量，再取长度。在 2 米网格中维持间距约 1.66 米的双车辙。四张 2K 扫描提供颜色、法线、遮蔽及粗糙度、相对高度。按土块高度改变湿痕和反射 | [南道](镜岚山野对照.html#road)、[路肩](镜岚山野对照.html#verge) |
| 森林边界受地形遮挡，岩石背阴处有湿痕 | 问剑崖石壁与扫描岩共用同一组风化参数，沿斜交岩层布置裂缝、剥落、苔斑及坡脚碎石。栈道以木架、索缆和垂蔓连接到石脚 | [石峰](镜岚山野对照.html#needle)、[栈道](镜岚山野对照.html#scree) |
| 逆光下远山逐层变淡，近物仍有暗部 | 午后太阳角度和 HDR 天空同步。调低高度雾，增加距离雾，缩小近处环境遮蔽半径，收紧前两段方向光阴影。晨雾、黄昏单独调整天空和体积散射 | [晨雾](镜岚山野对照.html#dew)、[黄昏](镜岚山野对照.html#amber)、[群山](镜岚山野对照.html#hills) |

另外为祈愿树补了连续树干、铜带和铆钉，灵花改用弯曲花瓣及背光透射。浮岛瀑布在同一网格里增加六股侧流及崖口泡沫。枯枝、碎石、幼木和细饰只负责画面，不增加碰撞或触发加载。积水与车辙为表面效果，不会修改行走高度。

分块的取舍参考了 [GodotGrass 的实现说明](https://github.com/2Retr0/GodotGrass)，相关光照参数见 Godot 的 [Environment](https://docs.godotengine.org/en/stable/classes/class_environment.html) 和 [DirectionalLight3D](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html)。新引入的 [Brown Mud 03](https://polyhaven.com/a/brown_mud_03) 来自 Poly Haven，使用 [CC0 授权](https://polyhaven.com/license)。工程沿用既有的树皮、枝叶、林地和岩石扫描。没有导入参考游戏的模型、纹理、画面或第三方插件。

## 性能与画面检查

Godot 4.8，Forward+，Vulkan，RTX 5070 Ti Laptop，1600 × 900。关闭垂直同步，每个机位稳定 17 帧后读取 31 帧，取主视口 GPU 毫秒数的中位数。下表首行再对 31 个机位的结果取中位数。测试未覆盖长距离移动时的 CPU 开销或帧时间尖峰，不能换算成整机帧率。

| 机位 | 调整前 | 本轮 |
| --- | ---: | ---: |
| 全部 31 个机位的中位数 | 6.27 ms | 6.77 ms |
| 绛京南道 | 6.06 ms | 6.77 ms |
| 山溪浅滩 | 6.18 ms | 6.94 ms |
| 松竹林午后 | 6.64 ms | 7.09 ms |
| 松竹林晨雾 | 9.32 ms | 9.28 ms |
| 剑阁栈道下 | 8.68 ms | 11.02 ms |
| 群峰远眺 | 6.64 ms | 5.26 ms |

- [逐机位 GPU、绘制调用与图元数](qa/evidence/jing_nature/gpu.csv)。本轮全组中位数增加 0.50 ms，约 8%。栈道下的岩壁和近景植物最重。个别机位的差异也受设备频率、风动、行人与后台负载影响。
- [曝光抽样](qa/evidence/jing_nature/exposure.csv)。对显示图像隔行错位采样。松竹林晨雾的亮度第 5 百分位从 90 降至 33，第 95 百分位从 211 到 207。近物更容易从雾中分辨出来。蕨丛机位仍有约 3.30% 的样本亮度低于 9，需关注暗屏下的细节。统计只用于检查曝光。
- [落点和重建检查](qa/jl_v8_anchors.log)。绛京南侧三个地块共抽查 1,091 个枯枝及石簇锚点，与渲染三角面的最大高度差小于 0.01 毫米。重载后实例数据一致。只验证了锚点，没有逐顶点测量枝条与土壤的间隙。
- [步行](qa/jl_v8_onfoot.log)和[世界回归](qa/jl_v8_travel.log)。961 处聚落在同一道路网络上。绛京南门至浮鹤院连续跑动约 1,589 米，路线中没有加载或更换玩家。基础画质、山谷、码头茶舍、做旧和器物测试均通过。

对照保留了游戏内正常运行的风、云、水流和行人。城镇和码头机位也可能包括工作区同期的街道与码头改动，不能将它们的差异全部归因于自然光。远处树冠仍有简化叶片，贴崖飞行仍会看到硬折面，天空与雾为四个时段预设。人物沿用占位模型。

## 复拍

在项目根目录运行，使用本机 Godot 4.8 的控制台程序替换 `godot`。对照原图保存在本地 `qa/evidence/jing_nature/before`，常规复拍只写入 `after`。项目沿用原来的 Git 忽略规则，`qa` 下的图像、日志与表格需要随工作区一起保存。切勿用当前版本覆盖旧基准。

```powershell
godot --path game --headless --import
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo nature
godot --path game --audio-driver Dummy --windowed --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo nature timing
godot --path game --audio-driver Dummy -s res://tests/jinglan_nature.gd
godot --path game --headless -s res://tests/jinglan_nature.gd -- preview
godot --path game --headless --fixed-fps 60 -s res://tests/jinglan.gd -- photo
godot --path game --headless --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo foot
```

复拍可追加 `only=road,verge,thicket,amber,dew`。计时命令只向控制台输出，页面与 GPU 表保留本轮测定值。
