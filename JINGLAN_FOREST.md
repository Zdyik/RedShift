# 镜岚 · 从草坡到听雨榕谷

[坡面疏密](镜岚林地质感对照.html#fronds)　·　[榕树分叉](镜岚林地质感对照.html#trunk)　·　[叶柄](镜岚林地质感对照.html#petiole)　·　[芭蕉假茎](镜岚林地质感对照.html#paddle)　·　[实景与游戏并排看](镜岚林地质感对照.html#real_trunk)

在镜岚按 **J** 标记林口，沿绛京南侧大路过长桥，再向树下走。再按一次可取消。标记只改变指南针，仍在同一张连续地图内。

## 哪些地方适合大叶植物

普通山坡保留松、秋枫、朴树及当地的低草、灌木。开敞路肩留出视野。绛京桥外只有一处近水且背风的低地保留榕树与大叶植物。湿润范围由美术指定，范围内的候选根点还要通过地形测试。它是这个虚构世界的局部小气候设定，没有模拟全年气温、土壤水分或真实水文。

| 生境 | 安排 | 依据 |
| --- | --- | --- |
| 树下低洼处 | 少量海芋、竹芋、蕨类 | 地势、林冠距离、林地噪声和周围较高的地形。参考[北卡州立大学海芋资料](https://plants.ces.ncsu.edu/plants/alocasia/common-name/giant-taro/) |
| 靠水的缓坡 | 芭蕉与散生小灌丛 | 先在 12 个方向离散采样。芭蕉要求 58 米内采到水面、坡度比小于等于 0.18、根点高度低于 4.2 米，并留出树冠间隙 |
| 高坡、城门、其他城镇、村落 | 保留原有群落 | 禁止按相同城镇偏移量复制这块湿地，远景和近景使用相同的候选点 |
| 桥头到林口的缓弯 | 低草、枯枝和碎叶 | 海芋、芭蕉、补植灌木和蕨丛的根点离通行线分别至少约 1.65、2.7、1.9 和 1.1 米。叶尖可以伸入空隙 |

同样四个 64 米见方的近景分区中，海芋由 214 丛减到 8 丛，芭蕉由 50 株减到 4 株，榕树由 24 株减到 3 株，附生叶丛由 120 处减到 15 处。海芋与芭蕉合计减少约 95.5%。这些数值只统计回归样本。相应的布置与测试见 [rainforest.gd](game/worlds/jing/rainforest.gd) 和 [jinglan_monsoon.gd](game/tests/jinglan_monsoon.gd)。

## 从根部到树冠

- 榕树有三种树形，每种近景网格 126,121 个三角形。沿弯曲树干安排枝领、气根、树皮损伤和附生叶。普通林地的松、枫、花树、柳、水杉、朴树和圆柏也重新烘焙了 21 棵整树。枝条按母枝曲线定位，分叉保留局部增厚。[普通树木记录](game/worlds/jing/materials/canopy_detail/SOURCES.md)
- 海芋增加膨大的叶柄基部、纵槽、叶片背脊和弯曲的连接段。芭蕉的外层是向外翻卷的干叶鞘，内侧保留青绿新鞘。形态参考[佛罗里达大学的芭蕉资料](https://edis.ifas.ufl.edu/publication/MG040/pdf#page=3)。芭蕉目前复用其他植物的扫描表面，近看纤维方向仍易重复。[素材和授权](game/worlds/jing/materials/monsoon/SOURCES.md)
- 叶片区分正背面受光，反射随观察方向、叶面起伏和时段变化，夜间关闭日间环境反射。林下调整天空补光、间接光与遮蔽，地面补入卷曲落叶。[Godot 空间着色器](https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/spatial_shader.html)
- 参考[《地平线》重制团队的制作说明](https://blog.playstation.com/2024/10/17/horizon-zero-dawn-remastered-a-deep-dive-into-its-enhancements/)，把地区植被层次和局部补光一起检查。游戏对照中不含其他作品的模型和画面。

## 实拍对照与局限

实景取自 Poly Haven 的 [Rainforest Trail](https://polyhaven.com/a/rainforest_trail)（CC0）。六个方向来自同一张 2K HDR 全景，经 Godot 60° 视角与 AgX 映射取景。实景与游戏的地点、天气和曝光条件不同。适合看前后层次、树皮受光、草木间隙，不适合逐像素比相似度。实景中阳光穿过枝叶形成了更小、更亮的光斑。游戏的阴影仍偏整片，草层高度偏齐，部分树干交界能看出网格相交，远树也仍使用简化枝束。

用 1920 × 1080 原图中央约七成宽高区域做检查。从 (292,172) 起每 12 像素取样，到 x 小于 1632、y 小于 918，每张共 7,056 点。用 8 位显示值计算 0.2126 R + 0.7152 G + 0.0722 B，低于 45 记作暗点。此指标只用于发现成片压暗，植被疏密、遮挡与光照都会影响它。

| 机位 | 旧版暗点 | 本轮暗点 |
| --- | ---: | ---: |
| 榕干分叉 | 69.5% | 6.0% |
| 仰看榕冠 | 63.7% | 1.2% |
| 过桥入林 | 43.1% | 14.3% |
| 榕树前的空地 | 41.5% | 22.7% |
| 海芋叶面 | 12.7% | 36.6% |

榕干暗点减少，细脉近景反而偏暗。下一次应优先看叶面在直射、天光和背光下的差异，补足局部透光和枝影细节。全局提亮会压低树冠与天空之间的对比。

## 复查

Godot 4.8 Forward+，RTX 5070 Ti Laptop GPU，1920 × 1080，关闭垂直同步。12 个固定机位各采三次，36 次 GPU 时间的中位数从 16.52 毫秒变为 15.42 毫秒。这个样本不包含连续穿林、分区加载尖峰或不同硬件的表现。实机关闭了界面和角色显示，风与云会变化。

- 本地对照页有 29 对同机位、17 张额外实机和 6 张实景，共 81 张原图。按 A / D 换机位，1 到 4 换分组，Z 查看原始像素。实景默认并排，游戏前后可拖动分隔线。
- Git 忽略 `qa/`。分享页面时需保留 `qa/evidence/monsoon/after/` 的历史原图和 `qa/evidence/canopy/` 的当前图与参照图。历史原图需要旧版游戏才能重拍。
- 运行 [实机取景脚本](game/tests/monsoon_review.gd) 时加上 `canopy`，以免写入历史目录。[取景检查](game/tests/canopy_proof.gd) 会核对原图尺寸及每组变化。地表附着测试要使用图形设备。

```powershell
godot --path game --headless -s res://tests/jinglan_monsoon.gd
godot --path game --windowed --resolution 960x540 --fixed-fps 60 -s res://tests/jinglan_nature.gd
godot --path game --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 -s res://tests/monsoon_review.gd -- canopy tag=after details
godot --path game --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 -s res://tests/monsoon_review.gd -- canopy tag=after timing
godot --path game --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tests/jinglan_probe.gd
godot --path game --headless -s res://tests/canopy_proof.gd
```
