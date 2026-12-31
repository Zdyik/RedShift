# 第四轮 · 材质与几何验收

[打开 33 个机位的实机对照](材质与几何实机对照.html)　·　[山石逐件测量、许可与加工记录](CRAG_PROFILES.md)

这轮覆盖镜岚和布吕梅尔的建筑、桥梁、街道小件与山石。优先让逆光能扫出真实截面，让光泽随使用部位和材质改变。未调整人物、空间站和水面渲染算法。测试中另修复了切换地区时导航标记仍查询已离场角色位置的问题。

## 先看这几个机位

| 机位 | 观察目标 | 复查与改动 |
| --- | --- | --- |
| [镜岚桥栏](材质与几何实机对照.html#jing_rail) · [莲苞侧光](材质与几何实机对照.html#jing_grazing) | 扶手转折处有连续的窄高光，柱帽与栏芯有厚度 | 重建扶手、收腰小柱、透空栏芯与莲瓣。灰度图暴露了原扫描的铺砖线，改用无砖缝的孔隙层，降低已打磨石材的法线起伏 |
| [拱券](材质与几何实机对照.html#jing_voussoir) · [桥底](材质与几何实机对照.html#jing_arch) | 外缘分石，拱脚与拱腹砌缝能衔接 | 降低旧材质的重复黑边，补足七列错缝石衬。五个拱孔都检查了净空 |
| [城楼瓦顶](材质与几何实机对照.html#jing_ridge) · [木栏](材质与几何实机对照.html#jing_gallery) · [招牌](材质与几何实机对照.html#jing_tea_sign) | 瓦肩有搭接唇，木材纹理随构件方向变化 | 瓦件增加翘曲和压边，街廊与窗格细化截面。招牌、门槛、门环和部分石阶以微表面改造为主 |
| [钢拱接头](材质与几何实机对照.html#brumere_joint) · [护栏](材质与几何实机对照.html#brumere_guard) · [灯具](材质与几何实机对照.html#brumere_lamp) | 斜撑有接头，灯芯无遮挡，护栏不悬空 | 重建钢拱翼缘、铆钉、连接板、柱脚和金属套环。复查时错开灯笼正面的笼条 |
| [钟塔百叶](材质与几何实机对照.html#brumere_slate) · [钟塔远景](材质与几何实机对照.html#brumere_spire) | 局部有真实瓦片搭接，远景保留钟塔外形 | 六档塔顶在近景采用 520 至 2,704 片实体瓦。圆窗采用卷边和分层百叶，小尖塔补铜套与尖顶 |
| [主峰岩缝](材质与几何实机对照.html#jing_split) · [林前巨石](材质与几何实机对照.html#jing_boulder) · [林间岩石](材质与几何实机对照.html#brumere_stone) | 检查轮廓折线、裂缝和岩层的破损断面 | 恢复近景扫描网格、细分长边，在选定区域沿高度图补点，坡脚片岩增加分层，保留天然岩层的规则节理和远景简化版本 |

## 微表面做法与开销

- 九条材质路径共用一份五层纹理数组。石料、破岩、木材、金属、瓦面分别来自 [Concrete Floor](https://polyhaven.com/a/concrete_floor)、[Worn Rock Natural 01](https://polyhaven.com/a/worn_rock_natural_01)、[Wood Table Worn](https://polyhaven.com/a/wood_table_worn)、[Metal Plate 02](https://polyhaven.com/a/metal_plate_02) 和 [Marble Cliff 03](https://polyhaven.com/a/marble_cliff_03)。只提取法线与粗糙度的局部变化，沿用游戏原有底色。扫描素材按 [Poly Haven 资产许可](https://polyhaven.com/license) 使用。布吕梅尔另取得 [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) 的高精度网格。
- [离线转换](game/tests/bake_finish_detail.gd)生成 5 × 1024²、11 级缩小纹理。RG 储存坡度，B 储存局部粗糙度差异，A 储存坡度平方和。GPU 回读逐层比对通过。磁盘占 23,208,833 字节，完整 RGBA8 数组理论显存约 26.67 MiB。中低画质参数、无渲染设备或 `finish=off` 时跳过该层，几何调整独立保留。
- [材质代码](game/shaders/finish_detail.gdshaderinc)把常摸的边缘、凹槽、湿润区分别处理。木纹沿构件方向，山石用三向投影。像素装不下的高频起伏按方差拓宽高光，远处渐退。实现参考 [Mikkelsen 的表面梯度方法](https://jcgt.org/published/0009/03/04/) 和 [Filament 的高光抗锯齿](https://google.github.io/filament/main/materials.html#materialdefinitions/materialblock/specularantialiasing)。
- Godot 4.8，Forward+，RTX 5070 Ti Laptop，1920 × 1080，高画质，SDFGI 开启。每次曝光等待 80 帧，取末 20 帧 GPU 时间排序后的第 11 项。每个机位取两次打开的均值减去中间一次关闭的值，33 个差值的中位数约 **+0.32 ms**。同一机位三次图元数相同。这只衡量微表面开关，包含运行时波动，未分离几何开销。
- 高负载例子为镜岚主峰首拍约 2,247 万个渲染图元，布吕梅尔林间侧光两次开启的 GPU 时间均值约 17.0 ms。包含阴影等绘制开销。固定镜头不能保证连续移动时稳定 60 帧。布吕梅尔运行日志仍可见 `OpVectorExtractDynamic is not supported yet.` 提示，本次未出现着色器编译报错或丢图。

## 验收方法

1. **实机画面**　四组彩色 PNG 与三组灰度 PNG 共 231 张。整体对照沿用第四轮前相同机位的存档，水波、飞鸟、纸鸢等动态物体可能有时间差。材质开关使用同一套新几何，暂停动画后依次开启、关闭、再开启。几何配套的旧刻缝修正始终保留。灰度数据来自 [Godot 的法线与粗糙度缓冲](https://docs.godotengine.org/en/stable/classes/class_compositoreffect.html#class-compositoreffect-property-needs-normal-roughness)，只解读不透明表面。天空和透明物背后的深度内容不能用于判断玻璃或水面光泽。
2. **粗糙度**　[检查脚本](game/tests/relief_check.gd)按 2 × 2 像素间隔抽样，每张 518,400 点。开关差值至少比复拍差值大 10 个灰度级才计入。普通机位有效点占比须比复拍波动占比高出 1 个百分点以上。高架桥远景要求多于 100 个有效点且占比不超过 2%，防止远景保留过强颗粒。复拍差异达到 10 级的点占比上限 0.25%，新增高于 252 的截顶点占比上限 2.5%。33 组全部通过，有效变化中位数 20.206%，高架桥远景 0.054%，最大新增截顶 0.218%。这项检查衡量材质开关影响范围，不能替代视觉判断。[原始检查记录](qa/relief_validation.log)
3. **镜岚建筑**　[110 份网格](qa/relief_profiles.log)共 2,184,236 个三角形，通过退化面、瓦件搭接、细节层级、净空与碰撞面检查。石桥为 163,352 个三角形，预算 165,000。按脚本抽取桥栏高度区域三角形的一条边，长于 2.7 米的样本从 844 降至 194，下降 77%。这不是整座桥所有可见直线的统计。
4. **布吕梅尔建筑**　[19 份网格](qa/relief_final_rook.log)共 8,343,128 字节，无零面积或反向面。[64 处灯具](qa/rook_lighting_final.log)和 [253.34 公里可玩路线](qa/rook_routes_final.log)检查通过。
5. **山石**　[9 份扫描网格](qa/relief_final_rock.log)与[岩墙接缝、净空](qa/relief_final_outcrop.log)检查通过。布吕梅尔第三款岩石最长边从 94.05 厘米降至 13.64 厘米，镜岚巨石从 14.47 厘米降至 7.25 厘米。巨型弯崖仍有 1.75 米左右的长边。数值均为模型空间测量，未计入实例缩放。
6. **回归**　[水面反射六个区域](qa/relief_reflect.log)、[镜岚地图](qa/relief_route_jinglan.log)与[跨星球往返](qa/relief_route_surface_travel.log)均通过。静态复拍无法证明所有天气、连续运镜、远近模型切换和所有建筑变体都没有闪烁或穿插。

## 复测

在项目根目录运行下列命令，`godot` 指 Godot 4.8 可执行文件。实机拍摄需要 Forward+ 图形设备，会更新对照页的本轮照片，保留原始基线。重新拍摄后可用验收日志核对页面中记录的本次占比。

```text
godot --path game --headless -s res://tests/jing_arch_profiles.gd
godot --path game --headless -s res://tests/brumere_rook.gd
godot --path game --headless -s res://tests/crag_profile.gd
godot --path game --headless -s res://tests/jinglan_outcrop.gd
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/relief_brumere.gd -- quality=high after compare_finish measure
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/relief_jing.gd -- quality=high after compare_finish measure pick arch span rail cap grazing tiled_eave knocker threshold landing tea_sign boulder joint split voussoir soffit pagoda gallery rock_base
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/relief_jing.gd -- quality=high after compare_finish measure pick ridge roof_wait
godot --path game --headless -s res://tests/relief_check.gd
```

如需从原图重新制作数据，在已导入的工程中用图形设备运行 `godot --path game -s res://tests/bake_finish_detail.gd`。布吕梅尔的金属件与塔瓦可用 `godot --path game --headless -s res://tests/brumere_rook.gd -- bake` 重建。
