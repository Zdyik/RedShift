# 叶簇与透光

[布吕梅尔白桦](叶簇透光实机对照.html#sunward)　·　[同一树冠的叶影](叶簇透光实机对照.html#overlap)　·　[60 米长焦](叶簇透光实机对照.html#view60)　·　[风动连续帧](叶簇透光实机对照.html#clip_wind)　·　[镜岚榕树](叶簇透光实机对照.html#inner)

页面直接读取本机 `qa/evidence/reach` 的实机 JPEG。此目录按项目规则不进入版本库，转移对照页需一并携带 before、after、enabled、disabled 和 wind 五个子目录。游戏运行不读取这些图片或离线工具。新旧版相同地点、相同相机分别运行，风、雾、烟和列车位置可能不同。

## 为什么过去看起来像一块

铁路旁白桦的旧枝梢在一张宽面上裁出一簇叶形。同一张面里的叶子没有真实间距，无法彼此投影。现在高画质近景把这四种阔叶树的枝梢拆到单叶。树干位置、地形和铁路没动。主枝长出弯曲次枝、内膛短梢和末端细枝，叶片沿节位错开，叶尖独立偏转。末梢保留有限直径，避免叶柄在空中断开。

由 `game/tests/reach_canopy.gd` 检查实际索引，每片叶以底部的两个顶点和第一片三角形计一次。计数是原型几何量。视锥剔除、季节和基于画面大小的降级会改变可见数量。

| 布吕梅尔树种 | 三个高画质近景原型的独立叶片数 | 近景整簇裁切面三角形 |
| --- | ---: | ---: |
| 白桦 | 10,427 / 11,144 / 12,023 | 0 |
| 赤杨 | 10,673 / 12,495 / 10,726 | 0 |
| 枫树 | 9,942 / 9,879 / 9,922 | 0 |
| 柳树 | 11,915 / 11,874 / 11,852 | 0 |

白桦下一级保留 1,006 / 1,082 / 1,170 片完整叶，配合小枝组。树冠个体差异来自旋转、比例、冠形和颜色。单叶仍按摄影透明度裁边，远景、低画质、针叶树仍使用部分枝束。镜岚延长了阔叶细枝的保留范围，榕树第二档保留 5,824 片独立叶。朴树、榕树与其他枝叶的正反面分别按曲面和叶片平面调整法线。

## 两类遮挡单独验证

- **直射光。** 原有 8192 图集和随风变形保持启用。叶片在方向光投影时依据倾角和级联采样间距微调深度，常规强度下上限 12 毫米。可见几何和运动矢量不做这项偏移。布吕梅尔林间晴空将太阳角直径收敛到零，原先约 0.018° 的残余软阴影在部分叶面形成了阶梯纹。水边和云层保留过渡。步行常规视角的第三级边界仍为 53 米，窄视角平滑延至 75 米，地形总覆盖距离不变。引擎接收面偏移的实现可参阅 [Godot Forward+ 方向光代码](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl)。
- **间接光。** 离线按真实叶缘裁切，从球面多个方向记录最前两层分离的遮挡，估算上方天空、下方反射、近距接触和叠叶。布吕梅尔 42 个原型各 96 向，镜岚 48 个原型各 64 向。前者按顶点存四个通道，后者共用单通道表。不同树木间的实时投影仍由方向光计算。间接光采样基于原型静姿，不随每次阵风重算，也不包含旁边别的树。

[单树实验](叶簇透光实机对照.html#overlap) 提取铁路旁坐标 (2207.117, 9.375337) 的白桦，保留原始变换和当地天气，隐藏其余物体并冻结风场。两侧仅切换太阳投影。左上同一叶片在像素 (652, 183) 的 JPEG 绿色通道从 110 变为 51，旁边 (652, 136) 从 101 变为 100。变化局限于局部，数值用于定位该组截图，不能当作线性照度。天光组只切换静态间接光修正。

6、16、32、60 米均指镜头到取景中心的距离。焦距随距离改变，视场角分别约 44.42°、17.41°、8.76°、4.68°，以便读出同一片树冠。实际步行远景见[铁轨对岸](叶簇透光实机对照.html#across)。60 米的局部阴影仍比近处软。薄叶交叉时仍可能有锯齿或细枝短暂丢失。

## 本机开销与复测

Godot 4.8 Forward+，RTX 5070 Ti Laptop GPU，1920 × 1080，固定 60 Hz 仿真。以下为单次路线的 GPU 帧耗时中位数，布吕梅尔每机位取 40 帧，镜岚 31 帧，包含完整场景。着色器预热和负载会影响结果，数值不代表稳定帧率。

| 机位 | 之前 | 更新后 |
| --- | ---: | ---: |
| 铁路白桦 wood | 9.69 ms | 12.72 ms |
| 迎光枝梢 sunward | 7.96 ms | 11.15 ms |
| 隔轨树冠 across | 7.07 ms | 9.15 ms |
| 镜岚树冠 inner | 8.92 ms | 8.70 ms |
| 镜岚林地 grove | 17.50 ms | 21.74 ms |

风动片段按每秒 60 次仿真裁取原图 960 × 672 区域，共 120 帧。单树运动矢量读回有非零位移，不能据此保证无闪烁。布吕梅尔渲染结束后仍打印原有的 `OpVectorExtractDynamic is not supported yet` 诊断，实机图和测试均已输出。

在项目根目录下使用 Godot 控制台可执行文件作为 `godot`。重新生成遮挡只在树木几何、叶片 UV 或遮罩变化时需要。导出阶段使用有图形设备的窗口以读取原始蒙版。离线程序不随游戏启动。

```sh
g++ -std=c++17 -O3 -fopenmp -static tools/bake_leaf_visibility.cpp -o qa/bake_leaf_visibility.exe
godot --path game -s res://tests/bake_leaf_light.gd -- export
qa/bake_leaf_visibility.exe qa/leaf_bake 96
godot --path game --headless -s res://tests/bake_leaf_light.gd -- pack
godot --path game -s res://worlds/jing/trees/bake_crown_light.gd -- export
qa/bake_leaf_visibility.exe qa/jing_leaf 64
godot --path game --headless -s res://worlds/jing/trees/bake_crown_light.gd -- pack
godot --path game --headless -s res://worlds/jing/trees/bake_crown_light.gd -- verify
godot --path game --headless -s res://tests/reach_canopy.gd
godot --path game --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 -s res://tests/reach_layers.gd -- wind
godot --path game --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 -s res://tests/reach_brumere.gd
godot --path game --windowed --resolution 1920x1080 --disable-vsync --fixed-fps 60 -s res://tests/reach_jing.gd
```
