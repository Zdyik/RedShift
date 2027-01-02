# 火焰、余烬与热空气

[打开本地实机对照](火焰与热浪实机对照.html) · [镜岚日光](qa/evidence/fire/after/day.png) · [空间站面包窑](qa/evidence/fire/after/oven.png) · [风灯](qa/evidence/fire/after/wick.png) · [爆燃](qa/evidence/fire/combat/after/burst_015.png)

对照页有 16 个地图机位、2 个使用游戏特效的战斗测试机位和 1 个遮挡测试。建议先看镜岚夜景和俯视，再看白天火盆后面的铜鼎轮廓。点“连续帧”可以慢放和逐帧拖动。点“仅看热浪”比较相同机位开关热空气层的效果。截取片段在末尾重新播放，循环接头不代表游戏内动作。

## 观察和取舍

| 参考 | 本次取用的做法 |
| --- | --- |
| NASA 的地面与微重力火焰对比说明重力环境下的浮力怎样改变火焰外形。[NASA 对照](https://www.nasa.gov/image-article/candle-flame-1g-vs-microgravity/) | 地面火焰向上卷吸，阵风偏折主要作用在上部。战斗火舌按场景局部重力方向抬升。 |
| NIST 提供野外地表火的多方向实拍和烟炱研究资料。[林地燃烧视频](https://www.nist.gov/video/360deg-video-surface-fire-during-prescribed-burn-new-jersey-pine-barrens-march-17-2019-full) · [烟炱实验视频](https://www.nist.gov/video/sound-soot) | 区分可见火焰、暗处尚热的燃料和上升的热气。连续观察时，要能看到火舌间隙和背后的环境。 |
| Naughty Dog 的制作分享讨论了火焰粒子深度与表面交互。[GDC 演讲](https://www.gdcvault.com/play/1015898/The-Tricks-Up-Our-Sleeves) | 命中火焰贴住受击点。炉火按摄像机到柴堆、炉圈或栅栏的实际深度终止积分。 |
| Epic 展示了火焰和烟气体积模拟的缓存回放。[Unreal Fest 2023 视频](https://www.youtube.com/watch?v=Z3n4vSrwo44) | 将三维速度场的计算移到离线步骤，实机保留可变视角、风偏、遮挡和发光。这里用紧密排列的单通道体纹理。 |
| NVIDIA 讲解半拉格朗日平流、压力投影、火焰渲染和环境照明。[GPU Gems 3 第 30 章](https://developer.nvidia.com/gpugems/gpugems3/part-v-physics-simulation/chapter-30-real-time-simulation-and-rendering-3d-fluids) | 用浮力和局部扰动塑造燃料场。火焰明暗、颜色和附近照明共同响应有效燃烧量。 |
| 可查阅的实现包括沿视线采样体积的 [THREE.Fire](https://github.com/mattatz/THREE.Fire)、三维气体模拟示例 [RealFireThreeJS](https://github.com/SamG-Coder/RealFireThreeJS) 和 [Unity VFX Graph 示例](https://github.com/Unity-Technologies/VisualEffectGraph-Samples)。 | 比较固定火源、粒子、体积的适用范围。项目内代码与燃料缓存自行制作，没有引入这些项目的运行依赖、视频帧或游戏资产。 |

## 在游戏中的落点

- 镜岚移除了 11 个固定火锥和整片常亮底面。炉内采用掉灰的劈柴、不规则炭块、余烬和氧化金属。火星使用一批 32 个实例，随寿命逐渐衰减，户外火体和火星读取地图风场。
- 空间站面包窑采用四段劈柴和单独的炉内热区。炭烤摊由三段炭床加热空气，局部油脂偶发蹿火。烤架和面包窑共 405 块分批合入原来不透明网格的炭。封闭电热设备维持原状。
- 布吕梅尔风灯沿视线分层计算灯芯和蓝焰，台面受光与灯焰相互呼应。煤炉和机车灰箱采用双层视差近似。近看检查炉丝和护网，远看保留低频亮度变化。
- 战斗中的金属命中、爆燃、余热印记、热冲击波和火星各自冷却。保留原有判定与对象池。测试场便于在相同时间、镜头和表面复现单次命中与爆炸。

## 实现与成本

[离线烘焙器](tools/fire/bake.cpp) 在 64 × 80 × 64 网格上模拟 11 处强弱不同的供气点。每个子步沿速度场回溯，加入浮力、补气和扰动，进行 12 次压力迭代。预热 120 步，每 3 步取样，额外模拟 12 帧平滑首尾。打包后共 64 帧，单通道 R8，256 × 320 × 256，磁盘约 2.22 MiB，显存裸数据 20 MiB，炉火共用一份。

[火体](game/shaders/hearth_fire.gdshader) 根据视角与不透明深度求出有效光程，每条穿过火体的视线使用 6 到 70 步。对相邻时间切片做竖直平流补偿，限制采样到单个时间块内。对沿光线的薄反应层按线段积分，减少镜头移动时因亮层漏采造成的断线。不同炉火有独立相位、速度和局部扰动。

[火光](game/scripts/hearth_fire.gd) 使用缓存每帧的相对发光权重，叠加较小高频变化，调节灯色、位置和能量。温度采用相对热度与视觉映射，没有标定真实开尔文温度。热气扰动只读取屏幕内可见的不透明背景，透明层之间的多重折射不在本次范围内。引擎的屏幕读取顺序可见 [Godot 屏幕纹理说明](https://docs.godotengine.org/en/4.8/tutorials/shaders/screen-reading_shaders.html)。

## 验证

Godot 4.8 stable，Forward+，RTX 5070 Ti Laptop，1280 × 720。环境按每秒 30 帧推进，每个动态片段取连续 48 帧。战斗按每秒 60 帧推进，每段 60 帧。静帧保留原尺寸，网页回放使用 WebP 图集，环境为局部裁切，战斗为全幅缩小。风灯连续帧只展示新版灯芯，旧版录制中心落在篮筐上，前后对照请看原图。

| 验证项 | 结果 |
| --- | --- |
| 固定条纹和前景遮挡板 | 单独开启热气后，红通道差值超过 0.024 的像素有 8,906 个。推进 0.11 秒有 13,061 个像素变化。前景挡板中心检测带与热区外侧检测带均为 0。 |
| 火光连续性 | 按 60 Hz 跑 1,200 步，火盆灯能量约 1.49 至 3.16，单步最大变化 0.203 以内。 |
| 引擎回归 | 环境光学 187 项、空气系统 219 项、战斗与军械 130 项通过。镜岚圣地、空间站挂点与布吕梅尔火源专项通过。布吕梅尔退出时仍有原版也会打印的 OpVectorExtractDynamic 提示。 |
| 固定机位整帧 GPU 时间 | 镜岚近景 10.50 → 9.22 ms，俯视 5.97 → 6.60 ms，面包窑 7.87 → 8.09 ms，窑内侧视 7.34 → 8.15 ms，风灯 9.85 → 9.76 ms。取各轮末 20 帧排序后的第 11 帧，仅代表本机单轮整帧读数，不能分离火焰开销。 |

实景热浪对照仍含环境、时序重建和阴影噪声，因此使用独立条纹场验证遮挡。尚未覆盖多枚爆炸同时出现的压力场景、低显存设备或所有天气组合。长时间观察可能辨认出基础火形的循环。

## 复现

游戏直接读取 [hearth.res](game/assets/fire/hearth.res)。平时不需要重新烘焙。在项目根目录运行以下命令可重新生成缓存。打包时需要图形设备。

```powershell
g++ -O3 -ffast-math -std=c++17 -fopenmp tools/fire/bake.cpp -o qa/fire_bake.exe
./qa/fire_bake.exe
godot --path game --audio-driver Dummy -s res://tests/bake_fire.gd
```

以下命令复拍新版。旧版在改动前采集，保存在本地 qa/evidence/fire/before 及 combat/before。对照页依赖同目录下的 qa/evidence/fire，请一并保留。重新打包网页连续帧需保留两版的原始序列。

```powershell
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 -s res://tests/hearth_check.gd -- save after
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 -s res://tests/fire_jing.gd -- photo quality=high after motion heatcheck
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 -s res://tests/fire_station.gd -- test=light ch=1 q=2 docked=1 manual_dialog=1 after motion heatcheck
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 -s res://tests/fire_rail.gd -- after motion
godot --path game --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 -s res://tests/arsenal_fire_review.gd -- after sequence
godot --path game --headless -s res://tests/fire_clips.gd
```
