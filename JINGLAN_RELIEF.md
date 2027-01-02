# 镜岚 · 仙山与楼阁细节复核

[对照页](镜岚仙山与楼阁细节对照.html)　[48 秒实机短片](qa/evidence/jing_relief/Summits.mp4)　[九张参考图](qa/evidence/jing_relief/reference)

## 看哪里

- 先看「六岛」的侧影和「岛根」的断岩。三套主岩体按岛屿尺度和方向组合，近景约 8.8 至 10 万个三角面，较远处保留分层断面和贴壁树丛。原来桥下 16 块等间隔悬石已撤掉。暗部使用烘焙的岩缝遮蔽，表面按朝向和含水痕迹区分干岩、铁锈渗色与潮湿岩面。
- 选「楼塔」的太虚双塔，按 Z 放大。上方六层新增连续挑廊。栏杆、挑梁、转角斜梁、椽头、压顶和铜刹与楼身批量绘制。远处会省去最细的栏芯和斗拱，保留廊板、立柱和扶手。绛京中央南侧两座高塔改成低亭，主寺一侧改钟楼。相应地面占地与碰撞跟随布置，塔身高层回廊为外观结构。
- 看「山脊」的越岭望城。三座城市的地块中心进入 4140 米时加入显示计划，超过 4252 米退出。没有单独加载画面。普通村落仍按原来的 2160 米规划。远山高画质借助间隔 16 米的高度采样估算山脊间的遮蔽。不同距离的地表网格精度不一，远处的高度图会使用插值。普通档采用简化遮蔽。
- 看「山桥」和「庭院」。三宗门共 252 级可见踏面，角色沿平顺的碰撞坡面上下。桥拱、木梁、索桥、石栏、药圃收边和铜箅有实体几何。地面水渍、细石缝和浅排水沟以材质表现，沟内没有单独的水流模拟。

## 实拍口径

两档画质各 79 张，游戏视口 1600 × 900。74 个改前机位中有 34 个沿用上轮相同坐标的高画质原图，另有 40 个开工前新拍机位。swordbase、herbbase、starbase、nave、south 在工作中途补拍，对照页已分开标记。相同机位和时段下，风、雾、飞禽与水流仍有相位差。原图没有后期加雾或锐化。短片按固定时间步长录制 12 段实机镜头，共 1440 帧，无声音轨。机位之间使用剪切。

游戏内按 6 标记太虚宫，U、I、O 分别标记凌霄剑宗、百草丹谷、摘星阁。按 R 御剑，N 切换时段。

## 几何与通行检查

- `jing_arch_profiles.gd` 检查 110 套网格的三角面和属性。另用 `jing_horizon.gd` 检查 39 个建筑原型的多档轮廓。
- `jing_gallery_visibility.gd` 检查塔楼 24 组近远索引中的上层扶手。并在 2150、2170、2610、3320 米抽查三大城的建筑地块，在 5200 米检查卸载。
- `jing_taixu_granite.gd`、`jing_taixu.gd`、`jing_temple_relief.gd` 检查六岛、三宗门岩台与踏面。两档 `jing_orders.gd` 各检查 1584 条射线和步行通道。
- `jing_ridge_relief.gd`、`jinglan_ridgeline.gd`、`jing_peak_routes.gd` 检查山脊、树木贴地和航线。首次高画质 `jinglan.gd` 旅行测试的常驻地形超过预算。调整远处分块后，重测末端高画质 318 块，普通 165 块，两档均通过原测试。

在项目根目录用本机 Godot 4.8 控制台运行。以下示例按固定机位复测，不覆盖图片。若要重拍图片，去掉 bench。使用 `jing_relief_film.gd` 可录制原始 MJPEG 帧流，按 30 帧每秒转成 MP4。

```text
godot --headless --path game -s res://tests/jing_gallery_visibility.gd
godot --path game --windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 -s res://tests/jing_relief.gd -- photo quality=high bench pick shear buttress tiers rafters blacktile range ramp beds
```

## 实机性能抽样

本机为 RTX 5070 Ti Laptop，Godot 4.8 Vulkan Forward+。表中数值为进入机位后等待 17 帧，再取 31 帧的整个视口 GPU 耗时中位数，单位毫秒。普通档和高画质档均为 1600 × 900，原始记录在 `qa/relief_base.log` 和 `qa/relief_final.log`。同一轮中有天气变化和负载波动，短窗口不能代表持续帧率。长时间连续拍摄后部分城市和宗门转为阴天，沿用的 34 个机位已分批重拍，见 `qa/relief_day.log` 和 `qa/relief_day_base.log`。

| 实机机位 | 普通 | 高画质 |
| --- | ---: | ---: |
| 太虚宫六岛侧影 | 5.25 | 11.89 |
| 断岩与泉 | 7.64 | 17.88 |
| 双塔长焦 | 4.3 | 9.81 |
| 近看塔角 | 4.32 | 13.23 |
| 绛京屋顶 | 4.99 | 14.91 |
| 越岭望城 | 4.46 | 12.09 |
| 剑宗山腰 | 7.58 | 14.93 |
| 剑宗拱桥 | 7.68 | 20.02 |
| 丹谷药圃 | 9.07 | 24.15 |
| 摘星阁索桥 | 7.28 | 22.33 |

高画质的药圃、桥面和部分室外庭院仍会超过 16.67 毫秒。极远处部分山脊还有棱角，树丛的层次和岩壁风化细节还不及参考图。六座岛使用三种主岩体，侧面转向、挂壁植被和根系各有变化，仍有重复的断岩轮廓。

## 九张参考图生成记录

本轮使用内置生图模型，按下方共同描述和每张的单独描述生成。图像用于观察轮廓、尺度、层次与材质。实机对照来自 Godot 的三维场景。参考图另存于 `qa/evidence/jing_relief/reference/`。

Photorealistic environmental detail reference for original Chinese xianxia high mountain world Jinglan. One uncropped horizontal 16:9 documentary landscape photograph. Midmorning hard sidelight, clear fresh air, real scale and gravity, deep focus. Color calibrated full frame camera, restrained natural saturation and atmospheric recession. Prioritize actual materials and structural detail, weathered imperfect broken contours. Absolutely no lettering, modern objects, frame, captions, collage, people, CGI, illustration or magical glow.

### 六岛 · [mass.png](qa/evidence/jing_relief/reference/mass.png)

Long shot of two colossal naturally broken masses of mountain suspended high above a distant Chinese valley with a tiny red temple and pines on top for scale. The whole rock undersides visible clearly against the sky, broad sheared asymmetric bottoms of several overlapping tilted rock slabs like cliff overhangs, fractured strata and deep roots, mineral streaks and moss, thin plumes of water, irregular knobs, fissures and ledges. No cones, no pointed spikes. A suspended rope bridge to a small separate island. Convincing natural midday illumination no fog covering bottom.

先看侧面三座岛的最低点，再换到正下方。原来的倒锥收在一个尖点，新岩体沿斜裂面错开。桥下撤掉了等距悬石，水流和垂根勾出岛的厚度。

### 岛根 · [roots.png](qa/evidence/jing_relief/reference/roots.png)

Close underside of a huge floating fragment of an ancient Chinese mountain, looking 35 degrees up from below the undercut. Granitic rock buttresses fracture and step back into recesses, irregular oblique cross joints, dark crevices, raw pale breakouts, ochre oxide runoff, dangling thin root bundles, moss and ferns on pockets of wet shelves. A few small wind-twisted pines on improbable ledges, a thin free waterfall partly in view. Air and sky visible far below. No cone, spikes, crystals or constructed stonework.

沿着瀑布向下看，较亮的岩面和内凹处的积水痕形成了几层落差。崖松扎在外伸的岩台上，较潮湿的裂缝里能看到细根和苔痕。

### 山脊 · [ridge.png](qa/evidence/jing_relief/reference/ridge.png)

Telephoto view across three deeply folded ranges of Huangshan at midday, a serrated natural profile across most of the frame, bright eroded granite buttresses and cold deeply shadowed ravines. Vast layered masses of fine pine forests occupying gullies and shelves, exposed stone towers at different depths breaking through, sparse trees silhouetted at summits. Rocks are not isolated needles. Very little haze, not a foggy scene. Real Chinese national park expedition photo.

参考图里，几段高低不同的山脊在远处相互遮挡。先看最远处的走势，再找「越岭望城」左侧山脚的屋顶。过去从这里看，整座城会提前消失。

### 仙山 · [needle.png](qa/evidence/jing_relief/reference/needle.png)

Real narrow-angle telephoto expedition photograph, Chinese sandstone mountain escarpment with a forested crest. Rugged columnar erosion, vertical fissures crosscut by inclined ledges, aprons of loose rubble and overlapping masses at base, weathered grey warm sunlit edges, nuanced occlusion, small conifers in patchy groves rooting on every ledge. Fill most of frame with this one real distant cliff. Tiny ravens give scale.

上方保留峰顶轮廓，下方打断原先长达百米的直壁。斜向岩层露出石面，坡林落在起伏的岩肩和沟槽里。三处山座近照用的是第一轮补拍时的旧山脚。

### 楼塔 · [tower.png](qa/evidence/jing_relief/reference/tower.png)

A whole seven story Chinese timber pagoda on the edge of a forested cliff against sky, photographed from 200 meters away with a 135mm lens. Dominant tower fully visible base to spire. Irregular weathered charcoal ceramic tiled octagonal roofs with descending scale and sharp upturned corners, faded ochre ridge tiles, strong layered shadow gaps under eaves, red timber, fine lattice bays, ivory plaster, exterior balcony railing EACH floor, slender bronze finial. Readable dark-light rhythm even from afar. Old Buddhist temples of Shanxi and mountain monasteries of Hubei.

把视线放在相邻两层屋顶之间。栏杆和回廊向墙外挑出，塔身在檐下退入暗部。顶端的铜刹由六重逐渐缩小的铜盘组成。

### 城廓 · [roofs.png](qa/evidence/jing_relief/reference/roofs.png)

Oblique long-lens high view of a vibrant ancient Chinese mountain temple town. Dense overlapping timber hall silhouettes in daylight, small varied buildings hugging contour, realistic monastic black grey tile roofs at different ages, vented gables, aged cream plaster and red timbers, thin ridges and sculpted tile end caps picking up glints of sunlight, recessed bays in shade. A mix of heritage temples and modest stone walls, trees, no street signs. Distant architecture is the main subject.

绛京南面换成两座低亭，后方藏经塔与钟楼错开。顺着屋顶方向看瓦沟里的雨痕，再把镜头拉远，检查塔顶、院落和远处山脚有没有粘成一片。

### 檐廊 · [eaves.png](qa/evidence/jing_relief/reference/eaves.png)

Low angle medium shot of the full projecting corner of a weathered Chinese timber pavilion and facade against a blue sky, layers of wooden dougong under a thick ceramic eave, overlapping rounded grey barrel roof tiles, chalky ridge with small traditional end figures, carved bracket sets in faded dark jade and vermilion lacquer with worn gold edges. Dark wooden lattice doors and a waist high balcony handrail. Natural weathering and patina, not a newly renovated building. Focus on apparent thickness and silhouettes.

对照参考图里由檐口向柱头逐层收进的木构件。切到廊边，看栏杆顶部、立柱端头和退入阴影的窗格。太虚宫前的大树保留在原位，会挡住部分檐角。

### 山桥 · [span.png](qa/evidence/jing_relief/reference/span.png)

Oblique side of an ancient traditional Chinese long stone approach bridge high across a green gorge leading to a timber temple on a cliff-top terrace. Rectangular roughly dressed darkened stone voussoirs and piers built in offset courses, moss in leaks, ferns and pine trees at irregular footings, carved pale worn stone handrail posts and horizontal cross rails, natural eroded high crag beneath. Three-quarter from low flying drone, show bridge profile, wall and entrance.

剑宗石桥从侧面可以看到分块拱石和桥墩。丹谷的廊桥露出木梁和桁架。摘星阁索桥的铜箍扣住绳索，立柱落在踏步边缘。

### 庭院 · [court.png](qa/evidence/jing_relief/reference/court.png)

From human eye level, view up onto terrace of a magnificent remote mountain Daoist monastery courtyard, softly irregular heavy grey flagstone paving with weathered open joints, drainage troughs, a raised battered stone plinth with carved balusters, warm red cedar columns on patinated stone drum bases, broad stairs with worn noses, layered brackets and tiled roof, small bronze tripod and rain stains. Daylight across the ground, contact shadows. Detailed honest architectural survey photograph.

参考图中，石块的边缘比中央更容易积灰、生苔。院里增加石栏、灯罩铜框、排水箅和分段压顶。花圃的蕨草长到石边，药鼎后的树干仍会遮住一部分院景。
