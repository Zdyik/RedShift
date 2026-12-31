# REDSHIFT · 第三轮林间遮蔽

[打开 15 组实机对照](林间遮蔽实机对照.html)　·　[布吕梅尔松冠交界](林间遮蔽实机对照.html#brumere_pair)　·　[镜岚根间落叶](林间遮蔽实机对照.html#jing_soil)　·　[上一轮水面修复](WATER_REFLECTION.md)

本轮在镜岚和布吕梅尔的高画质环境中处理相邻树冠遮蔽与根系接地。保持两地已有的 SDFGI 配置、水面反射路径、太阳阴影贴图、风场、曝光和人物资产。

## 相邻树冠

单株已有的叶簇可见度描述同一棵树内部的疏密。相邻树的叶片进入视野后，过去主要靠屏幕空间效果补充遮蔽，画面外的树对这部分贡献有限。

- 使用分块中实际生成的树木位置、朝向、缩放和包围盒，区分针叶、垂柳和宽冠榕树。按树冠投影面积、相对高度和疏密程度，从 26 米内选出最多 4 个邻冠。视野外的树也能参与。
- 在叶片经过风场变形后，按实际着色点、法线、邻冠的高度和距离估计透光量。将这个结果与单株已有的遮蔽合并，并补偿材质中影响直射光的权重。模型原有的叶缝、直射投影与背光透射仍在。36 米内保留完整权重，36 至 62 米逐渐减弱。
- 近景表覆盖半径 110 米，外围 26 米仅提供邻冠。与分块一起增删，中心按 16 米对齐。每米一个索引格，512 米原点重置后地址不变。表格为 256 × 320 的 RGBAF，显存约 1.25 MiB。实测布吕梅尔铁路林地登记 127 棵树，其中 65 棵选到邻冠。镜岚榕谷登记 148 棵，其中 89 棵选到邻冠。
- 当前用可透光的椭球近似邻树，最多四株。落在同一米格的树共用邻冠索引，彼此不计算额外遮蔽。该方法无法重建邻树每片叶子的精确光线路径，也没有启用硬件 RTAO。布吕梅尔近处的针叶仍能看到部分叶片平面的轮廓。

## 根系接地

- 镜岚选取听雨榕谷实际生成的 3 棵板根榕。用树皮网格与当前地面求交，分别记录根系贴地的轮廓和树干周围的地面高度。每棵覆盖 8 米见方，256 × 256 的轮廓每格约 3.1 厘米。近土的树皮随离地高度降低环境光，根间空隙减弱旧圆形暗斑。其他树种继续使用原来的林地遮蔽。
- 预存三张接地轮廓，共 18,351 字节。加载时核对树型、朝向与缩放、包围盒和 33 × 33 个相对地面高度。匹配失败会实时计算。若修改榕树几何却没有改变包围盒，请重新生成轮廓。单独平地测试首次求交约 53 毫秒。实际榕谷复测命中 3 份缓存，三份核对与读取共约 4.8 毫秒，两次计时场景不同。
- 布吕梅尔在原有扫描根盘之外，按生成树的旋转、变体、比例与坡度重建 7 条主根和 3 条侧根的近地弯折。根尖埋土或根段悬空时收弱阴影。交叠处取较强遮蔽，限制重复叠黑。树皮侧面与扫描根盘也读取离地间隙。地面影响从 11 米至 24 米淡出，镜岚从 16 米至 26 米淡出。

## 实测方式与局限

Godot 4.8 stable，Vulkan Forward+，RTX 5070 Ti Laptop，1920 × 1080，高画质。所有机位保持 SDFGI 开启。固定机位及动画时间后依次关闭、开启、再次关闭当前被测项。每次等待 96 帧后直接保存 PNG。另一项始终开启。原图在 `qa/evidence/grove/{before,after,repeat}/`。

平均差是两个截图对应像素的亮度绝对差均值，量程为 0 至 255。复拍差比较前后两次关闭状态。末两列是差值超过 2 级的像素数，整帧共 2,073,600 像素。根边只占局部区域，可用对照页的放大镜查看。差值衡量效果能否从渲染本身的波动中分辨出来，不能代表真实感评分或运动画面的稳定性。

| 机位 | 开关平均差 | 复拍平均差 | 开关变化像素 | 复拍变化像素 |
| --- | ---: | ---: | ---: | ---: |
| [朴树向阳面](林间遮蔽实机对照.html#jing_hackberry) | 5.2934 | 0.0390 | 1,229,898 | 8,397 |
| [听雨榕谷 · 树心](林间遮蔽实机对照.html#jing_inner) | 3.6525 | 0.0527 | 859,890 | 8,913 |
| [榕冠东侧](林间遮蔽实机对照.html#jing_east) | 4.4562 | 0.0638 | 797,254 | 9,591 |
| [林缘远山](林间遮蔽实机对照.html#jing_park) | 2.0678 | 0.0387 | 550,596 | 8,536 |
| [松冠交界](林间遮蔽实机对照.html#brumere_pair) | 3.4781 | 0.1364 | 1,135,305 | 23,609 |
| [针叶之间](林间遮蔽实机对照.html#brumere_gap) | 4.6630 | 0.1035 | 1,305,571 | 16,029 |
| [雾中双松](林间遮蔽实机对照.html#brumere_grove) | 2.5579 | 0.1146 | 910,325 | 20,308 |
| [白桦透光](林间遮蔽实机对照.html#brumere_sunward) | 1.9442 | 0.1198 | 745,397 | 16,788 |
| [铁轨对岸](林间遮蔽实机对照.html#brumere_stands) | 0.1228 | 0.0118 | 36,612 | 1,728 |
| [榕根入土](林间遮蔽实机对照.html#jing_root) | 0.1199 | 0.0286 | 15,408 | 3,596 |
| [板根分叉](林间遮蔽实机对照.html#jing_buttress) | 0.1261 | 0.0380 | 18,009 | 3,972 |
| [根间落叶](林间遮蔽实机对照.html#jing_soil) | 0.2051 | 0.0325 | 28,387 | 2,237 |
| [贴地根须](林间遮蔽实机对照.html#brumere_edge) | 0.3465 | 0.0422 | 64,351 | 4,030 |
| [林下分叉根](林间遮蔽实机对照.html#brumere_roots) | 0.1145 | 0.0450 | 21,684 | 5,627 |
| [铁道旁树脚](林间遮蔽实机对照.html#brumere_foot) | 0.1320 | 0.0423 | 21,019 | 3,935 |

15 个机位均通过信号检查，开关平均差大于复拍平均差的 1.12 倍，变化像素比复拍多 300 个以上。固定镜头无法检验快速移动、强风下的闪烁或时序残影。每次切换末尾 24 帧的 GPU 时间取中位数，布吕梅尔双松为 11.52 / 12.26 / 11.95 毫秒，镜岚榕根为 16.95 / 16.96 / 16.89 毫秒。关、开、再关之间也有波动，不能据此推算整张地图的帧率。

### 水面复测

复测另存至 `qa/evidence/water_recheck/`。以关闭 SDFGI 的水域截图为参考，在相同取景和时间下比较旧异常路径与当前修复路径的平均绝对亮度误差。青窑埠从 47.03 降至 2.08，石拱桥从 14.45 降至 1.64，布吕梅尔栈桥从 8.15 降至 1.07。船头、木桩和栈桥脚三处接触阴影也通过原测试。水域六个区域和行星光学 184 项检查均通过。水面仍受原有屏幕空间反射的视野范围限制。

[本次石拱桥水面](qa/evidence/water_recheck/after/river.png)　·　[青窑埠](qa/evidence/water_recheck/after/quay.png)　·　[布吕梅尔栈桥](qa/evidence/water_recheck/after/pier.png)

## 复现

在仓库根目录运行，`godot` 指向项目使用的 Godot 4.8 可执行文件。常规复测无需重建树根缓存。

```powershell
godot --path game --headless -s res://tests/grove_visibility.gd
godot --path game --headless -s res://tests/grove_roots.gd
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/grove_jing.gd -- quality=high
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/grove_brumere.gd -- quality=high
godot --path game --headless -s res://tests/grove_check.gd
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/water_gi_jing.gd -- quality=high recheck focus quay river posts prow
godot --path game --windowed --disable-vsync --resolution 1920x1080 --fixed-fps 60 -s res://tests/water_gi_brumere.gd -- quality=high recheck focus pier foot
godot --path game --headless -s res://tests/water_gi_check.gd -- recheck
godot --path game --windowed --fixed-fps 60 -s res://tests/planet_optics.gd
godot --path game --headless --fixed-fps 60 -s res://tests/surface_travel.gd
```

修改榕树模型或河岸地形后，可在开发环境重新生成榕谷的三张接地轮廓。

```powershell
godot --path game --windowed --disable-vsync --resolution 1280x720 --fixed-fps 60 -s res://tests/grove_jing.gd -- quality=high quick bake_roots pick root
```

## 技术参考

- 邻冠面积、朝向、距离的权重参考了 [GPU Gems 2 第 14 章对动态环境遮蔽的近似](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-14-dynamic-ambient-occlusion-and)。本项目按树冠尺度实现单次透光估计。
- 材质和屏幕遮蔽如何合并，对照了 [Filament 的间接光实现](https://github.com/google/filament/blob/main/shaders/src/surface_light_indirect.fs#L740-L743) 与 [Godot 4.8 Forward+ 着色器](https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl#L1916-L1924)。本轮沿用项目现有植被与扫描素材，未新增第三方运行依赖。
