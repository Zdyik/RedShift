# 镜岚写实植被素材

第九轮新增 [倒木扫描](deadwood/SOURCES.md) 和 [岩壁置换高度图](OUTCROP.md)，整树网格生成方法与贴图来源见[整树说明](../../trees/SOURCES.md)。

下列 JPG 是 Poly Haven 公开提供的 1K 模型材质图集，按其 [CC0 授权](https://polyhaven.com/license) 使用。每组均保留原始文件名，分别以 `diff`、`alpha`、`nor_gl` 表示颜色、遮罩和 OpenGL 法线。本地模型由程序建模，使用原图集中的指定 UV 区域。

| 文件名前缀 | 素材页面 | 用途 |
| --- | --- | --- |
| pine_tree_01_twig | [Pine Tree 01](https://polyhaven.com/a/pine_tree_01) | 松树末端针叶和细枝 |
| tree_small_02_leaves | [Tree Small 02](https://polyhaven.com/a/tree_small_02) | 近景枝梢与林缘灌丛 |
| fern_02 | [Fern 02](https://polyhaven.com/a/fern_02) | 林下蕨类的四种曲面羽叶 |
| island_tree_02_leaves | [Island Tree 02](https://polyhaven.com/a/island_tree_02) | 林下宽叶、杜鹃与地表枯叶 |

另从 Poly Haven 取得以下 2K 地面扫描，按 [CC0](https://polyhaven.com/license) 使用。每组有三张图，为 `diff` 颜色、`nor_gl` 法线与 `arm` 环境遮蔽、粗糙度、金属度。均通过对应的公开文件清单核对原文件校验值。

| 文件名前缀 | 素材页面 | 文件清单及用途 |
| --- | --- | --- |
| forrest_ground_01 | [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) | [林下苔藓、枯枝和针叶](https://api.polyhaven.com/files/forrest_ground_01) |
| stony_dirt_path | [Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) | [土路碎石、车辙与积水的边缘](https://api.polyhaven.com/files/stony_dirt_path) |

第八轮新增 [Brown Mud 03](https://polyhaven.com/a/brown_mud_03) 的四张 2K JPG。它们来自 [Poly Haven 文件清单](https://api.polyhaven.com/files/brown_mud_03)，按 [CC0](https://polyhaven.com/license) 使用。已核验原文件 MD5，材质由 Godot 生成 mipmap 并压缩，未将网页预览图用作纹理。

| 文件 | MD5 | 用途 |
| --- | --- | --- |
| brown_mud_03_diff_2k.jpg | c3eabb7f0e13ef63091d632c03228163 | 土块和小石粒颜色 |
| brown_mud_03_nor_gl_2k.jpg | dc36255da382749c33eba9288b1cab34 | OpenGL 法线 |
| brown_mud_03_arm_2k.jpg | 4e92d4c6b9766c4692317c8f6afa1a5e | 微凹处遮蔽及粗糙度 |
| brown_mud_03_disp_2k.jpg | 16c32c178e70d043c4524a3383644197 | 控制泥层高低、湿痕和反光边界 |

林下腐殖质与枯叶使用 Rob Tuytel 的 [Forest Leaves 02](https://polyhaven.com/a/forest_leaves_02)，复用 [Brumere 的同一组 CC0 扫描](../../../brumere/nature/ground/SOURCES.md)及其颜色、法线和环境遮蔽通道。

近景草层的分块与距离消隐参考 [Road to Vostok 开发记录](https://www.patreon.com/roadtovostok/posts/godot-port-10-94873896)。根部遮蔽与丛生分布参考 [GodotGrass](https://github.com/2Retr0/GodotGrass) 的思路。本项目用自己的地形三角面、叶片几何和着色器实现。

