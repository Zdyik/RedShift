# 镜岚 · 资源记录

本目录包含供 Godot 本地导入的贴图、矢量图标和授权文件。进入场景不需要联网。

第八轮的 [林地与泥路材质清单](forest/SOURCES.md) 记录了新增的四张泥土扫描及复用的枝叶、林下地表和碎石素材。另见 [山野实机对照与测试](../../../../JINGLAN_NATURE.md)。

第七轮新增的 [artisan 贴图目录与生成提示词](artisan/PROMPTS.md) 包含 21 张使用内置 image_gen 独立生成的 PNG。图案为镜岚原创场景设计，材质以写实质感为目标。该目录的图像由模型生成，和下方各库的外部扫描资产分开记录。

| 内容 | 用途 | 来源与许可 |
| --- | --- | --- |
| `mossy_rock_diff_1k.jpg`、`mossy_rock_nor_gl_1k.jpg`、`mossy_rock_rough_1k.jpg` | 1K 漫反射、OpenGL 切线空间法线和粗糙度，分别供山石、灵岛、古树及近岸使用 | [Poly Haven · Mossy Rock](https://polyhaven.com/a/mossy_rock)，[CC0](https://polyhaven.com/license) |
| `anchor.svg`、`compass.svg`、`feather.svg`、`wind.svg` | 行舟、骑马、纸鸢和御剑时的操作提示。画布改为 64 像素，描边改为白色，由界面着色 | [Feather Icons 4.29.2](https://www.npmjs.com/package/feather-icons/v/4.29.2)，Cole Bemis，[MIT 授权原文](LICENSE) |

地形和花丛的噪声由引擎内置的 [FastNoiseLite](https://github.com/Auburn/FastNoiseLite) 提供。复用工程中的 `assets/surfaces`、环境音、几何构造工具和角色控制器。没有额外的运行时插件依赖。

## 天空与表面材质

新增的八个源文件约 23.5 MiB，许可均为 [Poly Haven CC0](https://polyhaven.com/license)。HDR 贴图用于天空与环境反射，表面贴图按漫反射、OpenGL 法线与粗糙度导入。

| 文件 | 内容与出处 |
| --- | --- |
| `kloppenheim_03_puresky_2k.hdr` | 日间多云天空，[Kloppenheim 03 Pure Sky](https://polyhaven.com/a/kloppenheim_03_puresky) |
| `qwantani_dusk_2_puresky_2k.hdr` | 暮色云层，晨雾和夜景也基于这张贴图调色，[Qwantani Dusk 2 Pure Sky](https://polyhaven.com/a/qwantani_dusk_2_puresky) |
| `weathered_planks_*_2k.jpg` | 栈桥、船板、店铺与建筑木构，[Weathered Planks](https://polyhaven.com/a/weathered_planks) |
| `rock_face_*_2k.jpg` | 峭壁与悬山下侧，[Rock Face](https://polyhaven.com/a/rock_face) |

## 岩石、树根、路面和植被

以下资源来自 [Poly Haven](https://polyhaven.com/)，以 [CC0](https://polyhaven.com/license) 提供。前三轮的资源在 `scans/` 与 `forest/`，共 42 个，约 47.2 MiB，不含 Godot 导入缓存。模型保留 glTF、独立二进制网格和配套的 1K 贴图。材质组的 `diff`、`nor_gl`、`arm` 分别为颜色、OpenGL 法线和按 RGB 打包的环境遮蔽、粗糙度、金属度。

| 资源 | 用途 |
| --- | --- |
| [Boulder 01](https://polyhaven.com/a/boulder_01) | 山径、坡地和悬山下缘的岩块网格 |
| [Tree Stump 01](https://polyhaven.com/a/tree_stump_01) | 近景林地残桩网格 |
| [Pine Roots](https://polyhaven.com/a/pine_roots) | 拆分使用两组盘根网格，按树木位置和坡度散布 |
| [Stone Pathway](https://polyhaven.com/a/stone_pathway) | 2K 地面铺石，包括色差、法线与缝隙遮蔽 |
| [Stone Wall](https://polyhaven.com/a/stone_wall) | 1K 砌石表面，用于建筑基座等处 |
| [Mud Forest](https://polyhaven.com/a/mud_forest) | 2K 林下湿泥与枯枝 |
| [Dirt Aerial 02](https://polyhaven.com/a/dirt_aerial_02) | 1K 山道泥土、坡面和裸地 |
| [四组枝叶与蕨类图集](forest/SOURCES.md) | 1K 颜色、透明遮罩和法线，配合程序生成的树冠、林下层与落叶 |

石阶、墙面和千愿古树的主体由项目建模，岩块、树桩与两组树根使用导入的扫描网格。

## 第四轮 · 问剑崖与林下

本轮新增 22 个模型和贴图文件，合计约 24.58 MiB，另复用 `forest/` 下 4 张颜色和法线图以及 2 张透明度图。以下均来自 [Poly Haven](https://polyhaven.com/license)，许可为 CC0。原件按 Poly Haven 文件接口所列 MD5 核对。表中面数按 glTF 三角形索引计算，不含引擎生成的远景层级。

| 来源 | 原始三角形 | 导入前三角形 | 处理与用途 |
| --- | ---: | ---: | --- |
| [Coastal Cliff 01](https://polyhaven.com/a/coastal_cliff_01) | 461,824 | 24,938 | `jl_cliff.gltf`，弯折长崖面，收拢四边，按山柱的长短轴布置 |
| [Rock Face 02](https://polyhaven.com/a/rock_face_02) | 29,566 | 12,713 | `jl_face.gltf`，保留 2K 表面贴图，嵌入岩柱上层 |
| [Tree Small 02](https://polyhaven.com/a/tree_small_02) | 2,062,487 | 139,418 | `jl_tree.gltf`，烘焙树枝第二套 UV 与纹理变换，重新接入叶片遮罩 |
| [Fern 02](https://polyhaven.com/a/fern_02) | 6,232 | 6,232 | `jl_fern.gltf`，四种独立植株。按树脚和泉边散布，忽略展示网格的偏移 |

离线处理使用 [meshoptimizer 项目中的 gltfpack](https://github.com/zeux/meshoptimizer/tree/master/gltf) 0.25.0。它不随游戏分发。重新制作时，将原始 glTF 及其附属文件放进 `qa/jing_sources/valley/`，在该目录执行下列命令，最后回到项目根目录运行 `node tools/prepare_jing_scans.cjs`。它把最终资源写入 `game/worlds/jing/materials/scans/`。运行游戏只需已有资源与 Godot。

```sh
gltfpack -i coastal_cliff_01_1k.gltf -o jl_cliff.gltf -tr -noq -kn -km -si 0.054 -se 0.02 -sp
gltfpack -i rock_face_02_2k.gltf -o jl_face.gltf -tr -noq -kn -km -si 0.43 -se 0.01 -sp
gltfpack -i tree_small_02_1k.gltf -o jl_tree.gltf -tr -noq -kn -km -si 0.068 -se 0.035 -sp -sa
gltfpack -i fern_02_1k.gltf -o jl_fern.gltf -tr -noq -kn -km
```

水面使用 Stefan Gustavson 与 Ian McEwan 的 [psrdnoise2.glsl](https://github.com/stegu/psrdnoise/blob/main/src/psrdnoise2.glsl) 计算波面梯度。原始 MIT 授权与版权声明保留在 [psrdnoise2.gdshaderinc](../psrdnoise2.gdshaderinc) 头部。悬山瀑布的实现参考 [godot-waterfall-shader](https://github.com/frepiso/godot-waterfall-shader) 的分层思路，未引入其代码或插件。

## 第五轮 · 漆木、灰泥与铸件

新增内容来自 Poly Haven 的两套 [CC0 材质](https://polyhaven.com/license)，位于 `wear/`。保留官方 1K JPEG 文件共 7 张，合计 5,495,715 字节。导入前按其文件清单核对大小与 MD5。仅颜色贴图使用 sRGB。运行时不调用外部服务。

| 资源与下载清单 | 文件名后缀 | 用法 |
| --- | --- | --- |
| [Wood Peeling Paint Weathered](https://polyhaven.com/a/wood_peeling_paint_weathered) · [清单](https://api.polyhaven.com/files/wood_peeling_paint_weathered) | `mask`、`diff`、`nor_gl` | 根据门板的木纹走向和每块木板单独的取样位置，控制露木、残漆和翘边。 |
| [Damaged Plaster](https://polyhaven.com/a/damaged_plaster) · [清单](https://api.polyhaven.com/files/damaged_plaster) | `arm`、`diff`、`disp`、`nor_gl` | 用灰泥高度、遮蔽和粗糙度控制雨痕下的剥落，局部复用于石面和锈斑。 |

复用[工程通用材质](../../../assets/surfaces/SOURCES.md)中的 [ambientCG Scratches 005](https://ambientcg.com/view?id=Scratches005) 与 [Poly Haven Rusty Metal Sheet](https://polyhaven.com/a/rusty_metal_sheet) 表现划痕与金属蚀坑。镜岚单独绑定这些贴图，未改动空间站材质。

调研了 [Godot Curvature Shader](https://github.com/NovemberDev/godot_curvature_shader) 和 [Material Maker](https://materialmaker.org/)。工程内对相邻面的转角分类和使用痕迹定位由 [wear.gd](../wear.gd) 与 [wear.gdshaderinc](../wear.gdshaderinc) 实现，没有引入上述项目的代码或插件。

## 造型参考

- 燕形纸鸢的展翅和尾穗参考[中国非物质文化遗产网的风筝资料](https://www.ihchina.cn/art/detail/id/29831.html)。
- 氛围参考包括[《燕云十六声》预告页](https://www.youtube.com/watch?v=e8S4yoXNMPU)、[《凡人修仙传》相关视频页](https://www.bilibili.com/video/BV1iGwwe8EyN/)与[《鬼谷八荒》作品页](https://store.steampowered.com/app/1468810/)。未将这些作品的画面、角色、音视频或模型放入工程。
