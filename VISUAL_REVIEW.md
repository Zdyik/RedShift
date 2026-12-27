# REDSHIFT 第一章画面优化与验收

以正常游玩时的镜头为准。保留玩家设置、走动路线、可进入建筑和 HUD。场景沿用现有美术资源与原创广告图集，并引入下文列出的开源工具和 CC0 扫描素材。

## 第十六轮 · 空间站外环、街区与飞船外壳

[29 组同机位实拍](qa/evidence/skins/index.html) · [对照图](qa/evidence/skins/compare.jpg) · [21 秒飞行镜头](qa/evidence/skins/flypast.mp4) · [6 张原图与完整提示词](game/assets/exterior/SOURCES.md)

### 观察位置

- 从轨道向 03 接近，依次看外环工作间、设备架、散热片、船坞引导灯和锁口两侧。近看橙色箍带下的接触暗部，转向后能看到百叶的厚度。
- 开场从侧舷转到翼根，比较受光与背光面的涂层。先看熄火的喷口，再点火检查瓣片和箍环能否从尾焰中分辨出来。
- 在空间站沿街看门槛、窗檐和高处玻璃，越过上沿看楼顶的机房、水塔、检修桥和管线。机库内部留作照明与净空对照。

### 实现

1. 沿用镜岚近景的分尺度处理思路。远景靠结构分区和材质明暗，近景叠加板片压边、粗糙度与法线响应。真空外壳以涂层剥落、接缝沉积和热变色为主，站内矿物墙板则保留颗粒和局部污迹。生成图作为表色素材，搭配原有金属扫描法线和粗糙度。六张图均不含文字，使用 BPTC 压缩和多级渐远纹理。
2. 船坞曲面沿中段弧长展开，设备支座直接贴合放样网格。根据扣件位置与实际米制宽高生成一张 256 × 64 的浮点查找表，供材质估算缝隙遮蔽。切换不同检修盖、板材裁片和朝向，避免完整纹样连续出现。仅外部实例启用大型结构，市内同名材质保持原尺度。
3. 外环采用分层玻璃、窗后工位、遮挡与原有交通灯。保留左右红绿通行提示和导航编号。机身新增舷窗压条、散热格栅、检修盖和六组可见的喷口瓣片，每组 20 片。发动机使用专门的热蚀材质。新增构件按距离裁剪并复用网格。
4. 沿街外立面使用石材、合金和局部工位素材。设置挑檐与斜撑、门框和防踢板、检修百叶及塔楼夹具。将重复立柱压条由封闭盒子改为两张折面。屋顶按设备落位加隔振垫、回收机组、排水边和检修带。

### 验证范围

- Godot 4.8 Forward+，RTX 5070 Ti Laptop，画质 2。外环与机库使用 1600 × 900，街区与飞船使用 1600 × 960。对照页给出每个机位的 GPU 时间和绘制调用。飞船基线的站内植物脚本曾报空引用，7 个机位均有完整输出。同期有其他地图、字体和材质工作，不能由这些短测推算整段游玩的帧率变化。
- 复测入口为 `game/tests/ch01_orbital_skin.gd`、`ch01_hull_skin.gd` 和 `ch01_facade_skin.gd`，将文件头命令示例中的 `tag` 设为 `after`。移动镜头由 `ch01_orbital_flypast.gd` 固定步长逐帧保存，编码为无声 H.264。本轮测试按单调试窗口依次执行。
- 人物、飞行操控和船坞入口的碰撞范围保持原样。新增屋顶设备配置了对应的碰撞体。窗后工位只提供视觉纵深，无法作为可进入房间。接触遮蔽为局部估算，不模拟逐光源投影。

## 第十五轮 · 跟随光束、脚步和车辆载荷的实时反馈

[分阶段实拍与滑动比较](qa/evidence/live/index.html) · [同机位预览](qa/evidence/live/compare.jpg) · [室内](qa/evidence/live/room.log) · [轮胎](qa/evidence/live/tires.log) · [湿土](qa/evidence/live/jing.log) · [雨街](qa/evidence/live/vesper_after.log)

### 在游戏里检查

- **第一章阅读室**。空手收起武器，从茶几右边靠近沙发，停下，朝目标坐垫按 J。再按一次、移动或跳起离座。复用已有坐姿，站立碰撞体留在原地，镜头和外观向座面过渡。左、右两种受力形状与原扫描坐面共用一套网格和材质，搭毯按同一曲面下陷。中心最大下陷约 74 毫米。加载快、卸载慢，使用临界阻尼弹簧的解析步进。
- **第一章卧室**。跳到被面，观察脚边褶皱、绿色搭毯和卸重回弹。接触由角色是否着地决定，脚踝位置决定两个着力点，落地前的下降速度提供冲击。碰撞体保持稳定，形变仅影响显示。检查图片为了看清受力区域，部分帧隐藏人物，保留真实移动和碰撞。
- **第一章手电**。高画质下靠近桌面，再把光束移向远处。手电开启时使用五条碰撞射线，按命中点、距离、法线与大类材质估计漫反射。复用五个不投影、不产生高光的短程灯，跨越轮廓时丢弃旧位置。近距调光利用同一组命中点，靠近时快、移远时慢。实拍中近处输出从 6 降至约 3.03，关闭后恢复原设置。强度由游戏代码自动调节，测试中额外更换色温来确认更新速度。
- **第一章房间反色**。125 毫秒定时器继续筛选近处房间，近处的灯位、色温和能量每帧检查，输入不变时复用上次结果。手电对同室物件的遮挡复查每间最多八条射线。高画质最多六件物品参与反色，支撑面高度接近、相距不足 80 厘米的物件再交换一次漫反射能量。只读第一遍结果，避免逐帧累加亮度。光线检测依赖简化碰撞形状，二次交换没有逐像素可见性，薄隔板可能漏光。关闭高档光照或使用 nogi 时不启用这组附加灯。
- **地面车辆**。四轮独立载荷由速度变化、实际转向、刹车输入和落地状态决定。外观有转向、制动俯仰和弯道侧倾。一个跟拍机位的右前轮静止压缩 25.0 毫米，制动 33.6 毫米，外侧 37.1 毫米，内侧 12.7 毫米。以 12 Hz 和 120 Hz 重放相同工况，单轮最大差约 0.18 毫米。数值用于视觉响应，不改变驾驶力学。
- **镜岚**。比较步行、跑动和跳落。压力记录区分接触、抬脚和释放后的恢复阶段。近处水面接收局部波纹，泥边压实、积水回流和草叶回弹分别衰减，长时鞋印可保留 36 秒。硬地、架空地板与传送不会凭空触发落地冲击。
- **维斯珀**。雨街落脚时出现水花和波纹，湿鞋带出的痕迹约 5.2 秒消退。排水位置区分流动水层、滞留湿度和沉积。按 24 Hz 更新 8 条各 48 格的共享剖面，水多时冲刷，流速下降时沉淀。来水为程序化脉冲，重复构件共享水路。没有全城流体网格，也不将泥沙和足迹写入存档。

### 验证范围

在 Godot 4.8 Forward+、RTX 5070 Ti Laptop 上串行复测，维斯珀 1600 × 900，其他场景 1600 × 960。相邻阶段来自同一版本，切换原图可以检查同位置的变化。画廊不使用早期存在外部资源加载错误的维斯珀基线。

书页明暗用相同机位的两张实拍 JPEG，横向 901 至 1139，纵向 636 至 743，每两个像素采一次，共 6,480 个采样。按 0.2126 R + 0.7152 G + 0.0722 B 计算显示亮度，阈值为 245/255。终版在固定功率下近白占比约 71.6%，开启近距调光后约 6.7%。这是近白占比，不能直接解释为传感器曝光或全画面性能。

[交互测试](game/tests/ch01_live_feedback.gd)使用实际 J 键、跳跃和灯具，在固定的旁观机位拍摄。[载荷测试](game/tests/ch01_tyre_motion.gd)控制车辆轨迹和轮轴相位。[镜岚测试](game/tests/jing_impact.gd)从实际落地切换到受控的抬脚与恢复时间。[雨街测试](game/tests/vesper_runoff.gd)输入真实行走操作，核对水滴与足印的不同寿命。上一轮的[拾取与水圈](qa/evidence/live/legacy.log)、[背包](qa/evidence/live/pickup.log)、[四车型](qa/evidence/live/wheels.log)及[软土边界](qa/evidence/live/pressure.log)也分别复查。

镜岚当前三个机位从静止到落地的 GPU 帧时差分别为 +0.03、+0.11 和 +0.04 毫秒，积水抬脚峰值样本为 6.14 毫秒，较静止高 0.54 毫秒。15 步交叉踩踏从 6.51 到 6.97 毫秒。维斯珀的高画质水滴使用一个批次和 80 个三角形，脚下已有的深色接触影会挡住一部分湿印。这些是指定机位整帧数据，不能据此推断所有区域的平均帧率。

```text
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_live_feedback.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_tyre_motion.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_impact.gd
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_runoff.gd -- review tag=after
```

## 第十四轮 · 动态反色、受力形变与使用痕迹

[26 组滑动对照与 9 张交互实拍](qa/evidence/response/index.html) · [并排预览](qa/evidence/response/compare.jpg) · [交互检查](qa/evidence/response/interaction.log) · [背包与拾取](qa/evidence/response/pickup.log)

### 已完成的三项

1. **动态间接光**。顶灯下的杯子、书、餐盘等可移动物件，在本房间的墙面、桌面和陈设上产生一跳漫反射。按网格颜色、非金属比例、包围盒、灯光锥角、距离和接收面法线估算贡献。支撑面以下截断，避免物件穿过桌板照亮地板。高画质每间近景房间最多选六件，约每 125 毫秒复查，取放物件后下一帧更新。保留原有静态光场和屏幕空间细节。借鉴 [GPU Gems 2 的有限面积近似](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-14-dynamic-ambient-occlusion-and)。没有计算任意几何之间的完整可见性，也不包含多次反弹。
   - 在画外保留杯子，锁定机位与直射照明，单独关闭这只杯子的反射。桌面取样区平均亮度差约 0.80 级（0–255），变化轻微。另测转身、灯具移动、换色、断电和拾取。修复固定镜头下灯具数据滞留。只为有状态的房间按需复制材质参数，纹理和着色器共享。早期全局实例参数方案会超出 Godot 缓冲容量，已移除。
2. **接触形变**。阅读室沙发保留原扫描材质，只细分坐面附近的三角形。靠枕与搭毯跟随坐面，椅背、框架和扶手保持原形。枕套用连续包边取代突出的方块。卧室左右枕位独立，床单顶点下陷最多约 26 毫米。拾取时遮蔽先消失，约 1.24 秒后床单恢复，放回时约 0.19 秒压下。原床体碰撞盒保留，拾取瞄准枕面，放回床头时对齐实际承托高度。沙发反映靠枕与长期承重，没有加入人物坐姿或布料解算。
   - 第一章四款地面车型的近景车轮按前后轴负载压低胎冠、鼓起胎肩。制动、离地和重新着地会改变形状，胎纹随轮子转，接触斑跟随支撑面。参考 [Project Chrono 的轮胎与地面接触模型](https://api.projectchrono.org/development/classchrono_1_1vehicle_1_1_ch_tire.html) 分开处理接触与轮胎响应。这里只模拟外观，驾驶物理保持原样。
3. **材质留下的痕迹**。阅读室茶杯取走后，直径约 108 毫米的水圈逐渐失去湿润高光，42 秒后留下一圈浅色沉积，同章房间卸载再进入仍按经过时间恢复。餐椅和弯脚椅在实际落脚点附近留下绒毛倒伏和磨痕。维斯珀的锚栓、抱箍和柜脚处，残留沿路缘、孔隙和砖缝断续分布，受现有水膜和遮蔽影响。参考 [Flow and Changes in Appearance](https://graphics.stanford.edu/papers/flow/) 对水流、载污和沉积的区分。椅脚与街区旧痕由模型位置和材质决定，不会逐年累积。
   - 镜岚按角色落地和行走距离交替记录左右脚。地面、近草、散落物共享压力。近场保存最近 64 个落点，每格最多检索四个候选，36 秒内恢复。三组机位在 28 秒时，取样区差异约为初始的 31%–39%。已测跨地块、重复踩踏、硬铺地、架空地板、离地、传送、容量回收和复位。脚印为视觉效果，不改地形碰撞，不写存档。

### 实测与复核方法

Godot 4.8 Forward+，RTX 5070 Ti Laptop，串行运行。每机位 GPU 中位样本再按各机位等权平均。第一章与镜岚分辨率 1600 × 960，分别采样 40 帧和 31 帧。维斯珀 1600 × 900，采样 20 帧。镜岚为同版踩踏前后，其余为改版前后。维斯珀记录主视口可见绘制次数，其他组记录整帧。固定机位测量受负载和其他同期场景改动影响。

| 场景 | 机位 | GPU 毫秒 | 平均绘制次数 | 测试脚本 |
| --- | ---: | ---: | ---: | --- |
| 第一章室内 | 12 | 7.92 → 7.98 | 1018 → 1020 | [室内](game/tests/ch01_response.gd) |
| 第一章车辆 | 4 | 5.66 → 5.59 | 900 → 900 | [轮胎](game/tests/ch01_tires.gd) |
| 镜岚 | 3 | 5.39 → 5.70 | 463 → 463 | [脚印](game/tests/jing_pressure.gd) |
| 维斯珀 | 7 | 5.45 → 5.53 | 178 → 178 | [锈迹](game/tests/vesper_weathering.gd) |

车辆[首轮](qa/evidence/response/tires_after.log)均值 7.76 毫秒，其中厢式车 10.78 毫秒。[同参数复测](qa/evidence/response/tires_repeat.log)厢式车 5.27 毫秒，改前 5.35 毫秒。两轮的四款车型共 16 项载荷断言均通过。表格取最终复测，无法从这些结果单独推断轮胎着色器的耗时。

在仓库根目录用 Godot 4.8 依次运行，各命令结束后再启动下一条。[交互测试](game/tests/ch01_room_pressure.gd)通过真实拾取与放回触发状态，干燥尾帧会快进水圈计时器。对照图和日志存放在本机的 `qa/evidence/response/`。

```text
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_room_pressure.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_response.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_tires.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
godot --path game --resolution 1600x960 --fixed-fps 60 --script res://tests/jing_pressure.gd
godot --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_weathering.gd -- review tag=after
godot --path game --headless --script res://tests/ch01_task_lighting.gd
godot --path game --headless --script res://tests/vesper_contacts.gd
```

## 第十三轮 · 模型接触、承托与邻面光色

[31 组实机滑动对照](qa/evidence/joints/index.html) · [并排预览](qa/evidence/joints/compare.jpg) · [显卡拾取检查](qa/evidence/joints/pickup.log) · [物件底面检查](qa/evidence/joints/profiles_gpu.log)

### 从实物接触处判断问题

先沿着物体重量传递的方向寻找支点，再看接缝。悬挑处可以留空，脚垫、托板或柱座必须能够承托上方部件。物件几何正确后，再分别检查以下四项。

1. **直射光的半影**。以面光源照亮物体，在平行平面近似下，半影宽度约为光源宽度乘以遮挡物到接收面的距离，再除以光源到遮挡物的距离。贴紧处投影收窄，抬起的桌板下出现较宽的明暗过渡。灯位决定偏移。参见 [Fernando 的 PCSS](https://developer.download.nvidia.com/shaderlibrary/docs/shadow_PCSS.pdf)。
2. **环境遮蔽**。凹角看得到的入射方向更少，影响取决于遮挡方向、距离和表面法线。两面之间夹角很大或有空隙时，暗带随之减弱。参见 [GPU Gems 2 第 14 章](https://developer.nvidia.com/gpugems/gpugems2/part-ii-shading-lighting-and-shadows/chapter-14-dynamic-ambient-occlusion-and)。
3. **邻面反色**。浅色石材与暗色橡胶返回的光量不同。暖木、彩釉和偏冷的环境光都可能影响暗部色相。光源光谱、反射率和几何共同决定结果，阴影没有固定颜色。[Cornell Box](https://bowers.cornell.edu/cornell-box)用实物的材质、几何、灯光测量与相机照片检验光照模拟。[Activision 的近场间接遮蔽研究](https://www.activision.com/cdn/research/PracticalRealtimeStrategiesTRfinal.pdf)讨论了利用反照率近似多次反射。
4. **材料交界**。桌布被压实，石阶的积尘留在清扫不到的凹角，室外水线还受排水和表面湿度影响。每种接头单独判断。可拾取物移开后，临时遮蔽应立即消失，已有的杯印与磨损才留在原位。

### 游戏与开源技术

- [Bend Studio 的《往日不再》](https://www.bendstudio.com/blog/inside-bend-screen-space-shadows/)用屏幕空间遮挡补充阳光阴影图难以保留的细部。项目沿用自己的短射线流程，减小近端偏差，对深度差过大的点逐渐降低权重。
- [《神秘海域 4》技术美术分享](https://www.advances.realtimerendering.com/other/2016/naughty_dog/NaughtyDog_TechArt_Final.pdf#page=37)和[《使命召唤 WWII》材质演讲](https://www.activision.com/cdn/research/MaterialAdvancesInWWII.pdf#page=58)展示了材质微遮蔽如何影响直接光。本轮在杯身和书板的实际低边衰减部分漫反射与环境光，避免给整个物体统一压暗。
- [XeGTAO](https://github.com/GameTechDev/XeGTAO) 说明了单层深度在薄物体与遮挡边缘的局限。借鉴其近场距离衰减和边界控制思路，以 Godot 计算着色器独立实现。沿用项目已有的 Poly Haven CC0 [松根](https://polyhaven.com/a/pine_roots)、[针叶林地](https://polyhaven.com/a/forrest_ground_03)、[落叶](https://polyhaven.com/a/forest_leaves_02)和[苔石](https://polyhaven.com/a/rock_moss_set_01)扫描。没有导入第三方游戏资产或额外运行时插件。

### 接入与验收

| 范围 | 已完成的处理 | 复查位置 |
| --- | --- | --- |
| 第一章高画质 | [邻面采样](game/shaders/compute/contact_near.glsl)从不透明场景的颜色与深度估算八个方向、三个尺度的可见性，按世界距离约 6 厘米和屏幕半径 32 像素双重限制。5 至 10 米渐隐。先写独立的 RGBA8 缓冲，再与[原有接触阴影](game/shaders/compute/contact_shadows.glsl)合成。1600 × 960 时该缓冲每视图约 5.86 MiB。 | 书脊、亮色桌面、瓷砖墙角 |
| 可拾取物 | [模型建立时](game/scripts/cargo_models.gd)读取底部 2.6 毫米轮廓与 14 毫米带内的平均颜色，保留 39 类手工底面，另为 51 类推算底面。套房按顶灯位置、物体朝向和高度调整局部柔影。平放书用背板作为底面。 | 茶杯、罐头、书籍、盘子 |
| 固定家具 | [公共支撑面计算](game/shaders/contact_receiver.gdshaderinc)将阴影校正到实际支撑面，台面外、地毯落差以外及过远处衰减。区分接触窄带与悬挑柔影，提高毫米级细杆精度。补足桌座垫、螺钉、踢脚线、书架底边与杯碟之间的接触。 | 酒吧桌脚、笔筒、托盘、扶手椅 |
| 镜岚 | 补足门槛和桥墩承托，修正长排水槽黑边，落叶、湿痕、台阶积尘与系船桩跟随实物边缘。 | 门槛、桥墩、系船桩 |
| 维斯珀 | 调整长椅横档、钢支架、橡胶垫和锚栓，重做电柜安装底座、炉盘和杯脚附近的遮蔽与反射。 | 长椅、汤锅、工作台 |
| 布雾星 | 松根按坡面贴合，清理扫描土片。岩脚、树根和土壤共用接触信息。细草与铁路小件按近景范围裁剪。 | 松根、页岩、碎石、倒木 |

### 性能和边界

| 地点 | 机位 | GPU 改前 → 改后 | 绘制次数改前 → 改后 |
| --- | ---: | ---: | ---: |
| 第一章室内 | 14 | 6.89 → 7.29 ms | 761 → 761 |
| 布雾星 | 6 | 7.21 → 7.17 ms | 757 → 757 |
| 镜岚 | 6 | 5.78 → 5.71 ms | 1730 → 1726 |
| 维斯珀 | 5 | 5.28 → 5.40 ms | 418 → 420 |

测试用 Godot 4.8 Forward+ 和 RTX 5070 Ti Laptop。固定机位分别取预热后的 GPU 中位样本，再在场景内做等权平均。第一章与布雾星各取 40 帧，镜岚 31 帧，维斯珀 20 帧。维斯珀为 1600 × 900，统计主视口可见绘制次数，其余为 1600 × 960，统计整帧绘制。同期有协作者调整布雾星铁路、植被和镜岚地景与光照，耗时反映整个工作区的变化。未测完整行走帧率、其他显卡与所有昼夜条件。

- 机位脚本为 [第一章](game/tests/ch01_joints.gd)、[布雾星](game/tests/brumere_joints.gd)、[镜岚](game/tests/jing_joints.gd)、[维斯珀](game/tests/vesper_joints.gd)。复拍使用 `tag=after`。前后标签指定输出目录，旧画面需用对应的旧版场景生成。已核对全部 62 张图片可解码和对照页的切换逻辑。
- 杯底近处的 51 × 5 像素区，从 x=791、y=683 起，按 JPEG 的 0.2126R + 0.7152G + 0.0722B 统计，均值 130.4 → 116.7。同宽远端 y=894 的均值为 188.0 → 188.6。仅用于检查局部变化范围，不代表真实照度。
- [底面测试](game/tests/ch01_joint_profiles.gd)覆盖偏心支撑、悬挑、悬空、笔杆精度和压暗颜色。无窗口模式的 MultiMesh 回读恒为黑色且透明度为 1，硬件缓冲验收使用 Vulkan。实机拾取时检查遮蔽由可见变为不可见，并验证重新进入场景时已拾取物不再出现。[无窗口物品流程](qa/evidence/joints/cargo.log)、[小件目录](qa/evidence/joints/props.log)、[桌面物品](qa/evidence/joints/desk.log)与[任务照明](qa/evidence/joints/lighting.log)均通过。
- 屏幕空间方法只看得到当前画面最前层的几何，离屏、贴脸和薄物件仍有误差。邻面色来自受光颜色的有界近似，只减少部分遮蔽，不能模拟完整多次反弹。固定灯的柔影、雨棚反射、桥墩水波和岩脚湿痕也为局部近似。

## 第十二轮 · 林下光影、溪岸与远山

[29 组固定机位滑动对照](qa/evidence/nature/index.html) · [四组预览](qa/evidence/nature/compare.jpg) · [图集与生成提示词](game/assets/botanical/NATURE.md) · [扫描素材与许可](game/worlds/jing/materials/forest/SOURCES.md)

### 从参考画面提取的做法

《Road to Vostok》的[开发记录第 10 期](https://www.patreon.com/roadtovostok/posts/godot-port-10-94873896)介绍了分块合并草地、随距离淡出、单独调整远树替身的光照和着色器。本轮参考了这些做法，并查阅 [GodotGrass](https://github.com/2Retr0/GodotGrass) 的弯曲草叶、法线、根部遮蔽和成簇分布。项目沿用自己的地形、材质和实例系统。外部原图在浏览器中未能完整载入，参考来自公开开发说明及[林地](https://80.lv/articles/this-upcoming-survival-shooter-game-switches-from-unity-to-godot)和[泥路](https://blast.tv/gaming/news/the-10-most-important-things-road-to-vostok-doesnt-tell-you)的图片索引与说明。下列对照全部来自 REDSHIFT 实机。

近看时，树根处应同时出现裸土、落叶、比周围矮的草、枝干遮蔽和透光的叶尖。中景让光斑穿过有孔隙的树冠，使亮草和暗土交错。远景用坡向、沟谷植被带和大气衰减分开山体，控制远树重复轮廓。检查时建议依次看林下空地、根部、草尖、溪岸、土路和山脊，最后转到雨夜人工光。

| 区域 | 已接入的细节 | 观察重点 |
| --- | --- | --- |
| 布雾星 | 树干根颈与细枝、林下蕨类和草甸、苔岩、落叶土、林地遮蔽与远雾 | 背光树干应保留纹理。树根与草地之间有深浅过渡。 |
| 镜岚 | 树下遮蔽、两层地被、随地形三角面贴地的分块草、落叶与碎石车辙、山体沟槽和阴坡植被 | 草丛避开路面，低角度看草根与土层衔接，远山有明暗分面。 |
| 维斯珀 | 花台湿土、石子、散落叶、曲面蕨叶、树皮和近处暖灯响应 | 路灯下湿土亮暗不一。暖光采用材质近似，不增加独立光源或全局光照。 |
| 环城花园 | 分叉树根、树皮苔斑、三套透明图集、林下落叶、弯草和短草、溪石与岸边湿度 | 草、树下露土和根部阴影共享分布图。高细节草坪只在近处显示短草层，5.2 至 7.6 米渐隐。 |

新增 Poly Haven 的 [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) 与 [Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) 共六张 2K 图，包含颜色、OpenGL 法线及打包的环境遮蔽、粗糙度与金属度。复用 [Forest Leaves 02](https://polyhaven.com/a/forest_leaves_02)、苔石、蕨类与树皮等扫描。三张生成图集共十二个植物区域，开启高质量压缩、透明边缘修正和保留覆盖率的多级纹理。

### 复测结果

| 地点 | 机位 | 平均 GPU 用时改前 → 改后 | 平均绘制次数改前 → 改后 |
| --- | ---: | ---: | ---: |
| 布雾星 | 7 | 6.59 → 6.61 ms | 370 → 722 |
| 镜岚 | 7 | 5.73 → 6.11 ms | 1041 → 1049 |
| 维斯珀 | 5 | 4.80 → 5.17 ms | 453 → 456 |
| 环城花园 | 10 | 7.33 → 6.38 ms | 1151 → 1168 |

在 RTX 5070 Ti Laptop、Godot 4.8 Forward+ 下串行运行。每个机位取预热后的 GPU 中位样本，再按场景等权平均。维斯珀 1600 × 900，以主视口可见绘制次数计，其余 1600 × 960，使用整帧绘制次数。样本分别为 20 帧、镜岚 31 帧、布雾星和花园 40 帧。布雾星树木、天气和车站有同期协作变化，镜岚基线有街景材质未导入，维斯珀招牌等也有更新。数字只用于核对场景量级，不能推算单项开销或游玩帧率。布雾星绘制次数上升明显，需要关注 CPU 与流送负担。

四个截图入口在 [game/tests](game/tests/) 下，分别为 `brumere_forest_review.gd`、`jing_nature.gd`、`vesper_nature.gd`、`ch01_nature.gd`。命令参数见脚本首部，复拍用 `tag=after`，前后标签只指定输出位置，旧画面需用相应旧版场景生成。全部 58 张原图已验证可解码。镜岚 2,284 个草根抽样与地面最大垂直差小于 0.000001 米，山谷和布雾星灯光检查各零失败。第一章通行测试检查 110 处设施与 2,520 个视角，零失败。

仍需留意俯视重复树形、极近处交叉草片和少量花台的简化叶片。当前没有覆盖所有天气、昼夜、动态转头时的边缘闪烁或低端显卡表现。

## 第十一轮 · 纸张、陶釉、织物与灯箱的画面替换

[24 组实机对照、14 个补充机位和原图索引](qa/evidence/print/index.html) · [四组并排预览](qa/evidence/print/thumb_compare.jpg) · [31 张母图的提示词与拼版方法](tools/print_sources/PROMPTS.md) · [运行时图集](game/assets/ui/prints/)

本轮使用内置 imagegen 分 31 次生成 120 幅独立画面。每张母图内各自构图的画面分别计数，同一张印刷画面在不同物品或地点复用只计一次。新图仅使用英文、数字或无字画面。未更改角色、交互和任务。保留价格、条码、功能性仪表信息、路线和安全告示。

| 应用位置 | 画面数 | 处理 |
| --- | ---: | --- |
| 商品与器具 | 23 | 八款瓶贴、十三款食品、杯身金印、烘焙纸袋。相同品种的手持物和货架使用同一款包装。 |
| 阅读区 | 16 | 五张书封和配套书脊，五款额外题签，一幅月面图册嵌画。弧面题签和书堆不再连续使用相同款式。 |
| 市场摊位 | 24 | 种子、花卉和香料。种子袋下部的名称色带同时给抽屉标签使用。 |
| 釉面与织物 | 22 | 六款陶罐整圈转印、十二幅四联门帘、四块手绘花砖。图案按橱窗切换，保留菜单和价签。 |
| 酒吧 | 10 | 两侧灯箱各三幅，四种珐琅表盘分配给咖啡机与酒桶。保留立体指针和黄铜表圈。 |
| 街区与站台 | 20 | 十二款店招、四张交通广告、四张原带汉字的楼体广告。动态幕墙每七秒换画，一轮二十幅。 |
| 工作室 | 5 | 三张独立装裱照，双屏分别展示镜头和传感器微距照片，保留仪器校准曲线。 |

### 资源与验收

- [基础拼版](game/tests/pack_prints.gd)与[摊位拼版](game/tests/pack_market.gd)从磁盘原图离线构建。22 张只参与拼版的原图放在项目导出目录之外。游戏内共 15 张 PNG，含 9 张直接使用的母图与 6 张合成图集，均启用高质量显存压缩和多级纹理。保留旧图集作为未改动格子的拼版来源。
- [固定机位测试](game/tests/ch01_prints.gd)在 RTX 5070 Ti Laptop、Godot 4.8 Forward+、1600 × 960、高画质运行。每个机位预热 14 帧，再采样 40 帧。24 个同机位样本的 GPU 耗时中位数从 4.76 ms 到 4.87 ms，绘制调用中位数从 312 到 313。单机位差值中位数为 +0.07 ms，绘制调用最多增加两次。受编译、温度和后台负载影响，调试过程中有波动。这里只记录最终配对结果，不能据此推断持续游玩帧率。[基线](qa/evidence/print/before.log) · [最终](qa/evidence/print/after.log)
- [物件及橱窗](qa/evidence/print/props.log)、[摊贩交易与交付](qa/evidence/print/vendors.log)、[13 种房间反射重新烘焙](qa/evidence/print/reflections.log)通过。对照页和日志在本地 qa 目录。实拍覆盖第一章，Vesper 与 Brumere 只切换了共用图集引用，未单独走查。保留其他章节未涉及的旧素材。

## 第十轮 · 找出重复色块和缺少细节的长直边

[72 组同机位对照，含逐块定位](qa/evidence/vector/index.html) · [四组预览](qa/evidence/vector/thumb_compare.jpg) · [检测器](tools/surface_audit.py) · [测试](tools/test_surface_audit.py) · [报告生成器](tools/surface_report.py)

### 检测标准

以第一章两条已有摄影路线的 1600 × 960 实机输出为基准。把截图转换到 CIELAB，轻微平滑以抑制 JPEG、抗锯齿和子像素噪声。其他尺寸按像素总数相对 1,536,000 的比值缩放面积，按比值的平方根缩放长度。只在离线验收时运行检测工具。

| 检测内容 | 触发条件 | 判读 |
| --- | --- | --- |
| 相邻同色像素 | 11 和 27 像素方窗内，Lab 颜色相对均值的均方根色差分别不超过 1.35 和 2.65。取八连通域，筛出与域中位色 ΔE76 ≤ 4 的像素，再次分区 | 防止沿缓慢渐变从暗到亮串成整块。记录每块的像素数、中心、包围框、内接半径及参考亮度 |
| 连续平面 | 最少 2,800 像素，内部至少容纳一个直径 24 像素的圆 | 约占单帧 0.18%。L* 低于 8 或高于 96 的整块单独着色，不合入同色占比。漫反射墙面、阴影和失焦背景仍需看原图 |
| 长直边 | OpenCV LSD 从亮度图提取线段。长至少 192 像素，线段上至少 72% 的样本在两侧各距 3 像素处的 ΔE76 ≥ 6 | 在每侧距边 7、13、21 像素处抽样。任一侧低变化样本达到 60% 标黄，否则标蓝。分别记录单侧和双侧。此处测量的是投影边长 |
| 等距构件 | 至少四条直线，相对基准线角度偏差 ≤ 2.5°，沿线重叠 ≥ 较长者的 55%，间距 10–180 像素，距等间距位置误差 ≤ 节距的 14% | 标粉色圆点，识别可能机械重复的长条。楼梯、空调格栅和安全线会正常触发 |
| 工艺复核 | 比较原图中的零件用途、受力、边缘和尺度 | 先修几何和装配，再处理涂层和表面响应。不因命中就扭曲结构、给整屏叠噪声或损坏图表的可读性 |

### 对照结果

| 同一个取景 | 同色候选区占比，改前 → 改后 | 检测后对应改动 |
| --- | ---: | --- |
| [光学工作台](qa/evidence/vector/index.html#photo-drawing) | 20.33% → 4.83% | 之前只有深色板和几根线。新屏幕采用[原创光学面板](tools/optical_bench.py)、镜片剖面、读数和校准曲线，加入显示玻璃反光、边框和状态灯。曲线为游戏内示意数据 |
| [相机近景](qa/evidence/vector/index.html#photo-camera) | 29.46% → 7.16% | 同一块屏幕的另一视角，最大同色区从 292,375 降至 45,686 像素。原本 1 条候选长边变为 8 条，新增的主要是图表边框和分隔线 |
| [餐厨](qa/evidence/vector/index.html#photo-dining) | 11.75% → 6.09% | 手工釉砖错缝、分段灯具、挂锅、厨房工具、案板、调料、拼接餐桌、釉下彩盘沿 |
| [咖啡吧台](qa/evidence/vector/index.html#photo-coffee_bar) | 12.63% → 9.68% | 陈列架背板、托架、抽屉、倒挂酒杯、台面登船票及杯垫 |
| [卧室](qa/evidence/vector/index.html#photo-sleep) | 8.72% → 8.10% | 等距长边组从 7 组降为 1 组。床头按灯位分宽窄木饰与嵌条，床尾抽屉位于原碰撞范围内 |
| [舱门近景](qa/evidence/vector/index.html#photo-release) | 43.52% → 38.34% | 加入压边、折角铰链、检修销、说明牌、状态灯和擦拭痕迹。左侧深色遮挡和浅色面板仍占较大面积 |
| [列车车厢](qa/evidence/vector/index.html#vehicles-saloon) | 16.78% → 3.19% | 织物座垫、压线、吊顶回风盒、分段灯罩、扶手和地板防滑处理 |
| [滑门与站台](qa/evidence/vector/index.html#vehicles-doors) | 10.35% → 4.75% | 检修盒、踢脚板、窗下加强筋、站台铺装和排水。保留安全线与直轨。平行重复组从 1 变为 4，复查了滑轨和拼缝 |
| [汽车副驾](qa/evidence/vector/index.html#vehicles-passenger) | 28.15% → 18.23% | 最大区域从 193,157 降为 43,796 像素。顶衬、遮阳板、顶梁拉手、门内护板、皮革侧翼与中央扶手做了实体细化。后视镜沿用静态环境反射 |

**全部 72 对画面**包含 34 个场景机位与 38 个交通工具机位，其中有未修改的对照区和同一物体的多个视角。各机位等权，同色候选区合计 10,228,889 → 8,444,480 像素，占比 9.25% → 7.64%，相对减少 17.4%。候选长边 314 → 299 条，总长 100,484 → 93,239 像素，相对减少 7.2%。等距组 21 → 18。两侧均平坦的候选线从 21 增到 25。场景组候选总长从 49,241 增到 52,200 像素，交通组从 51,243 降到 41,039 像素。指标只描述这些机位的像素分布。柜门木纹、大厅伸缩缝、屏幕分栏、窗外高光和 HUD 都可能进入结果，不能按命中数直接给真实感打分。

[场景改前](qa/evidence/vector/photo_before/summary.csv) · [场景改后](qa/evidence/vector/photo_after/summary.csv) · [交通改前](qa/evidence/vector/vehicles_before/summary.csv) · [交通改后](qa/evidence/vector/vehicles_after/summary.csv)

### 重复执行与验收

1. 使用项目的 Godot 4.8，分别以 `--path game --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_photo.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=vector_photo_before` 和 `ch01_vehicles.gd`、`capture_set=vector_vehicles_before` 拍摄。上一窗口退出再开下一个。改动完成后把两个名称末尾换成 `after`。保留前后同名同尺寸截图。
2. 使用带 NumPy 与 opencv-python-headless 的 Python，在项目根目录运行 `python tools/test_surface_audit.py -v`、`python tools/surface_report.py --scan`。本轮本机依赖装在忽略目录 `qa/evidence/vector/lib`，PowerShell 可先执行 `$env:PYTHONPATH=(Resolve-Path 'qa/evidence/vector/lib').Path`。单独扫描任意目录可用 `python tools/surface_audit.py 输入目录 输出目录`。扫描输出的 `regions.json` 记录全部坐标，页面只列每张图最大的 12 块和最多 10 条优先边。
3. 打开 `qa/evidence/vector/index.html`，点「检测标注」，选改前或改后的位置，再点编号。按「实机原图」复核。报告和截图保留在本机的 qa 目录，工具代码在 tools 下。

已核对全部 144 张原图和 144 张标注图。5 组检测夹具、[模型几何](qa/evidence/vector/geometry.log)、[小件](qa/evidence/vector/props.log)、[低画质加载](qa/evidence/vector/low.log)、[接触测试](qa/evidence/vector/contact.log)、[房间反射更新](qa/evidence/vector/reflections.log)、[住宅及街景](qa/evidence/vector/photo_after.log)和[列车与驾驶交互](qa/evidence/vector/vehicles_after.log)通过。低画质只验证加载与逻辑。GPU 逐机位用时差中位数为 −0.07 毫秒，最大增加 0.82 毫秒。绘制调用差中位数为 0。后台负载和缓存会影响短测，不能据此保证其他硬件或连续行进的帧率。

## 第九轮 · 制造细节与使用痕迹

[23 组同机位滑动对照](qa/evidence/wear/index.html) · [四张新增特写及采样表](qa/evidence/wear/index.html#timing) · [机位脚本](game/tests/ch01_wear.gd) · [几何回归](game/tests/ch01_fabrication.gd) · [素材出处](game/assets/surfaces/SOURCES.md)

### 从实机画面查到的问题

| 改前能看到的问题 | 这轮实际改动 | 复查机位 |
| --- | --- | --- |
| 舱门开关像一整块喷漆塑料，边缘亮度沿一圈几乎相同 | 重建压铸件的截面和压边，补出螺栓和橡胶握片。碰撞侧露出底漆和金属，锁芯附近有局部擦痕，门框与门扇分别处理 | [舱门解锁](qa/evidence/wear/index.html#latch) |
| 室外长椅像一组相同的直木条 | 木条沿长度分段成形，加入不对称压痕、端部磨耗和嵌入的螺栓。扫描木纹逐条取样，座面、靠背和外露端点的风化程度有区别。补齐旁边单车的辐条、气门及车包束带 | [长椅](qa/evidence/wear/index.html#bench) |
| 柜门外框与芯板像同一块板，左右把手复制感强 | 横档、门梃和凹芯板独立开料，按纹理走向取样，四边做斜接压线。木框做成变化圆角，握持点附近的清漆抛光，底部留下踢蹭。底板螺钉错开槽口，压环盖住皮套收口 | [柜门](qa/evidence/wear/index.html#veneers) · [五金](qa/evidence/wear/index.html#finger) |
| 石桌边缘绕一圈完全一致 | 局部缺口同时改变轮廓、粗糙度和露出的骨料。顶面与托圈保持原接触高度，桌面有断续杯印 | [圆桌](qa/evidence/wear/index.html#bullnose) |
| 书头像矩形色块，书口像九层等厚木板 | 书架上的布脊包转、露纤维，磨耗集中在两端。可拾取的五种装订沿厚度分段，做出书口内凹、纸页深浅、泛黄斑与压弯的封角 | [书脊](qa/evidence/wear/index.html#spines) · [书口](qa/evidence/surfaces/wear_after/cover.jpg) |
| 杯口、杯把、瓶肩过于理想化 | 用同一套形变处理杯体和图案，保留水平液面和杯底。杯把拇指处略扁，釉层有磕损和茶渍。陈列瓶与拾取瓶共用合模线及底圈擦痕的计算 | [陶杯](qa/evidence/surfaces/wear_after/glaze.jpg) · [玻璃](qa/evidence/surfaces/wear_after/glass.jpg) |
| 餐桌和卡座从前到后质感相近，吧台金属过于干净 | 桌面与两端封板分别加工。卡座靠背沿缝线压紧，补纽扣和滚边。桌面有杯底沉积和清漆磨损，吧台外沿露出底材，咖啡机增加阀件、接水盘与紧固件 | [卡座](qa/evidence/wear/index.html#booth) · [咖啡机](qa/evidence/surfaces/wear_after/valve.jpg) |

### 借鉴与资源

[MakeItOld](https://github.com/fcasco/makeitold) 将可变倒角、凹陷和积垢分开控制。[Substance Metal Edge Wear](https://experienceleague.adobe.com/en/docs/substance-3d-painter/using/effects/generators/metal-edge-wear) 把曲率、遮挡和破碎纹理结合使用。这里在 Godot 中按零件的实际截面、手指接触点和离地高度计算磨耗，沿用原有批量网格与材质通道。没有引入 Blender 插件或复制其代码。金属、木料、石材和纸张分别控制露底颜色、微表面起伏与粗糙度。

从 Poly Haven 采用 [旧柜木](https://polyhaven.com/a/wood_cabinet_worn_long)、[风化木板](https://polyhaven.com/a/weathered_brown_planks)、[旧桌木](https://polyhaven.com/a/wood_table_worn) 和 [棕皮革](https://polyhaven.com/a/brown_leather) 四套颜色、OpenGL 法线与粗糙度图。另从 ambientCG 的 [Scratches 005](https://ambientcg.com/view?id=Scratches005) 取线性划痕遮罩。共 13 张 CC0 源图，约 6.47 MiB，游戏运行时无下载请求。

### 复查与边界

- Godot 4.8，Forward+，RTX 5070 Ti Laptop，1600 × 960，高画质。每个机位预热 14 帧，随后采 40 帧，各取排序后第 21 个样本。[改前记录](qa/evidence/wear/before.log) 和 [改后记录](qa/evidence/wear/after.log) 共 23 对，另有 4 张改后特写不参与统计。
- 逐机位计算改后减改前，GPU 时间差的中位数为 +0.21 毫秒，绘制调用差的中位数为 +5，图元差的中位数为 +245,846。增幅最大的是卧室机位的 GPU 时间（+0.65 毫秒）和木柜机位的图元数（+471,668）。长椅、舱内个别机位的 GPU 时间下降较多，短测受到温度、缓存和后台任务影响，不能据此判断整段游玩帧率。
- [几何检查](qa/evidence/wear/book_check.log)、[108 种物件及橱窗](qa/evidence/wear/book_props.log)、[任务照明](qa/evidence/wear/lighting.log)、[212 组接触采样](qa/evidence/wear/contact.log)和[低画质场景逻辑](qa/evidence/wear/book_low.log)通过。更新了 [13 类房间的静态反射](qa/evidence/wear/reflections.log)，沿用现有间接光烘焙。低画质检查使用无窗口模式，只验证加载和场景逻辑。
- 覆盖第一章飞船舱内、中继站街区、酒吧、住宅和共用小件。角色、武器与其他星球保持原状。使用痕迹是预设的，手持物件复用网格，同型号的缺口有重复。极近处仍能看出部分曲面分段，暗色金属的反射清晰度也受房间贴图分辨率限制。后续优先检查同款物件并排的镜头与低显存设备上的远景开销。

## 第八轮 · 按真实相机画面复查

[34 组同机位前后对照](qa/evidence/photo/index.html) · [五条行进路线](qa/evidence/photo/index.html#timing) · [实机检查脚本](game/tests/ch01_photo.gd)

本轮集中在第一章中玩家能走近的套房、酒吧、M2 夜市、R3 街道和远处立面。人物模型与其他星球保持原样。以 [Poly Haven 的酒店实拍全景](https://polyhaven.com/a/relax_inn_seaview_suite)为室内参照，检查灯下与背光处的明度差、布料厚度、反光物中的真实环境。夜市重点检查倒影能否随路面起伏断开。

| 顺序 | 从实拍标准看差距 | 本轮已接入游戏 | 近看位置 |
|---|---|---|---|
| 1 | 桌底和柜底能收到穿过家具的补光，暖色物体旁缺少反射色 | 13 种房型共用各自的静态三维光照数据。按真实家具网格计算顶灯可见度和一次漫反射，保留实时聚光灯阴影 | [阅读桌](qa/evidence/photo/index.html#notes)及其下方、工作台 |
| 2 | 室内金属件使用街区反射图，转动视角时环境不对 | 每种房型独立采集六个方向，按房间尺寸校正反射，粗糙度决定模糊程度 | [柜门把手](qa/evidence/photo/index.html#pull)、石材桌边 |
| 3 | 床和枕头轮廓偏硬，毯面大块单色 | 绗缝、翻折、行李压痕、软包扣和双面枕套采用实际网格。地毯中心和边带分别裁取提花图样 | [床尾](qa/evidence/photo/index.html#sleep)、[行李](qa/evidence/photo/index.html#luggage) |
| 4 | 盆栽像等间距叶片插在桶里 | 扫描陶盆、枝干、叶缘遮罩、叶背透光与落地暗部。酒吧吊篮共用成批的曲面枝叶 | [阅读室](qa/evidence/photo/index.html#room9)、[酒吧](qa/evidence/photo/index.html#bar) |
| 5 | 夜市水面像一层连续的镜子，干路面缺少车轮和养护痕迹 | 同一高度图控制水膜与霓虹反射。局部破角、低洼积水、沥青修补、旧线漆和路缘落叶 | [湿地近景](qa/evidence/photo/index.html#kerb)、[高街](qa/evidence/photo/index.html#highstreet) |
| 6 | 远处玻璃与石材对比度不一致，亮边过锐 | 共用立面距离衰减，28 米以内保留原本对比度。第一章采用更中性的色彩校正和受亮度余量限制的锐化 | [天际线](qa/evidence/photo/index.html#crowns)、[舱内通道](qa/evidence/photo/index.html#cabin) |

### 来源和实现

- [TinyBVH 1.6.8](https://github.com/jbikker/tinybvh/blob/a93b8cea926fecd568fe045aa6f686e56dc543c4/tiny_bvh.h) 直接用于[离线工具](tools/suite_light.cpp)的三角形求交。只在烘焙机使用，游戏加载结果。参考 [RTXGI 探针偏移](https://github.com/NVIDIAGameWorks/RTXGI-DDGI/blob/main/docs/DDGIVolume.md)与 [Godot 的烘焙光照](https://docs.godotengine.org/en/stable/classes/class_lightmapgi.html)。按房型在局部坐标采样，每格 9 厘米，76 × 40 × 60 个探针，每个探针向顶灯取 9 个样本，另取纸灯样本与 32 条球面方向射线。RGB 保存附近表面的反射色，A 保存灯具可见度与周边开敞度的加权值。实际实现见[室内光照采样](game/shaders/relay_suite_light.gdshaderinc)。
- [Godot 箱形投影](https://docs.godotengine.org/en/4.4/tutorials/3d/global_illumination/reflection_probes.html)用于有限室内空间的反射校正。[采集脚本](game/tests/ch01_suite_views.gd)关闭画布与玩家显示，按房间局部坐标拍 6 张 256 × 256 画面，合成各房型自己的反射图。每一种房间的朝向和楼层变化无需重新计算。
- 实际接入 [Potted Plant 01](https://polyhaven.com/a/potted_plant_01)、[Worn Asphalt](https://polyhaven.com/a/worn_asphalt)、[Floral Jacquard](https://polyhaven.com/a/floral_jacquard)，均为 [Poly Haven CC0](https://polyhaven.com/license)。[植被来源](game/assets/botanical/potted_plant_01/SOURCES.md)和[表面材质](game/assets/surfaces/SOURCES.md)记录了作者与通道。参考 [Blender 布料压力](https://docs.blender.org/manual/en/3.0/physics/cloth/settings/physical_properties.html)处理填充体轮廓，使用[缓存网格](game/scripts/relay_bedding.gd)保留枕头拾取。
- 湿地参考 [Sébastien Lagarde 的积水研究](https://seblagarde.wordpress.com/2013/01/03/water-drop-2b-dynamic-rain-and-its-effects/)。立面采用[透射率与散射光分开处理](https://ebruneton.github.io/precomputed_atmospheric_scattering/atmosphere/functions.glsl)的简化形式。镜头参考 [AMD FidelityFX CAS](https://github.com/GPUOpen-Effects/FidelityFX-CAS) 的局部反差思路，沿用既有采样，限制高反差边缘的锐化增益。未移植完整大气模型或 CAS SDK。

### 实机验收

[最终 34 机位](qa/evidence/photo/photo_verified.log)全部通过。每个机位固定 1600 × 960 高画质，预热 14 帧后记录 40 帧。前 25 组参照第七轮实际终版，另外 9 组参照街道与镜头改造前的原图。[基准数据](qa/evidence/photo/photo_before.log)汇总两次记录。对照页和原始日志位于本机 qa 目录，不随 Git 提交。共享工作区存在并行改动和后台任务，差值包含采样波动。

| 机位 | GPU 时间变化（毫秒） | 绘制调用变化 |
|---|---:|---:|
| 睡眠舱 | 8.35 → 8.61 | +19 |
| 阅读室 | 7.07 → 7.92 | +31 |
| 阅读桌 | 7.49 → 9.06 | +23 |
| 柜门拉手 | 8.75 → 8.90 | −2 |
| 高街 | 8.23 → 7.91 | 0 |
| 湿地近景 | 4.56 → 4.29 | 0 |

从显卡读回全部 13 份光照体与反射贴图，并核对主材质、摆件和多级纹理绑定。阅读室同一水平位置，桌下的开敞度与灯具可见度混合值为 0.063，桌上方为 0.996。这是着色器辅助值，不能换算为照度。新增的贴图、模型、光照体和反射图合计约 21 MiB，含导入配置，不含本地缓存。

[任务灯](qa/evidence/photo/lighting.log)、[小物件](qa/evidence/photo/small.log)、[低画质街区](qa/evidence/photo/low.log)、[碰撞与拾取](qa/evidence/photo/contact.log)通过。物理检查共 212 个采样，0 异常。

[终版路线记录](qa/evidence/photo/photo_checked_foot.csv)使用 RTX 5070 Ti Laptop，Godot 4.8 Forward+，1080p 高画质，关闭垂直同步。每条路线预热 1.65 秒再采样 5 秒。五条路线的平均帧率在 107.0 至 167.7 FPS 之间。飞船泊位的 1% 低帧由 58.9 降至 32.9 FPS，最慢一帧 43.18 毫秒。[本轮较早一次测试](qa/evidence/photo/photo_perf_foot.csv)的市场电梯口出现 62.17 毫秒长帧，餐饮街均帧 107.7。不同批次之间波动明显，尚不能确认卡顿已消除。

### 维护与复测

运行游戏只需要项目资源。调整固定家具、材质或灯具后，可按以下步骤重建缓存。烘焙脚本只处理静物，采集反射时会隐藏可拾取物、其接触阴影和界面。

1. 在项目根目录用 Godot 4.8 执行 `godot --headless --path game --script res://tests/ch01_bake_suites.gd`，把房型导出到 `qa/evidence/photo`。
2. 在该目录放入上述固定版本的 `tiny_bvh.h`，SHA-256 为 `68346C8C9D733E2738C6324427C2B37D0C409B982CB6E4E0E18516CC5A1486D2`。按 [C++ 源文件](tools/suite_light.cpp)开头的编译命令构建，再运行 `./suite_light`。本次在 Windows 使用 MinGW，限制为六个线程。
3. 回到项目根目录，执行 `godot --path game --minimized --resolution 320x240 --script res://tests/ch01_bake_suites.gd -- pack`。打包时需要图形设备来保存三维纹理。
4. 使用 `godot --path game --windowed --resolution 256x256 --fixed-fps 60 --script res://tests/ch01_suite_views.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 bake=1`。待其退出后执行 `godot --headless --path game --import`。
5. 使用 `godot --path game --windowed --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_photo.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=photo_check`。该脚本会在拍照结束后验证 13 份光照体和反射图。

### 限制

- 同一房型按照代表性配色共用数据，9 厘米的采样间隔适合桌子和架板，无法刻画细杆、镜片和书页的全部遮挡。微小物件仍依赖实时阴影与接触暗部。
- 六面反射图只记录固定环境。动态对象和灯光变化继续使用现有实时效果，遮挡、镜面多次反射、动态间接光仍有近似误差。被褥褶皱随建模生成，枕头能拿取，移动时不会实时挤压被面。
- 从街区上空仍能看出建筑模数重复，部分室内灯在墙上留下边界明显的大块明暗过渡。人物和远处行人的现有精度也会影响照片感，按约定未改动。

## 第七轮 · 制造细节与生活痕迹

[25 组前后对照及性能表](qa/evidence/craft/index.html) · [原始机位数据](qa/evidence/craft/craft_base.log) · [最终机位数据](qa/evidence/craft/craft_final.log) · [素材清单和作者](game/assets/furniture/SOURCES.md)

以第一章为范围，优先看玩家会走近、会停下来看的表面。旧版的应急锁缺少活动部件之间的间隙，设计台下方的把手只有一根光滑圆杆，阅读桌和卡座也难看出上一位使用者做过什么。第一遍复拍中有两个广角镜头被墙挡住，已固定到阅读室和设计室的对应房间。程序美术、装饰模型和原本的可拾取物各自保留独立用途。

| 差距 | 本轮落实 | 建议复查 |
| --- | --- | --- |
| 3　边缘和加工痕迹 | 扳机、安装唇、密封圈与铰链分件。近处外壳、柜门、压板和把手使用圆角，加入皮革绕缝、铜套、凹头和握持磨损。 | 应急锁、武器库门框、柜门把手 |
| 4　室内生活痕迹 | 阅读桌留有票据、眼镜和手记。床尾巾沿床沿垂下，旅行袋有提手和吊牌。工作台、茶室、听音室、餐厅、光学室和酒吧各有对应活动。 | 阅读桌、床尾、文具近景、咖啡吧台、两桌卡座 |
| 1　远处楼群重复 | 保留六组楼顶设备的实例批次，改变组合、朝向、立面遮阳架和采光带。机房基座与碰撞沿用同一组安装变换。 | 天际线、幕墙与遮阳架、街区俯视 |
| 2　遮挡、反射和间接光 | 高光按局部灯具和观察角度变化。桌面上的静物有随距离淡出的接触暗部，透镜单独近似镀膜、镜筒与光圈。 | 相机、望远镜、拉手和杯底 |

### 外部项目与实际使用

- [Three.js 的 RoundedBoxGeometry](https://github.com/mrdoob/three.js/blob/dev/examples/jsm/geometries/RoundedBoxGeometry.js) 与 [Blender 倒角工具](https://docs.blender.org/manual/en/3.0/modeling/meshes/editing/edge/bevel.html) 提供了分段曲面与法线处理的参考。[本地几何生成器](game/scripts/relay_forge.gd) 将截面收缩到圆角中心，再向外延伸真实半径。每件 96 个顶点、108 个三角形，共用 56 个几何位置。保留原来的米制纹理坐标、批次材质与动画轴心。
- [BOSL2 的圆角与截面偏移](https://github.com/BelfrySCAD/BOSL2/wiki/rounding.scad) 和 [Southco 的压紧式锁具](https://southco.com/en_us_int/c2-33-35) 用作形状和装配参考。[飞船舱内](game/scripts/kestrel_interior.gd) 沿多个截面生成冲压槽与金属返边，一套锁具网格复用于 28 个位置。没有复制第三方工程代码或工业图纸。
- [Poly Haven 的 CC0 许可](https://polyhaven.com/license) 允许复用素材。实际接入了 [Stationery Supplies](https://polyhaven.com/a/stationery_supplies)、[Camera 01](https://polyhaven.com/a/Camera_01) 和 [Binoculars](https://polyhaven.com/a/binoculars) 的 1K glTF、网格和贴图。[桌面脚本](game/scripts/relay_desk_props.gd) 重新安排九件文具并合批，对整套光学仪器求最低顶点，避免分件贴地破坏背带和转轴的相对位置。新装饰物不会进入背包。三套资源含导入设置共约 6.1 MiB。
- [多边形光源的开源参考实现](https://github.com/selfshadow/ltc_code) 为观察面光源高光提供了依据。本轮用[短程灯具反射](game/shaders/relay_fixture_reflection.gdshaderinc)近似顶灯发光面和纸灯轮廓，用[光学材质](game/shaders/relay_optics.gdshader)处理镜片与冷暖反射。没有集成 LTC 查询表。高光不会求解任意物件对灯具的遮挡，镜片也没有计算真实透射。现有投影灯仍负责动态阴影。
- [套房陈设](game/scripts/relay_suite_details.gd) 沿用已有印刷图集和成套家具缓存。[Last Light 服务区](game/scripts/relay_last_orders.gd) 增加了咖啡机、磨豆机、阀牌、托盘、账夹和不同座位的茶点。表面接触按静物落点生成，原有可拾取物继续使用动态接触处理。

### 验收

基准为提交 `e5a58c6` 的独立副本，使用同一份 [25 机位脚本](game/tests/ch01_craft.gd)。最终图来自当前共享工作区，包含同时进行的其他工作，无法将所有性能变化单独归因到本轮。画面为 1600 × 960 高画质，每处预热 14 帧，再取 40 帧的主视口 GPU 中间样本。

| 机位 | GPU 毫秒，改前 → 改后 | 绘制调用变化 |
| --- | ---: | ---: |
| 飞船应急锁 | 7.68 → 7.77 | +1 |
| 阅读桌 | 7.60 → 7.49 | +1 |
| 咖啡吧台 | 4.00 → 4.15 | +15 |
| 工作室全景 | 5.93 → 6.07 | +40 |
| 柜门把手 | 8.27 → 8.75 | +16 |
| 街区俯视 | 6.36 → 7.04 | −9 |

[行进短测](qa/evidence/craft/index.html#timing)在 RTX 5070 Ti Laptop、Godot 4.8 Forward+、1920 × 1080 高画质下运行，每段预热 1.65 秒再测 5 秒。市场电梯口的 1% 低帧由 33.4 降到 23.2 FPS，改后最长一帧为 114.22 毫秒。

[电梯口复测脚本](game/tests/ch01_craft_perf.gd) 在同一进程中连续走三遍，每遍预热 1.65 秒并采样 5 秒。[改前各遍最慢帧](qa/evidence/craft/lift_base_foot.csv)为 302.70、23.13、12.95 毫秒，[改后](qa/evidence/craft/lift_final_foot.csv)为 63.34、11.01、10.89 毫秒。两版首次经过都有卡顿，回访时更流畅。首遍波动较大，无法单凭这组数据判定改动的净收益。

[圆角与锁具几何](qa/evidence/craft/test_bevel.log)、[桌面模型落点及贴图](qa/evidence/craft/desk.log)、[高档](qa/evidence/craft/surfaces.log)和[低档](qa/evidence/craft/low.log)街区检查、[任务灯](qa/evidence/craft/lighting.log)、[小物件](qa/evidence/craft/small.log)均通过。[碰撞与拾取回归](qa/evidence/craft/contact.log)记录 212 个碰撞采样、零异常。对照页和测试日志在本机 qa 目录，不随 Git 提交。

## 第六轮 · 从整幅画面检查真实感

[打开 41 组游戏实拍前后对照](qa/evidence/optics/overall.html)

以第一章飞船、泊位、大厅、M2 夜市、R3 公园和可进入建筑为范围。先用 `ch01_surfaces.gd` 复拍，再按下表逐项检查。人物由另一位合作者处理。测试镜头隐藏主角和 HUD，保留行人与车流。

| 顺序 | 原始镜头暴露的问题 | 本轮验收点 |
| --- | --- | --- |
| 1 | 大厅的白灯、航显、餐厅背光板争夺注意力，夜市广告和远楼亮度相近 | 在亮部保留字形与色彩，前景有黑位，远处楼群的边缘对比低于附近店铺 |
| 2 | 舱壁和甲板同样干净，机库作业区看不出动线 | 检修盖、门槛、驾驶席与推车路线有方向一致的磨损，保留指示线与提示可读性 |
| 3 | R3 门廊前地面没有尺度，M2 倒影铺满路面，层层窗格重复 | 干地看得见板缝与积尘，湿地留有破碎干区，门廊和立面分出构件与材料变化 |
| 4 | 住宅脚下像漂浮，灯罩过亮，酒吧像空置展厅 | 检查桌脚、墙根、门口和过道的接触，核对营业陈设与墙面衔接 |
| 5 | 草叶颜色、密度和高度均一，花园水岸缺少近远过渡 | 根部、湿岸、树下与开阔草地有成片的长势和颜色差异，远处避免草皮方格 |
| 6 | 单图无法反映画面稳定性或开销 | 同一路线复测 GPU、平均帧率及 1% 低帧，复查各档、碰撞、房间和城市切换 |

### 判断依据与具体改动

**第一眼的差距主要来自同一画面中各部分的关系。** 旧大厅的航显标题被强光冲淡，地砖亮度接近吊顶。酒吧地面很空，桌脚和柜后亮带暴露了拼装痕迹。商铺近看已经有许多物件，转身看街区时，相邻楼层、地面的镜面反射和远处的广告仍会一起抢占视线。用一次曝光或一张高清贴图很难同时处理这些问题。

外部对照以制作团队公开的技术说明和演讲图文为依据。公开原图页未能在浏览器中稳定打开，因此没有做跨游戏逐像素比图，也没有拿宣传片帧率作为目标。下面的判断来自本地关卡复拍。

1. **前后景和亮度。** Epic 展示了高动态范围街区中，桥下和阳光下难以共用一个曝光值的例子，也介绍了区域加载和实例复用。[City Sample 技术说明](https://dev.epicgames.com/documentation/en-us/unreal-engine/city-sample-project-unreal-engine-demonstration) 本项目通过 [分区影调](game/scripts/relay_mood.gd)、[航显表面](game/scripts/relay_airside.gd) 和厅内灯具的范围调整，收敛泛光并减弱天花和地板的均匀补光。保留原来的 AGX 和区域间渐变。只在露天街段设置雨雾，公园湿气沿溪流分布。没有启用全屏雾，也没有实现逐像素局部曝光。
2. **大面材质。** Remedy 的材质师介绍了先确定形状和物理尺度，再从高度信息派生表面细节，以及混凝土的细微颜色变化。[《控制》材质制作访谈](https://www.adobe.com/products/substance3d/magazine/control-how-one-senior-environment-artist-created-entire-brutalist-material-library.html) 对照舱内重复白板与机库大块甲板，分别把磨损放在把手、通风口、舱门、座椅及转运路线。轮迹和补焊是固定表面细节，不随推车实时生成。见 [舱壁](game/shaders/interior.gdshader)、[船舱地面](game/shaders/floor.gdshader) 与 [机库](game/shaders/relay_deck.gdshader)。
3. **城市层次。** 参考 CDPR 的街区设计讲解与灯光团队对密集灯源和阴影关系的解释。[《Building Night City》](https://www.gdcvault.com/play/1027571/Art-Direction-Summit-Building-Night) · [CDPR 美术负责人访谈](https://www.nvidia.com/en-us/geforce/news/cyberpunk-2077-ray-tracing-overdrive-mode-interview/) [湿地和招牌反射](game/shaders/relay_pools.gdshaderinc) 共享积水分布，区分潮湿、积水和檐下干区。[广场](game/shaders/relay_plaza.gdshader) 依树池、柱脚和檐沟调整积尘与排水。门廊纸灯、框架和背板采用分段结构，[外墙](game/shaders/relay_rainscreen.gdshader) 随窗台、立面分组和距离改变明暗。仍使用 Forward+ 和受预算约束的投影灯，不具备逐光源路径追踪。
4. **室内接触和空间用途。** [家具批次](game/scripts/relay_block_kit.gd) 在静态桌椅、沙发与墙根添加随距离淡出的接触暗部，复用现有投影灯。[住宅](game/scripts/relay_suite.gd) 重整纸灯罩、侧柜书册和陶瓷口沿。[Last Light](game/scripts/relay_last_light.gd) 遮住穿入背墙的大厅灯带，补齐酒窖、阀门、星盘和织物地毯，增加卡座包边、吧台足杆与出酒设备。没有为装饰件增加交互或阻断通道的碰撞。
5. **自然环境与性能。** [草叶](game/shaders/relay_leaf.gdshader) 和 [草地](game/shaders/relay_meadow.gdshader) 在同一套环城坐标里计算长势，沿树根稀疏、沿溪岸偏湿。调整日照方向让投影穿过草丛。[公园脚本](game/scripts/relay_garden.gd) 细分近景合批范围，整簇叶片缩回地表后跳过风和土壤采样。Godot 按 MultiMesh 批次裁剪，分区缩小能减少无效顶点，但可能增加绘制调用。[Godot MultiMesh 性能说明](https://docs.godotengine.org/en/4.8/tutorials/performance/using_multimesh.html)

### 第六轮验收

[打开 41 组同机位对照和性能表](qa/evidence/optics/overall.html) · [原始机位记录](qa/evidence/optics/overall_base.log) · [最终机位记录](qa/evidence/optics/overall_final.log)

**实拍复核。** 两组各 41 张原图均可解码，分辨率一致。以中转大厅左侧航显标题为例，在[改前](qa/evidence/surfaces/overall_base/hall.jpg)与[改后](qa/evidence/surfaces/overall_final/hall.jpg)的相同区域（左上角 410,398，宽 259 高 49 像素），接近白色的像素占比由 32.16% 降至 0%。这里用 JPEG 的 8 位通道计算亮度值，取 0.2126R + 0.7152G + 0.0722B ≥ 245。这个数只说明成片高亮减少，文字辨识度请看原图。地面也明显变暗，暗处的引导线和板缝值得一起查看。

**回归检查。** [高](qa/evidence/optics/overall_q2.log)、[中](qa/evidence/optics/overall_q1.log)、[低](qa/evidence/optics/overall_q0.log)三档各 7 个机位通过，未触发全局雾，返回驾驶台后五块仪表恢复更新。[碰撞与落点](qa/evidence/optics/overall_contact.log)检查了 212 个样本，错误为零。[任务灯](qa/evidence/optics/overall_key.log)、[小物件](qa/evidence/optics/overall_props.log)和街区切换检查通过。以上证据保存在本机 qa 目录。

固定机位为 1600 × 960 高画质。每个镜头预热 14 帧，记录接下来 40 帧的主视口 GPU 时间，使用排序后中间的一个样本。中转大厅由 3.85 变为 3.71 毫秒，酒吧入口 4.32 变为 4.19 毫秒，溪岸由 7.44 增到 8.95 毫秒、优化后降到 7.97 毫秒。画面改善也有代价，街旗 7.43 变为 9.22 毫秒，阅读室瓷器近景 6.12 变为 7.50 毫秒。不同帧的可见物和设备负载有波动，各场景实际开销见对照页。

以下行进测试在 RTX 5070 Ti Laptop、Godot 4.8 Forward+、1920 × 1080 高画质下运行。关闭垂直同步，每段预热 1.65 秒后实时采样 5 秒。表中低帧按最慢 1% 帧的平均时间换算。单次短测反映本机表现，无法代表长时游玩或其他硬件。

| 路线 | 平均 FPS，前 → 后 | 1% 低帧 FPS，前 → 后 | GPU 毫秒，前 → 后 |
| --- | ---: | ---: | ---: |
| 飞船泊位 | 150.7 → 154.6 | 96.4 → 90.5 | 5.17 → 5.15 |
| 市场电梯口 | 120.3 → 143.3 | 77.2 → 101.2 | 5.55 → 5.67 |
| 餐饮街 | 146.1 → 165.9 | 87.9 → 114.1 | 5.14 → 5.22 |
| 3 号线站台 | 148.5 → 161.9 | 96.0 → 102.5 | 5.09 → 5.17 |
| 公园入口 | 105.4 → 106.1 | 95.0 → 98.1 | 8.93 → 8.9 |

[改前行进记录](qa/evidence/lighting/overall_base_foot.csv) · [改后行进记录](qa/evidence/lighting/overall_final_foot.csv)

五段路线的平均帧率都高于改前，但三段的 GPU 时间略有增加。不能据此认定渲染有普遍提速。泊位绕行的 1% 低帧下降 5.9 FPS，需要更长时间、多轮复测来区分瞬时波动和持续回退。

### 还会露出破绽的地方

1. 优先复查街旗、自行车和阅读室近景。隔离草丛、玻璃、室内光照和接触暗部的开销，再决定哪些细节需要缩短显示距离。
2. 从街区俯视或沿主街长距离看，门窗和楼体轮廓仍有明显的模块重复。下一步应按每栋建筑的功能改变开间、退台和屋顶设备，保留远景合批。
3. 桌脚阴影按静态家具落点生成，动态物体和屏幕外物体的间接光、反射及遮挡仍是近似。横移镜头和灯光切换是下一轮重点检查的情形。

## 第五轮 · 3 号线与街道车辆

[实机画廊](qa/evidence/optics/rolling.html) 共收录 35 张本轮截图，其中 14 组可拖动分界线与旧版对照。车谱使用 R3 同一停车点轮换车身、玻璃、涂装与接地高度，以便比较轮廓。街景背景中的车辆在运行。首辆车、第一人称和列车均直接取自游戏场景。未改人物模型和项目设置。

### 对照依据

- 马自达与《GT 赛车》团队谈到了照片、原厂图纸与反复推敲的翼子板形状。这里选用掠射视角观察车身侧面及轮拱，重点检查曲率变化、接缝和高光是否连贯。[Mazda Stories 访谈](https://mazda-stories.com/en_us/innovate/gran-turismo-realism-redefined/)
- 《极限竞速》官方介绍了基于分光测色与模拟漆层厚度的流程。项目使用现有分区环境采样与金属扫描纹理，用底色、细粒、透明清漆、粗糙度和裙边沉积近似这类分层反射。没有厂商光谱数据、实车扫描或逐车实时光追。[Forza Motorsport 技术介绍](https://forza.net/motorsport)
- 开场飞船提供本项目的造型参照。初始 LYNX 使用浅色漆、暗色风挡与铜色细线，3 号线延续白色整流罩、分区玻璃及嵌入灯具。车辆由程序化网格生成，沿用项目已有纹理。没有导入其他游戏的模型。

### 完成清单

| 验收对象 | 实际变动 | 取景 |
| --- | --- | --- |
| 车身与灯组 | 十组车身截面与车顶轮廓，前舱盖、轮拱、侧窗压条、后翼、镜壳、分层透镜与导光条。增加车身字标与车牌。 | [LYNX](qa/evidence/surfaces/rolling_release/paint0.jpg) · [前灯](qa/evidence/surfaces/rolling_release/optics.jpg) |
| 悬浮车型 | LYNX、WREN、KEEL、SWIFT，新增 SABLE 竞速与 MANTA 旅行。涡扇有单独的旋转叶片、静止护罩、导流齿和底喷口。 | [SABLE](qa/evidence/surfaces/rolling_release/paint6.jpg) · [MANTA](qa/evidence/surfaces/rolling_release/paint7.jpg) |
| 地面车型 | ATLAS、RAIL，新增 ORYX 越野与 COMET 跑车。轮胎、轮辐与盘体按路程转动，卡钳固定。轮圈、气门、胎肩、顶架、拖车环按车型区分。 | [ORYX](qa/evidence/surfaces/rolling_release/paint8.jpg) · [COMET](qa/evidence/surfaces/rolling_release/street9.jpg) · [轮组](qa/evidence/surfaces/rolling_release/wheel.jpg) |
| 座舱与驾驶 | 车身网格留出座舱。进入驾驶位显示专用内饰，含仪表、中控、门板、座椅及方向盘。R3 初始车位上空的低空出租航线在两站之间平滑绕行，保留原停车点和交互距离。 | [驾驶位](qa/evidence/surfaces/rolling_release/drive.jpg) · [副驾](qa/evidence/surfaces/rolling_release/passenger.jpg) |
| 3 号线 | 新建车头、车尾、雨刮、车号灯箱、风挡、门窗、底盘与车顶设备。车厢增加优先座、吊环、灯带、扶手、通风口与线路卡。 | [整列](qa/evidence/surfaces/rolling_release/express.jpg) · [开门](qa/evidence/surfaces/rolling_release/doors.jpg) · [车厢](qa/evidence/surfaces/rolling_release/saloon.jpg) |

### 测试和开销

[车辆检查](qa/evidence/optics/rolling_release.log) 在 R3 运行中逐一查到十个车型各四种涂装。旧版车身与玻璃合计 5,222 至 7,946 个三角面，本轮为 42,176 至 49,576 个，按原始网格统计，不含专用驾驶内饰。各涂装共享同款精细网格，利用引擎自动细节层级降面，58 米外的车流使用 592 至 732 个三角面的独立低模并按车型与涂装合批。低模省略独立旋转件与舱内零件，远近切换时仍可能看到轮组或反光变化。

Godot 4.8 Forward+，RTX 5070 Ti Laptop，高画质。1600 × 960 单镜头记录 40 帧主视口 GPU 时间的中位样本。红色 GT 从 6.78 毫秒变为 7.28 毫秒，前灯特写从 6.87 变为 7.35，第一人称从 6.90 变为 6.94，列车头从 4.15 变为 4.35。车流位置会随测试进度变化，计时包含环境。[旧版取样](qa/evidence/optics/rolling_before.log) 中垂直起飞曾被上方出租车挡住，最终原位起飞与速度表检查通过。

以下是 1920 × 1080 高画质四段各 5 秒的行进采样。两次都是同机测量，上一轮有较长的整章预热路径，本轮只选了这四段。帧率受流式加载、背景车流和设备状态影响，不能将差值全部归因于模型。餐饮街降幅最大，进一步优化需对照脚本耗时与场景加载。

| 路段 | 上轮平均 FPS | 本轮平均 FPS | 本轮 1% 低帧 FPS |
| --- | ---: | ---: | ---: |
| 市场电梯口 | 113.1 | 108.4 | 76.7 |
| 餐饮街 | 141.0 | 119.4 | 78.8 |
| 3 号线站台 | 130.6 | 134.9 | 85.2 |
| 公园入口 | 106.7 | 105.4 | 85.7 |

[上一轮性能](qa/evidence/lighting/optics_n_foot.csv) · [本轮性能](qa/evidence/lighting/rolling_release_foot.csv) · [列车乘降](qa/evidence/optics/rolling_rail.log) · [道路交通](qa/evidence/optics/rolling_handling.log)

测试脚本为 [ch01_vehicles.gd](game/tests/ch01_vehicles.gd)。拍照使用 1600 × 960、固定 60 帧时间步长与高画质，性能测试单独使用实际时间。顺序执行，前一进程退出后再开下一项。主线列车检查包含四个方向与站点组合、连续运行、车内位置和下车恢复。电梯窗外的简化列车与高空远车沿用低模，本轮没有单独为这两个场景做匹配特写。

## 第四轮清单 · 从玩家视角找差距

对照 [第三轮实机](qa/evidence/optics/round3.html) 和参考作品。按对正常视距的影响排序。保留环形城市、轨道交通、玻璃顶与科幻工业风格，人物交给建模队友。一次只运行一个测试实例。

| 顺序 | 上轮实机可见的问题 | 这一项怎样才算改善 |
| --- | --- | --- |
| 1 | 日光商街前景像反光展厅，路边一条亮线，放大看不到街道尺度 | 从站立高度看得出石材接缝、边界、排水与脚下的使用痕迹，走远后不过度闪烁 |
| 2 | 长椅、花台和路灯等距重复，空间宽却缺少生活物件 | 用成组的城市设施说明街道用途，避开斑马线、出租车停靠区、门前与主通道 |
| 3 | 同一栋楼的窗后光色和百叶过于相似，远处立面和近处争抢注意力 | 保留能进入的房间，增强不同住户的窗饰、明暗和越过玻璃能看到的层次 |
| 4 | M2 檐下出现规则干斑，井盖体量过大，排水沟像一根拉链 | 让水自然停在低洼和接缝处，调整铸铁构件的尺度和落地关系 |
| 5 | 阅读室书直立在圆桌中央，像陈列品，软包和地毯的纹理过于相近 | 物品像刚被使用过，接触、摆放、拾取相符 |
| 6 | 市场电梯帧率下降，返回机库有过偶发慢帧 | 对照上一轮的两次记录，保留原始结果。按帧耗时和慢帧判定改动是否有效 |
| 7 | 只看单张效果图很难判断整体质量 | 同机位复拍、补拍近景，测试碰撞、拾取、各档画质与移动路线 |

街道参考 [Epic City Sample](https://dev.epicgames.com/documentation/unreal-engine/city-sample-project-unreal-engine-demonstration?lang=en-US) 将道路、人行道和街具放在同一套布局规则里的做法。窗内生活细节参考 [《漫威蜘蛛侠 2》开发团队介绍](https://blog.playstation.com/2023/09/19/how-marvels-spider-man-2-taps-into-the-power-of-ps5/)。雨街、室内与表面材料继续采用第三轮的案例。

### 第四轮调整记录

[打开第四轮交互对比](qa/evidence/optics/round4.html) · [向街区加建前的记录](qa/evidence/optics/craft_final.log) · [上轮对比](qa/evidence/optics/round3.html)

在第一批实拍中，地砖和橱窗已经能在近处辨认，退回玩家视角后道路仍是两列直墙夹着一条长直线。第二批把重点放在跨街结构、街区天际线和不同空间的用途上。打开对比页，把左图切到「加建地标前」可以单独检查后半轮的变化。所有实拍都来自 Godot，原创街旗插画只用作游戏中的印花贴图。

| 范围 | 已经落地的改动 | 最适合检查的机位 |
| --- | --- | --- |
| 街道轮廓 | 在部分路段的成对灯柱之间布置拱形跨街花园。悬吊旗帜、双面钟盘、铸铁拱肋、玻璃廊和两端树池随街道曲率定位，上方为两层飞行车道留出空间 | [日光街区](qa/evidence/surfaces/optics_p/highstreet.jpg) · [钟桥](qa/evidence/surfaces/optics_p/garden_bridge.jpg) |
| 街面使用痕迹 | 重新划分步行、骑行和车辆区域，加入错缝石材、磨淡的箭头、引导带、排水、停靠自行车、花瓣、窄轮影和花台。车身细化门把、舷窗压条、轮心和风扇护网 | [单车](qa/evidence/surfaces/optics_p/cycle.jpg) · [悬浮组件](qa/evidence/surfaces/optics_p/pods.jpg) |
| 整排店面和楼上 | 商户和立柱共用开间数。按业态分设面包、柑橘、光学器材和书籍陈列。屋檐增设鹅颈灯，外摆增加伞骨、弯木、花器与杯具，楼上有悬挑花台、百叶和分户照明 | [石柱遮字的试拍](qa/evidence/surfaces/optics_l/arcade.jpg) · [修正后的橱窗](qa/evidence/surfaces/optics_p/arcade.jpg) · [街旗](qa/evidence/surfaces/optics_p/flag.jpg) |
| M2 雨街 | 在两座楼顶之间布置朱漆拱梁、双层飞檐和营业窗口。地面设置两座门楼、14 个正面及 16 个转角橱窗。压低容易过曝的透光背板，重整湿边、铸铁井盖和排水沟 | [雨街全景](qa/evidence/surfaces/optics_p/street.jpg) · [侧廊](qa/evidence/surfaces/optics_p/laneway.jpg) · [摊位](qa/evidence/surfaces/optics_p/night_row.jpg) |
| R3 月井 | 用现有柱顶和高架支撑承托两处花瓣形玻璃穹顶。溪边的花境沿水宽和桥位分段。叶脉随叶片方向变化，细叶在远处减弱 | [溪岸](qa/evidence/surfaces/optics_p/water.jpg) · [休息亭](qa/evidence/surfaces/optics_p/pond.jpg) |
| 机库与船内 | 红橙桥吊、检修管廊、冷却站、回收罐和货架分出作业层次。调整设施遮挡。甲板、船壳与舱内白护板的压槽跟随锁扣和连接件位置 | [泊位](qa/evidence/surfaces/optics_p/hangar.jpg) · [侧墙](qa/evidence/surfaces/optics_p/pad.jpg) · [船员通道](qa/evidence/surfaces/optics_p/cabin.jpg) |
| 中转与酒吧 | 大厅保留全息中心，增加双弧空中花园、静态到发牌和地面引导。酒吧增加分层黄铜管吊灯、背柜拱券、吊架、植栽和两侧星轨壁饰 | [大厅](qa/evidence/surfaces/optics_p/hall.jpg) · [酒吧](qa/evidence/surfaces/optics_p/pub.jpg) |
| 可进入的房间 | 樱花室用月洞窗，阅读室用三拱书墙、真实平放的可拾取图册和靠垫，光学室用仪器墙与悬吊刻度环，工作室改成双桌和样品墙 | [樱花室](qa/evidence/surfaces/optics_p/room8.jpg) · [阅读室](qa/evidence/surfaces/optics_p/room9.jpg) · [光学室](qa/evidence/surfaces/optics_p/room11.jpg) · [工作室](qa/evidence/surfaces/optics_p/room13.jpg) |

参考开源 [Material Maker](https://github.com/RodZill4/material-maker/blob/master/material_maker/doc/intro.rst) 的通道组合思路。在 Godot 里按表面的物理尺度处理底色、法线、粗糙度，给接缝单独分配磨损范围。新增 [粗亚麻](https://polyhaven.com/a/rough_linen)、[混凝土](https://polyhaven.com/a/concrete)、[磨损钢板](https://polyhaven.com/a/rusty_metal_sheet) 三套 [CC0](https://polyhaven.com/license) 扫描材料，九张原图已存入项目。[素材清单](game/assets/surfaces/SOURCES.md) 记录分辨率、通道和来源。游戏运行时不需要联网。

### 第四轮移动测试

RTX 5070 Ti Laptop GPU，Godot 4.8 Forward+，1920 × 1080 高画质，关闭 HUD 与垂直同步。每段预热约 1.65 秒，测量 5 秒。主表列首次测量，末列为重复站内测试。1% Low 取最慢 1% 帧的平均时间换算。采样短，不能推断长时间游玩或其他显卡的最低帧率。

| 路线 | 上轮 FPS | 本轮 FPS | 本轮 1% Low | 本轮最长帧 ms | 本轮复测 FPS |
| --- | ---: | ---: | ---: | ---: | ---: |
| 绕行停泊的飞船 | 75.6 | 135.9 | 90.7 | 11.23 | 138.0 |
| 走出市场电梯 | 83.1 | 113.1 | 78.4 | 13.80 | 117.5 |
| 面馆至云工厂 | 97.3 | 141.0 | 91.5 | 12.13 | 150.6 |
| 站台 | 110.3 | 130.6 | 86.7 | 12.56 | 148.3 |
| 公园至溪边 | 106.8 | 106.7 | 95.8 | 10.88 | 106.9 |
| 轨道远景 | 239.6 | 240.7 | 208.9 | 5.24 | — |
| 穿越航道 | 290.5 | 289.6 | 246.8 | 5.57 | — |
| 进港 | 243.9 | 261.7 | 167.1 | 17.22 | — |
| 穿过气闸 | 167.1 | 177.1 | 113.6 | 10.36 | — |
| 公园返回机库 | 24.2 | 124.8 | 81.3 | 12.56 | 126.4 |

- 动态间接光保留每光源 4 个虚拟点光源。第一章常规模式中高画质将单次查询上限由 16 × 64 调成 10 × 20，低画质从 10 × 40 调成 6 × 12。代价是小范围反弹光可能变淡。高画质机库保留地面镜面反射。
- 雨街被实体地板隔开时隐藏机库和舱内。近景商铺、街旗和车架随所在楼层、轴向与径向距离开关，始终保留物理碰撞。在进港通道下方跳过上层住宅的显示。进港最长帧从[中途实测](qa/evidence/lighting/optics_m_flight.csv)的 96.70 ms 变为 17.22 ms。不能把两次差值全部归因于某一个开关。
- [本轮站内](qa/evidence/lighting/optics_n_foot.csv) · [本轮站内复测](qa/evidence/lighting/optics_n_repeat_foot.csv) · [本轮飞行](qa/evidence/lighting/optics_n_flight.csv) · [上轮站内](qa/evidence/lighting/optics_h_foot.csv) · [上轮复测](qa/evidence/lighting/optics_h_repeat_foot.csv)。上轮返回机库两次为 24.2 和 86.8 FPS，故保留两组原始记录。公园平均帧率基本持平。移动首测之后调整了钟盘、支柱和橱窗背光，最终版另有固定机位记录。

### 最终实机回归

- [x] [固定机位与贴图检查](qa/evidence/optics/panorama_final.log)通过。1600 × 960 高画质，28 个原机位及 13 个特写，各机位预热 14 帧后取 40 帧中的排序第 21 项。28 个原机位的主视口 GPU 时间均值为 6.27 ms，第三轮是 6.21 ms。这个数值不包含场景切换或完整 CPU 时间。日光街区 7.50 → 7.69 ms，中转大厅 3.40 → 4.14 ms，雨街 5.10 → 4.56 ms。材料库绑定检查覆盖 50 张贴图，缺失 0 张。街旗和广告图集均有 mipmap。
- [x] 1600 × 900 [低画质](qa/evidence/optics/vault_q0.log)、[中画质](qa/evidence/optics/vault_q1.log)、[高画质](qa/evidence/optics/vault_q2.log)各 5 个机位通过。三档实拍保留独立的交互提示层。帧率基准关闭主 HUD，不代表玩家打开全部面板时的帧率。
- [x] [货物拾取](qa/evidence/optics/vault_cargo.log)、[街区通行](qa/evidence/optics/vault_habitats.log)通过。[碰撞测试](qa/evidence/optics/vault_contact.log)共 212 次形状采样，错误 0 次。钟桥抽检位置为 R3 第三条外街的中心段，覆盖桥面、桥下、两侧支柱、出租车道与两层快速车道。
- [x] [站内移动首测](qa/evidence/optics/vault_foot.log)、[第二次站内移动](qa/evidence/optics/vault_repeat.log)、[飞行路线](qa/evidence/optics/vault_flight.log)通过。测试串行运行，未并开调试窗口。

### 验收范围和剩余差距

新增的空中花园、飞檐夜市和航班牌为环境布景。钟面和航班牌显示固定内容，未增加可进入楼层、可用航班或任务。保持原人物。楼体生成仍会复用开间，远景店铺和近看的绿叶仍能辨认出重复结构，酒吧地面比较空。与参考片相比，车辆曲面、近景植被透光、窗后活动和非重复的商户陈设仍有提升空间。固定机位不能覆盖全部建筑、室内或所有天气。

## 第三轮清单 · 材质与近景建模

- [x] 1. 从参考片提取街区尺度和明暗规律，按物体的外层材料重新检查高光。
- [x] 2. 实测现有扫描图的均值、纹理方向和粗糙度范围，纠正非金属表面用钢板的问题。
- [x] 3. 重做阅读室的书册、桌座、陶器、绿植盆、木饰面和地毯。检查光线沿倒角移动时的变化。
- [x] 4. 将店面、橱窗、灯箱、结构件、排水和交通标线组织到可走近观察的区域。
- [x] 5. 检查机库、驾驶台、皮革和管路。复用现有贴图与实例批次，保留画质分档。
- [x] 6. 复拍 28 组机位并增加 6 组特写。检查拾取、碰撞和移动性能，每次只开一个 Godot 实例。

### 参考片里的做法和实时版的取舍

[涩谷建模原片与作者说明](https://www.bilibili.com/video/BV11FUNztEHp/)写明以 PLATEAU 城市数据与实拍为基础，使用 Blender Cycles 渲染 17 个镜头。播放器可见开头白模和约 43 秒的俯拍斑马线。过街线方向、不同颜色的路面和沿街设施从俯视角度依然能明确区分。登录弹窗影响了其他镜头的核查，以下实时材质方案来自公开资料与本项目实测，未推断作者的着色器参数。

- 先认清表面最外层。漆和陶釉可以有明显高光。完整漆面按绝缘层处理，磨穿处才显露金属。货架、涂装零件、船体与裸露管线采用不同响应。[Adobe Substance PBR 工作流](https://www.adobe.com/learn/substance-3d-designer/web/the-pbr-guide-part-2)
- 用窄倒角接住光，近景改变轮廓，远处用法线。桌沿有截面，书脊有弧度，铜箍有厚度，物体贴地处保留一圈暗部。[Blender 倒角说明](https://docs.blender.org/manual/en/latest/render/shader_nodes/input/bevel.html)
- 底色使用颜色空间转换，粗糙度、金属度与法线保留数据值。高光宽度跟随木纹、晶粒、磨损和积水位置变化。过滤很细的纹理，减少运动中闪点。[Godot 3D 材质说明](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html)

### 近看时检查什么

| 区域 | 此前的问题 | 现在的处理 |
| --- | --- | --- |
| 木作和地板 | 金属板扫描会出现在部分木件上，架板与立柱纹路同向 | 木作使用专属扫描。木饰面扫描的线性红通道均值约 0.050，粗糙度均值 0.234、标准差 0.061。木纹沿长边放置，颜色与粗糙度一起取样。拼花木地板按行走区域改变磨光程度。 |
| 阅读室 | 立书像包裹，桌脚高光过宽，花瓶带平墙瓷砖纹 | 分离封皮和纸芯，书背有烫印和装订线。圆桌分成水磨石、深色铸座、车制木柱、铜箍和橡胶脚。陶器的釉面、胎土和旋纹分层。 |
| 可拾取物 | 旧书、茶杯和货箱有相近的金属反光，桌面缺少投影 | 区分纸、装帧布、茶汤、釉面、喷漆和橡胶。按物体底部形状批量创建软接触阴影，检查支撑面深度，拾取时同步隐藏。 |
| M2 雨街 | 路面基本同亮度，远看难辨用途 | 石、积水、薄水膜、标线与格栅各有反射宽度。气象柱、茶罐、沟槽与检修盖补实体细节。四面灯箱使用原创画面。 |
| 白天街区 | 店铺上半部、侧窗和楼顶重复 | 六种店面立面、双层檐口、橱窗、咖啡外摆和设备架改变尺度。12 张原创广告使用图像生成工具制作，共用一张 1536 × 1024 图集，按街区分批，远处限制采样范围。 |
| 飞船和机库 | 座舱、地面与舰身都有类似的亮面塑胶观感 | 皮革、抓握区、钛件、烤漆、管线绝缘层与防滑漆分开处理，增加起落架、牵引车、夹具和泊位细节。保留原驾驶交互。 |

### 从游戏制作案例到实机

| 案例 | 在参考里观察什么 | REDSHIFT 里的做法及检查机位 |
| --- | --- | --- |
| [《控制》环境美术师的材料库](https://www.adobe.com/products/substance3d/magazine/control-how-one-senior-environment-artist-created-entire-brutalist-material-library.html) | 先用真实尺寸限定混凝土的孔隙和接缝。颜色的变化比较克制，侧光下可以看到粗糙度和细小凹陷。 | 在 `highstreet` 和 `arcade` 看楼脚与窗台。砖石有固定的铺设尺度。墙面在凹处变暗，墙脚修补覆盖底层凹凸。 |
| [《心灵杀手 2》环境技术](https://blog.adobe.com/en/publish/2024/08/07/remedy-entertainments-environment-art-technology-workflow-alan-wake-2)及[《最后生还者 II》砂浆混合](https://80.lv/articles/breakdown-shader-painting-in-the-last-of-us-2) | 依据表面起伏和作者绘制的范围来过渡材料。覆盖物的边缘与下面的石块、灰缝互相影响。 | `relay_rainscreen.gdshader` 根据楼层、墙脚、窗台和砖缝位置生成修补与窄渗痕。这里用程序计算这些位置，适合环站的重复建筑。 |
| [《霍格沃茨之遗》天气遮挡演讲](https://media.gdcvault.com/gdc2024/Slides/GDC%2Bslide%2Bpresentations/Hall_Rob_OpenWorldRendering.pdf#page=139) | 俯视取得的遮挡数据可供天气效果查询。 | `eave` 与 `tea` 用同一组屋檐检验雨丝、水膜和水滴涟漪。M2 中心 256 × 128 米共用一张 1024 × 512 的 RG8 图，记录棚高和覆盖。范围外渐变回原有做法，未覆盖所有室外楼层。 |
| [《全境封锁 2》渲染演讲第 5 页](https://media.gdcvault.com/gdc2019/presentations/Efficient%20Rendering%20in%20The%20Division%202.pdf#page=5) | 低角度看湿街时，倒影有间断，近景路面的纹理还看得见。 | `street` 比较井盖、格栅、过街线与路面，车轮路径和积水边缘改变反射清晰程度。 |
| [《最后生还者 II》环境团队访谈](https://80.lv/articles/how-naughty-dog-created-the-immersive-world-of-the-last-of-us-part-ii) | 在住处通过个人爱好与有关联的物品讲清楚谁在这里生活。 | `room9` 的桌上有一本星图册。可在 `binding` 找到同组卷册之间的空位和索引，`porcelain` 可以看到取出的册子和茶。 |
| [《神秘海域 4》材质与着色演讲](https://advances.realtimerendering.com/other/2016/naughty_dog/) | 局部微小遮蔽能帮助保留照亮表面上的凹凸关系。 | 用 Godot 材质的 AO 与直接光影响系数控制部分凹缝，在杯底、桌椅下另做尺度受限的接触阴影。可拾取物会检查深度和支撑面，移走物品同步隐藏阴影。 |

### 第二次放大检查

白天店铺的硬招牌和户外布最初复用了室内毛织物，近看能看到相同的粗格纹。复拍时改为涂层板、细帆布和室内织物三种响应。伞布补内面、下沿包边与连接伞骨的滑套，货架按组改变包装高度和摆放深度。可在 `arcade` 检查伞下轮廓、遮阳篷、侧招和货架。

### 第三轮实测

[打开同机位对照与局部特写](qa/evidence/optics/round3.html) · [固定机位日志](qa/evidence/optics/cloth_final.log) · [站内](qa/evidence/lighting/optics_h_foot.csv) · [站内复测](qa/evidence/lighting/optics_h_repeat_foot.csv) · [飞行](qa/evidence/lighting/optics_h_flight.csv)

- 使用 Godot 4.8 Forward+、RTX 5070 Ti Laptop，单实例串行测试。图像和日志保存在本机的 `qa/evidence`，由 Git 忽略。
- 1600 × 960 高画质，固定 28 个历史镜头，每机位预热 14 帧，采 40 帧，取排序后的第 21 个读数再等权平均。主视口 GPU 耗时 5.72 → 6.21 ms，增加 8.6%。另拍 6 组特写，未计入均值。41 张材质贴图绑定、广告图集 mipmap、遮雨图尺寸、棚下及露天取样、雨丝和铺地引用同一张图的检查均通过。
- 1920 × 1080 高画质，关闭 HUD、帧率上限和垂直同步，重复相同的移动镜头。每条预热 1.65 秒后采样 5 秒。下表按平均 FPS / 1% Low 列出。返回机库为额外路线。短测受后台负载和缓存等影响，单帧耗时包含主视口以外的工作。

| 路线 | 第二轮 | 第三轮 | 同版本复测 |
| --- | ---: | ---: | ---: |
| 绕行停泊的飞船 | 82.1 / 52.5 | 75.6 / 55.4 | 87.0 / 54.4 |
| 走出市场电梯 | 133.6 / 81.9 | 83.1 / 58.7 | 79.0 / 55.7 |
| 面馆至云工厂 | 154.0 / 92.1 | 97.3 / 63.9 | 112.9 / 76.2 |
| 站台 | 142.9 / 80.7 | 110.3 / 69.6 | 102.8 / 71.3 |
| 公园至溪边 | 114.8 / 101.9 | 106.8 / 88.7 | 107.3 / 89.0 |
| 轨道远景 | 251.3 / 219.3 | 239.6 / 183.3 | — |
| 穿越航道 | 303.0 / 277.5 | 290.5 / 238.7 | — |
| 进港 | 257.6 / 80.6 | 243.9 / 75.6 | — |
| 穿过气闸 | 178.0 / 80.2 | 167.1 / 66.0 | — |
| 公园后返回机库 | — | 24.2 / 8.7 | 86.8 / 52.4 |

- 性能风险集中在市场与返回机库。第一次返回机库最慢一帧为 115.51 ms，同段平均主视口 GPU 为 5.03 ms。同版本重测这一段回到 86.8 FPS，最慢一帧为 19.83 ms。飞行进港路线也出现 69.65 ms 的慢帧。没有足够证据把卡顿归因于某个着色器。要区分脚本、物理、渲染线程和 GPU 等待，需要对返回机库的连续慢帧分别计时。
- 本轮较早一次机库均帧 33.0，重测 84.8。调整咖啡店之前的 [站内记录](qa/evidence/lighting/optics_f_foot.csv) 首次机库 87.4，返回 91.9。保留了原本的动态间接光。曾试过按距离分配近处商铺实例，测试点 73 批近景齐全，电梯口 86.8 → 82.7 FPS，未观察到收益，故已撤掉这项试验。
- [通行与街区检查](qa/evidence/optics/r3_avenues.log) 覆盖 80 种室内组合，376 株樱树均有碰撞。[接触回归](qa/evidence/optics/r3_contacts.log) 204 组样本无错误。[货物交互](qa/evidence/optics/detail_cargo.log) 与 [低](qa/evidence/optics/detail_q0.log)、[中](qa/evidence/optics/detail_q1.log)、[高画质](qa/evidence/optics/detail_q2.log) 切换检查通过。这几项记录来自本轮中间版本。最后的伞布、货架和招牌调整使用高画质复拍，未变更碰撞形状、人物或任务逻辑。

## 第二轮清单

对照基准改为上一轮交付的 `optics_b`。先在全画幅看街道、楼群和光影，再放大检查边缘与接触。保持人物原样，每次最多运行一个 Godot 实例。

- [x] 1. 区分楼群的顶部、实墙、设备层和立面纵深。检查远景轮廓与可进入楼层。
- [x] 2. 整理雨街中景和夜间灯光，让街面能看出店铺、轨道、招牌等反射来源。
- [x] 3. 检查机库的墙面分层、工业结构、局部用光和驾驶台可读性。
- [x] 4. 细化林下地被、树冠和水岸，处理草皮秃块、裸露树根和过于整齐的石头。
- [x] 5. 改善不同区域的光影层次与室内光源联系，复查窗边、顶灯、家具和地面。
- [x] 6. 固定机位复拍、检查场景切换、移动路线、开销与物理回归，记录代价。

### 第二轮改动与观察位置

| 项目 | 本轮落地 | 建议看的位置 |
| --- | --- | --- |
| 楼群和商业街 | 六类建筑按用途改变窗墙比例、立柱、挑檐、桁架和屋顶设备。沿街增加侧招、雨篷、过街棚、区名牌、花槽长凳、过街线与排水格栅。沿用已有街区与楼层生成逻辑。 | 在日光街区从路灯看向过街棚，再看侧面窗框和转角。检查远处道路随环站弯曲时的轮廓。 |
| M2 雨街 | 灯笼串沿售货机到气象柱下垂，湿地依据灯位绘制倒影。轨道下增加斜撑与灯槽，店铺补挑檐、侧招、背部检修件和灯下照明。近区另有七处会随距离淡出的无阴影灯。 | 看湿地的暖色光带、列车下方及街对面店面。近处几何、屏幕反射和灯位近似反射各有作用，遮挡关系仍可能有偏差。 |
| 机库和飞船 | 舷窗顶脊与底座闭合，主灯抬高避开进港导视，座椅滑轨与地面相接。侧廊增设管线和承重架，调整停机坪反光标记与牵引车接触。 | 从驾驶台后方看 03 号机库，再从地面看牵引车和两侧管廊。 |
| R3 公园 | 近地使用分区实例化草皮，草尖随距离收回地表。林下改用折叶、花瓣和成簇生长，水岸按真实水线分布湿痕、石块和浮叶。高画质在林间使用局部体积雾。 | 贴地观察草叶与根部，再向溪流远端移动。远景仍使用简化树冠，细枝可能出现闪烁。 |
| 住宅 | 书架灯槽、纸灯和画框上沿分别计算局部亮度，天花板保留接缝和间接光。装饰边柜、隔栅、陶器、书册与已有房间细节合批。 | 在阅读室观察墙顶和书架的明暗渐变，转身看落地木饰面。每套房保留原本的实时灯数量。 |

### 第二轮实测

[打开三版实机对照](qa/evidence/optics/round2.html)　·　[本轮固定机位日志](qa/evidence/optics/pass2_final.log)　·　[本轮碰撞日志](qa/evidence/optics/pass2_shared.log)

默认比较第一轮和第二轮。可以更换左图的版本，拖动分界线或按方向键切换机位。画质对照区用同一台电脑的低、中、高三档截图。图片、网页和日志位于本机的 `qa/evidence`，由 Git 忽略。

相同的 28 个机位，各自取 40 帧的第 21 个升序 GPU 读数，再对机位等权平均。本轮主视口为 **5.72 ms**，相对第一轮 5.47 ms 增加 0.25 ms，约 4.6%。初始版本为 5.97 ms。增加近景草皮、林下植物与立面构件后，水岸近景增幅最大，增加约 0.93 ms。机库的小幅下降可能来自测量波动。

| 机位 | 初始 GPU ms | 第一轮 GPU ms | 第二轮 GPU ms | 绘制调用从第一轮到第二轮 |
| --- | ---: | ---: | ---: | ---: |
| M2 雨街 | 4.80 | 4.74 | 4.97 | 1044 → 1065 |
| 日光街区 | 6.61 | 6.05 | 6.49 | 695 → 792 |
| R3 月井公园 | 6.66 | 6.44 | 7.22 | 1348 → 1401 |
| 溪流近岸 | 7.13 | 6.76 | 7.18 | 1277 → 1373 |
| 水岸细节 | 7.01 | 6.78 | 7.71 | 1512 → 1658 |
| 阅读室 | 5.38 | 4.87 | 5.47 | 231 → 253 |
| 03 号机库 | 5.29 | 4.72 | 4.50 | 2817 → 2820 |
| 驾驶台 | 6.20 | 5.87 | 5.83 | 2550 → 2553 |
| 船员通道 | 14.05 | 11.27 | 11.06 | 1842 → 1845 |

新增 14 个日光街区采样，检查过街棚、标牌、步行净空、骑行通道、花槽和长凳。首次运行发现牌子和长凳的局部偏移被应用到了世界位置，已修正变换顺序，拆分座板和种植箱。最终 **204 个碰撞采样，0 个异常**。原有舷梯、装卸、车道与物品放置测试通过。固定机位巡检覆盖 10,121 个地块索引和 第 2 至 6 街区的实际楼层显示、灯数和投影。

### 街道碰撞资源与移动测试

街边的长凳、花槽、拱架、标牌和灯柱复用静态碰撞形状，保留各自的位置与朝向。引擎内清点了 **31,738 处固定碰撞位置，共用 13 个形状资源**。这些位置仍分别参加物理计算。单独的树干胶囊体保持原样。上表和画质截图采集于碰撞资源合并前，之后仅改动了静态形状注册与检测代码。

对照使用第一轮最终构建、第二轮合并形状前的构建与合并后的构建。每条路线重复同一段镜头，预热 1.65 秒，采样 5 秒。1920 × 1080，高画质，关闭 HUD、垂直同步和帧率上限。不同批次有缓存、功耗和后台任务波动，尤其是启动后第一条机库路线。

| 1080p 路线 | 第一轮 FPS | 本轮合并前 FPS | 本轮最终 FPS | 第一轮 1% Low | 本轮最终 1% Low | 本轮最长单帧 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 绕行停泊的飞船 | 106.9 | 80.7 | 82.1 | 58.7 | 52.5 | 19.36 |
| 走出市场电梯 | 141.5 | 130.8 | 133.6 | 94.7 | 81.9 | 14.67 |
| 面馆至云工厂 | 161.4 | 152.4 | 154.0 | 110.7 | 92.1 | 11.63 |
| 站台 | 155.3 | 139.7 | 142.9 | 107.9 | 80.7 | 13.41 |
| 公园至溪边 | 125.2 | 115.3 | 114.8 | 111.8 | 101.9 | 10.52 |
| 轨道远景 | 251.0 | 249.1 | 251.3 | 230.5 | 219.3 | 4.81 |
| 穿越航道 | 303.2 | 302.9 | 303.0 | 274.3 | 277.5 | 4.89 |
| 进港 | 258.2 | 257.9 | 257.6 | 81.6 | 80.6 | 54.41 |
| 穿过气闸 | 176.7 | 176.4 | 178.0 | 79.9 | 80.2 | 27.06 |

- 机库平均帧率从第一轮的 106.9 降至 82.1 FPS，1% Low 为 52.5 FPS。主视口 GPU 时间从 4.93 到 4.96 ms，单凭主视口这一项无法解释帧率下降。进港仍有 54.41 ms 的长帧。
- 水岸与公园在细节增加后负担更重。公园移动路线从 125.2 降至 114.8 FPS。形状复用后各路线的帧率只小幅变化，最明确的收益是减少重复节点和形状资源。
- [低](qa/evidence/optics/pass2_q0.log)、[中](qa/evidence/optics/pass2_q1.log)、[高](qa/evidence/optics/pass2_q2.log) 画质依次检查驾驶台、机库、雨街、公园、返回驾驶台，未出现意外全局雾或仪表切换异常。[街区回归](qa/evidence/optics/pass2_avenues.log) 检查 R3 至 R6 共 80 种室内组合、376 株沿街樱树碰撞、春季街道和人行横道通行、柜台取物范围。完整剧情测试记录属于第一轮。
- 原始数据包括合并前的[站内](qa/evidence/lighting/optics_c_foot.csv)与[飞行](qa/evidence/lighting/optics_c_flight.csv)，以及本轮最终的[站内](qa/evidence/lighting/optics_d_foot.csv)与[飞行](qa/evidence/lighting/optics_d_flight.csv)。

### 仍有差距

远处相同模组生成的街道能看出重复，近处树冠与地被仍有几何简化的痕迹。接下来值得优先分析机库开场和进港长帧，然后补主要街角独有的橱窗、屋顶设备与叙事陈设。人物继续沿用原版本。

## 第一轮清单

- [x] 保存初始画面和移动路线耗时，单独记录硬件、画质、分辨率与预热条件。
- [x] 统一场景曝光、阴影和光色，保留太阳光与室内光的区别，检查舱内外及电梯过渡。
- [x] 改善城市立面的尺度、重复窗格、灯窗分布和远近切换，保护实际可见室内。
- [x] 让市场路面的水洼、反射、雨滴和通行痕迹服从地表与距离。
- [x] 调整机库、飞船、驾驶室和货舱的材质响应与接地感。
- [x] 改善公园植被、水边、室内和常见道具，检查近景尺度与接触。
- [x] 按实际测量排查高负载场景。检查低、中、高画质和原有功能，输出同机位图册与复测数据。

人物由队友制作。本次保留现有人物资产、骨架、动画和人物材质。

## 采样

Godot 4.8.stable Forward+，RTX 5070 Ti Laptop GPU。高画质静帧 1600 × 960，固定 60 步，采集 28 个机位。移动测试关闭垂直同步与帧率上限，1920 × 1080，每条路线预热 1.65 秒、测量 5 秒，关闭 HUD，保留原来的玩家、交通与动态场景。连续串行运行，排除并行测试。

## 分区处理

| 区域 | 实现 | 复查重点 |
| --- | --- | --- |
| 船内、气闸、机库、中转区、休息区、市场和露台 | 随所在区域插值曝光、辉光阈值、颜色和遮蔽半径。保留高画质时间抗锯齿和机库原有镜面合成。 | 从驾驶席下船，经电梯进入 M2、R3，再返回驾驶席。看屏幕刷新和灯光过渡。 |
| M2 市场 | 把排水、车轮轨迹、接缝与雨棚纳入湿度计算。水洼改变粗糙度和法线。静态道具共用一批接触阴影。 | 贴地看水洼的边界和涟漪，抬头看透过雨幕的标识。 |
| 城市立面 | 按建筑开间确定窗数，未加载楼层通过视线求窗后墙面、地面与顶面的交点。窗帘、陈设、亮窗分开变化。远景按像素覆盖率简化。 | 横移观察窗内视差，靠近入口检查实际房间。远处的虚拟房间不承担交互。 |
| 外街 | 近距离实例批次增加路灯底座、螺栓、检修盖和区旗。图案下方的短条数对应区域编号。 | 从街角向上看旗杆，检查是否侵入步行或车辆空间。 |
| 机库与飞船 | 合批牵引车结构并补轮胎接触，处理甲板接缝、轮迹、磨损和涂层。给驾驶座及控制台补支撑，在通道和货舱增加分区色标、线管和检修构件。 | 用斜角检查壳体与金属踏板。两侧小灯采用过滤阴影，中心主灯保留面光源半影。 |
| R3 公园 | 按实际树根生成单通道地表遮蔽图。短草用单个三角面，远处提前收短。溪岸湿度和水面使用同一条中心线与河宽函数。 | 看草地与树干接触、石岸、水面倒影和倒影下方静止的河床。 |
| 住宅 | 曲面叶片用独立叶脉坐标。书架按固定种子变化书脊厚度、深度和烫印。地毯织边与家具落点使用局部坐标。 | 检查阅读室、冬季花园和近景地板。 |

## 参考与取舍

- 参考 [Bistro Demo 的光照切换](https://github.com/Jamsers/Bistro-Demo-Tweaked/blob/main/Scripts/LightChangeUtil.gd#L30-L68) 和 [《迷失》街区实机](https://www.youtube.com/watch?v=egn2_QATAyI&t=245s)，按区域成组调整光照，保留暗部和局部暖光。
- 参考 [Godot Procedural City 的建筑材质](https://github.com/alf9310/godot-procedural-city#building-material) 与 [GodotCon 讲解](https://www.youtube.com/watch?v=9Jy3cXwR7Ws)，将建筑尺度、窗后深度、远景简化分开处理。
- 参考 [Abandoned Spaceship](https://github.com/perfoon/Abandoned-Spaceship-Godot-Demo) 和 [Overgrown Subway](https://github.com/mikatomik/Godot-4-Overgrown-Subway-Demo)，让接缝、脏污、金属反光和植物沿结构分布。
- 参考 [雨面材质拆解](https://trevelyan.artstation.com/projects/rAAKvG) 和 [《全境封锁》关卡制作访谈](https://80.lv/articles/optimisation-of-content-and-levels-in-the-division)，让路面磨耗和湿度由多种遮罩共同决定。
- 水洼和溪流使用已有分区环境贴图补全屏幕外反射，远处建筑与移动物体的倒影无法逐一实时对应。没有引入第三方运行库、角色或模型。

## 第一轮回归记录

固定机位主要检查材质和分区表现。实际驾驶与步行另用完整剧情路线，保留输入、重力与碰撞。测试时只运行一个 Godot 实例，等进程退出后再切换。

- 悬挂压缩时，让船内设备、滑门和门感应区共用船体的坐标系。落地后验证夹具与起落架对齐。
- 右舷楼梯旁的坡道护栏从第二根立柱起安装，模型与碰撞同步。补充楼梯出口、下一根栏杆和左舷栏杆的物理采样。
- 飞行测试按拉伸后的视口尺寸测量构图，保留原有边界值。下船后的脚本路线经空地绕开固定泊位的 Pipit，未移除穿梭机碰撞。
- 拍摄参数 `capture_set=名称` 分离每轮的证据，未指定时仍使用原路径。

## 实机结果

- [低画质](qa/evidence/optics/tier0.log)、[中画质](qa/evidence/optics/tier1.log)、[高画质](qa/evidence/optics/tier2.log) 分别在 1600 × 900 从驾驶台切换到机库、大厅、雨街、公园，再切回驾驶台。三档均通过，检查了屏幕更新、分区光源和全局雾。高画质另查机库反射合成与时间抗锯齿。
- 28 个机位保存成功。41 项贴图绑定、10,121 栋建筑的楼层索引及第 2 到第 6 层的房间切换通过。这里没有逐户进入全部建筑。
- [190 项碰撞采样及步行测试](qa/evidence/optics/contacts.log) 通过。真实着陆悬挂压缩 0.30 m，四个夹具的最大位置误差约 0.12 mm。
- [完整剧情流程](qa/evidence/optics/landing.log) 通过。1280 × 720 高画质，按固定时间步测试进港、着陆、滑门与坡道通行、会面、回驾驶台、离港、跃迁和重启。查看 [输入与状态记录](qa/evidence/phase8/optics/flight.json) 及 [着陆镜头](qa/evidence/phase8/optics/gear.jpg)。

[拖动查看 28 组前后对照](qa/evidence/optics/index.html) · [原始采样](qa/evidence/optics/base_stills.log) · [优化后采样](qa/evidence/optics/after_stills.log)

各机位预热 14 帧后取 40 帧，沿用脚本排序后的第 21 个读数。28 个机位等权平均，主视口 GPU 时间从 5.97 ms 降至 5.47 ms，减少约 8.4%。它不包含 CPU、资源初始化和完整帧的其他开销。只有一轮原版与一轮最终版，个别机位几十分之一毫秒的变化可能来自设备状态。

| 机位 | 原版 GPU ms | 新版 GPU ms | 原版绘制调用 | 新版绘制调用 |
| --- | ---: | ---: | ---: | ---: |
| M2 雨街 | 4.80 | 4.74 | 1043 | 1044 |
| 日光街区 | 6.61 | 6.05 | 686 | 695 |
| 船员通道 | 14.05 | 11.27 | 1865 | 1842 |
| 货舱 | 9.56 | 8.12 | 2251 | 2075 |
| R3 月井公园 | 6.66 | 6.44 | 1346 | 1348 |
| 店面 | 4.79 | 4.94 | 2569 | 2540 |

### 九条移动路线

| 路线 | 原版平均 FPS | 新版平均 FPS | 原版 1% Low | 新版 1% Low | 原版 GPU ms | 新版 GPU ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 绕行停泊的飞船 | 49.8 | 106.9 | 18.8 | 58.7 | 5.46 | 4.93 |
| 走出市场电梯 | 87.5 | 141.5 | 63.4 | 94.7 | 6.17 | 5.92 |
| 面馆至云工厂 | 108.9 | 161.4 | 72.8 | 110.7 | 5.56 | 5.32 |
| 站台 | 100.0 | 155.3 | 69.1 | 107.9 | 5.68 | 5.53 |
| 公园至溪边 | 119.0 | 125.2 | 99.0 | 111.8 | 7.86 | 7.45 |
| 轨道远景 | 237.1 | 251.0 | 163.4 | 230.5 | 3.72 | 3.50 |
| 穿越航道 | 288.6 | 303.2 | 182.3 | 274.3 | 3.03 | 2.84 |
| 进港 | 247.3 | 258.2 | 82.1 | 81.6 | 3.52 | 3.32 |
| 穿过气闸 | 168.8 | 176.7 | 75.5 | 79.9 | 5.40 | 5.11 |

1% Low 由最慢 1% 帧的平均耗时换算。首轮重叠运行的结果已经排除。原版移动测试在改动前的副本内串行运行，新版在主工程串行运行。两轮的缓存、后台负载和笔记本功耗可能不同，特别是机库开场。无法把 FPS 差额全部归因于这次改动。机库 1% Low 仍低于 60，进港最慢单帧为 56.35 ms。低、中画质只检查显示和切换，不外推帧率。

原始数据保存在 [原版站内](qa/evidence/lighting/optics_a_foot.csv)、[新版站内](qa/evidence/lighting/optics_b_foot.csv)、[原版飞行](qa/evidence/lighting/optics_a_flight.csv) 和 [新版飞行](qa/evidence/lighting/optics_b_flight.csv)。以上本机验收图片和记录放在 Git 忽略的 `qa` 目录。
