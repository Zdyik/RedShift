# 镜岚 · 第九轮林冠与岩壁

[启动镜岚写实版](Run_Jinglan_Photo.bat)　[39 组实机对照](镜岚林岩对照.html)　[原图目录](qa/evidence/jing_forest/)　[返回世界说明](JINGLAN.md)

## 先看这三处

| 机位 | 主要变化 |
| --- | --- |
| [松林 380 米](镜岚林岩对照.html#pine380) | 远树保留主干弯折、分枝和梢头，叶色随冠层遮挡变化。树脚有柔和投影，画面右边的石头保留了扫描形状。 |
| [松林 150 米](镜岚林岩对照.html#pine150) | 原先几张大叶片之间能看见断开的树枝。现在枝束从实体枝条伸出，可以沿着树干向上看冠内的空隙。 |
| [问剑崖断口](镜岚林岩对照.html#split) | 检查从崖面上伸出的松枝、薄层翘边、暗缝与断口。另有[石峰全景](镜岚林岩对照.html#needle)。 |

前三个松林机位瞄准绛京南郊同一棵松，水平距离为 25、150、380 米。视场角分别为 36°、9°、4.3°，用于放大远树缺陷。每组前后的机位、视场角、时段相同。七组远近复查的左图是本轮第一版，右图是收到远景反馈后的最终版。其余 32 组从本轮开始前比到最终版。风、日照云影、水和行人一直在动，部分机位也会看到同期的建筑和路面更新。

![松林 150 米、松林 380 米和问剑崖断口，左首版，右最终版](qa/evidence/jing_forest/preview.png)

## 树冠与林线

- [整树](game/worlds/jing/trees/SOURCES.md)有松、枫、花树、柳各三种。12 个近景模型共 317,682 个顶点、217,305 个三角形。松树每棵有 6,097 枚独立三角形针叶，幼松每棵 1,500 枚。阔叶有卷曲单叶，柳有分段垂条，花瓣按枝梢方向生长。贴近松枝时大枝束逐渐隐去，保留独立针叶。
- 中远树复用整树的分枝位置。16 组实拍枝叶组合保留针束间的透光孔，内侧和梢端使用不同的受光强度。中景松树有 2,464 个三角形，远景 402 个。距离以 64 米地块中心估算，原先的约 110 米和 317 米分界还在。问剑崖的松树按更小的空间分组独立切换。
- [远山林线](game/worlds/jing/ridgeline.gd)按海拔、坡度和背风程度布置松林，避开耕地、城镇、河面与道路。在原 830 米边界内外交叠，最远约 1.87 公里渐隐。西部、梯田、绛京南门三处在 731 至 1,870 米环带内分别生成 5,801、4,266、4,039 棵。这些数目包含相机后方和遮挡中的树。
- 344 米实时阴影范围以外，[地面投影](game/worlds/jing/stand_shade.gd)按常规地块里的树干坐标缓存树冠覆盖，随太阳方向偏移。它是软阴影近似，至常规林区外缘逐步淡出。最远山脊上的树主要靠树冠受光和空气透视表现，仍能看出简化，过渡距离也可能有可见的枝叶变化。

## 山石与地面

- 问剑崖和浮岛使用[岩壁高度图与四通道扫描](game/worlds/jing/materials/forest/OUTCROP.md)。圈层共边，岩面按地层起伏，近处有内陷断口与翘起岩片。侧壁细节参与渲染与阴影，崖顶、栈道和踏脚处保留原有行走边界。
- 西部等野外陡坡另外使用[地形三角网格](game/worlds/jing/terrain.gd)细分。只改陡坡内部点，避开道路、农田与城镇。碰撞、画面和高度查询共享每个细分点。西部 64 米样方增加 197 个中心点，2,442 个碰撞面逐面核对，最大高度误差约 0.016 毫米。岸边鹅卵石也改为闭合多环网格。
- 树根附近分布小灌丛、蕨类、草本、苔土、落叶、[扫描倒木](game/worlds/jing/materials/forest/deadwood/SOURCES.md)和分层菌盖。[林下覆盖图](game/worlds/jing/forest_floor.gd)由实际树位生成，跨地块衔接。倒木用七点检查坡度，限制在所属地块内，作为装饰不加碰撞。
- 六个 64 米样方内，以 55 棵树为圆心，半径 2.5 米。只开关新增林下群落，其他种子与位置固定。计数从 255 增至 562，平均每平方米从 0.2361 增至 0.5204 簇。重叠区域按各自样圆计入，结果代表样本树周围的野生植物簇。另一次 12 个样方测试核对了 31 根倒木、16 组菌盖和 217 个远景树影锚点。

## 性能与复查

Godot 4.8、Vulkan Forward+，RTX 5070 Ti Laptop，1600 × 900，关闭垂直同步。固定画面稳定后，每处取 31 帧的 GPU 时间中位数。下表再取 32 处的中位数。两轮独立运行包含同期环境改动，成绩反映整幅画面。连续移动时的 CPU 流送开销另计。

| 指标 | 本轮开始前 | 最终版 |
| --- | ---: | ---: |
| GPU 时间 | 7.16 ms | 9.10 ms |
| 绘制调用 | 1,622 | 2,010 |
| 渲染图元 | 6,185,211 | 8,561,497 |

最重机位为问剑崖近景，GPU 用时 14.02 ms。[分机位记录](qa/evidence/jing_forest/gpu.csv)和[亮度抽样](qa/evidence/jing_forest/exposure.csv)均在本机。对照页需要保留工作区的 `qa/evidence/jing_forest`，项目默认忽略 `qa`。单独运行游戏无需这些截图。

绛京至浮鹤院连续步行测试走过 1,589 米，路网检查可从绛京到达 961 个地点。写实场景的移动、原点切换、渡船与峡谷测试均通过。下列命令在工程根目录执行，重拍只更新右侧图。树和岩石的素材授权在各自目录中记录。

```powershell
godot --headless --path game --import
godot --headless --path game -s res://tests/jinglan_trees.gd
godot --headless --path game -s res://tests/jinglan_biomes.gd
godot --headless --path game -s res://tests/jinglan_ridgeline.gd
godot --headless --path game -s res://tests/jinglan_outcrop.gd
godot --path game -s res://tests/jinglan_understory.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jinglan_continuity.gd -- photo foot
godot --path game --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo forest
godot --path game --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo distance
godot --path game --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo macro
godot --headless --path game -s res://tests/jinglan_nature.gd -- forest preview
godot --path game --resolution 1600x900 --disable-vsync -s res://tests/jinglan_photo.gd -- photo forest timing
```
