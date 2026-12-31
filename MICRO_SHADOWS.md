# 直射光下的微阴影

[木板上的网影](直射光微阴影对照.html#net_deck)　·　[藤条交叠](直射光微阴影对照.html#basket_close)　·　[林下连续帧](直射光微阴影对照.html#clip_loam)　·　[毫米标尺](直射光微阴影对照.html#rack)　·　[时序对照](直射光微阴影对照.html#mask)

打开页面后按 **A / D** 换机位，按 **Z** 看原始像素。连续帧支持暂停、左右方向键逐帧、半速和四分之一速。测试板要以原像素查看，网页缩放会产生额外的摩尔纹。三段连续帧各有 90 张，取自 1920 × 1080 实机画面中 960 × 540 的固定区域，按每秒 60 帧的仿真步长取样。回放速度与运行时帧率无关。左右对照中的风、云、玩家以外的角色可能不同。

## 直射光与物体

原先镜岚主场景的第一级联延伸到约 11.7 米，日照角直径为 0.51°。细绳和树叶同时受较大采样间距和半影影响。现在沿用 8192 阴影图集，把单方向光的四级覆盖范围分配给近手物件、身边的树、街巷和远景。步行时分界约为 2.25、10.6、53 和 344 米。升空时，前三段按相机离地高度拓宽。镜岚日间和落日使用零角直径、较小的深度偏移与窄范围 PCF，保留级联交叠。雾天、夜间与室内面光源仍有半影。

- 镜岚的竹帘、帘边、菱形绳网、藤篮经纬条改为有空隙的几何。藤篮内的鱼与篮底仍会挡住光线。轻量版保留简化造型。
- 近处草叶用可见几何投射，穗、花、芦苇、附生叶恢复近景投影。远处枝束按图集实测覆盖率修正不同纹理层级的裁切阈值。主相机与灯光相机共享裁切距离和顶点形变。
- 布鲁梅尔依据云量在柔光与硬光间变化。维斯珀保留蓝调月光。两地的花床、地被与树叶调整投影和风动，配电箱、锅炉使用实际通风孔。空间站高画质露台和外部日光、金属围网、百叶、栏杆也纳入处理。驾驶席仍使用单张正交阴影，空间站保留原有 TAA 和反射合成。
- 普通场景测试包含模型和光源的同时变化。下述标尺隔离了遮挡物几何，另做了光斑响应开关对照。

## 两类运动

**叶片本身**由顶点着色器中的时间函数驱动。Godot 4.8 Forward+ 使用上帧时间、变换和 MultiMesh 的上帧偏移重新执行顶点程序，再扣除投影抖动，输出前后帧的 UV 位移。[渲染器顶点路径](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl#L736-L749)　[速度写入](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl#L2919-L2926)

**掠过墙面和地面的影子**只改变受光，接收面本身的几何速度仍然有效。高画质的三个星球在不透明 Forward+ 主视口使用 [Godot 原生分辨率 FSR2](https://docs.godotengine.org/en/4.8/classes/class_viewport.html#enum-viewport-scaling3dmode)，渲染比例 1.0，关闭重复的 TAA 与 FXAA。没有集成 DLSS 或虚幻 TSR。

实际变化由两次 GPU 计算处理。在透明物体完成后，先保存当前帧对数亮度和反向深度，随后按相机矩阵或有效的动态物体速度回查上帧。根据邻域亮度变化、边缘和深度一致性，在变化明显的地方降低历史依赖。保留既有透明反应值，不改 RGB，也不将叶子的速度写给地面。快速转镜、深度断层、远景、切镜或浮动原点跳变时减弱或跳过响应，交给原生重建。亮度变化也可能来自高光或移动照明，因此这是一种近似。双缓冲 RG16F 在 1080p 下约占 15.8 MiB，不含 FSR2 自身开销。

这个实现依赖 Godot 4.8 把内部 HDR 的 alpha 通道送入 FSR2。升级引擎时须复查[通道映射](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/storage_rd/render_scene_buffers_rd.h#L243-L250)和[合成顺序](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp#L2295-L2325)。实际游戏没有速度缓冲读回，数值由测试脚本单独采集。

## 定量结果

Godot 4.8 正式版，Vulkan Forward+，GeForce RTX 5070 Ti Laptop，1920 × 1080。相机距接收面 1.65 米，标尺处每毫米对应一个显示像素。细条和间隙等宽，离墙 27 厘米。下排只通过顶点程序沿横向正弦摆动，振幅 27 毫米。预热 24 帧后采集连续 36 帧。速度缓冲抽样时，移动细条最大位移 1.537 像素，固定墙面为零。另以每帧横移 0.375 像素复核静态条影。

| 宽度 | 旧版静态幅值 | 本轮静态幅值 | 关闭光斑响应时的运动误差 | 开启后的运动误差 | 横移误差 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 mm | 0.02 | 0.37 | 无可靠相位 | 无可靠相位 | 无可靠相位 |
| 2 mm | 2.93 | 51.37 | 0.869 px | 0.131 px | 0.066 px |
| 3 mm | 1.11 | 82.33 | 1.184 px | 0.213 px | 0.038 px |
| 4 mm | 16.42 | 93.85 | 1.300 px | 0.252 px | 0.048 px |
| 6 mm | 43.41 | 100.65 | 0.902 px | 0.281 px | 0.056 px |
| 10 mm | 81.73 | 104.15 | 0.358 px | 0.287 px | 0.054 px |

静态幅值是 8 位灰阶取样在正确条纹频率上的基波幅值。幅值越大，原本的明暗间隔越清楚。按错误周期重复的假条纹不会计为有效细节。运动误差取同帧相对于关闭时序滤波的直接渲染参照的基波相位差，折算成像素均方根。它只能衡量条影位置，不代表完整画面的所有拖尾。2 至 10 毫米组静止时的平均时间标准差为 0.24 至 0.77 灰阶，仍有少量波动。1 毫米条影恰好触及采样极限，仍能看到断线、错误周期和闪动，不能承诺任意距离、角度和速度下的毫米精度。

## 复现与保留

```powershell
$common = @('--path','game','--windowed','--resolution','1920x1080','--disable-vsync','--fixed-fps','60','--audio-driver','Dummy')
foreach ($variant in 'baseline','maskoff','instant','pan','active') {
    godot @common -s res://tests/micro_rack.gd -- $variant
}
node tools/micro_shadows.cjs
godot @common -s res://tests/micro_survey.gd
godot @common -s res://tests/micro_survey.gd -- motion pick net_deck loam sun_street
godot @common -s res://tests/micro_vesper.gd
godot @common -s res://tests/planet_optics.gd
godot --path game --windowed --resolution 1600x960 --fixed-fps 60 --disable-vsync -s res://tests/brumere_forest_review.gd -- micro
godot --path game --windowed --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/ch01_light.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=micro only=hangar,park,walk,street
godot --path game --windowed --resolution 1600x900 --fixed-fps 60 --disable-vsync -s res://tests/ch01_gpu.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
```

- [微阴影配置](game/scripts/micro_sun.gd) · [历史响应](game/scripts/micro_response.gd) · [计算着色器](game/shaders/compute/micro_response.glsl) · [标尺脚本](game/tests/micro_rack.gd) · [测量脚本](tools/micro_shadows.cjs) · [测量数据](qa/evidence/micro/metrics.json)
- 本地页面依赖 Git 忽略的 `qa/evidence/micro/` 和 `qa/evidence/lighting/micro_*.jpg`。标尺可重新生成旧光照，街巷与林地的旧画面保留本轮改动前的现场截图。仅用新版无法还原旧道具几何。
- 空间站测试等待落地后再切到机库相机。其他复测中修复了收银台小票的类型推导、轨道道砟的跨着色阶段取值和座椅切线生成。布鲁梅尔的两段林地测试都能正常返回。结束时仍有既往日志中也出现过的 `OpVectorExtractDynamic is not supported yet` 提示，尚未定位来源。
