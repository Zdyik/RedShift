# 镜岚 · 资源记录

本目录包含供 Godot 本地导入的贴图、矢量图标和授权文件。进入场景不需要联网。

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

以下资源来自 [Poly Haven](https://polyhaven.com/)，以 [CC0](https://polyhaven.com/license) 提供。原始文件在 `scans/` 与 `forest/`，共 42 个，约 47.2 MiB，不含 Godot 导入缓存。模型保留 glTF、独立二进制网格和配套的 1K 贴图。材质组的 `diff`、`nor_gl`、`arm` 分别为颜色、OpenGL 法线和按 RGB 打包的环境遮蔽、粗糙度、金属度。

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

## 造型参考

- 燕形纸鸢的展翅和尾穗参考[中国非物质文化遗产网的风筝资料](https://www.ihchina.cn/art/detail/id/29831.html)。
- 氛围参考包括[《燕云十六声》预告页](https://www.youtube.com/watch?v=e8S4yoXNMPU)、[《凡人修仙传》相关视频页](https://www.bilibili.com/video/BV1iGwwe8EyN/)与[《鬼谷八荒》作品页](https://store.steampowered.com/app/1468810/)。未将这些作品的画面、角色、音视频或模型放入工程。
