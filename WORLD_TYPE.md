# REDSHIFT · 场景文字与承托材质

[查看 71 组同机位对照及 16 张补充近景](tools/world_type.html)

拖动分界线，左侧为改前，右侧为改后。单击图片可放大，再移动鼠标检查边缘。方向键翻页，空格切换前后。对照页使用本机的 `qa/evidence` 截图，游戏运行不需要这个目录。

## 最容易看出差异的细节

| 机位 | 放大看哪里 |
| --- | --- |
| [空间站 · 三号线](tools/world_type.html#station/countdown) | 两行字现在都落在黑玻璃内，发车倒计时仍实时更新。对比两侧未点亮区域与亮字周围的玻璃。 |
| [空间站 · Last Light](tools/world_type.html#station/pub) | 原来支柱从字里穿过。新招牌在立柱外侧有铜框、柚木底、细灯带和手写体金字，注意字母 g 的下伸部和下边框的间距。 |
| [飞船 · 驾驶位](tools/world_type.html#station/mfd) | 放大主屏上沿，导航目标和停靠状态分开排版。屏幕感光来自玻璃，发光来自屏内图像。 |
| [布雾星 · 总站](tools/world_type.html#brumere/portal) · [时刻表](tools/world_type.html#brumere/timetable) | 对比铸造字的厚度、局部亮边与纸上的深色墨迹。注意表格中数字 2 的完整性。 |
| [镜岚 · 路碑](tools/world_type.html#jing/tablet) · [码头背面](tools/world_type.html#jing/reverse_base) | 观察金色笔画内的石孔、刻槽暗边、护栏与碑文的关系。双面招牌从背面看也能正读。 |
| [维斯珀 · 接待处](tools/world_type.html#vesper/desk) · [门牌](tools/world_type.html#vesper/number) | 比较金属立字、柜台目录与门牌。房间号和底板共用材质，屏幕显示实际房号和用途。 |
| [补拍 · 七层甲板](tools/world_type.html#extra/station/deck0) · [楼梯](tools/world_type.html#extra/station/stair) | 竖框原先比牌面凸出 1.5 毫米。现在整个牌壳位于窗框外侧，背部有承托，楼梯标识也有支架。 |

## 设计依据

- **让加工方式决定字面。** 美国国家公园管理局的历史招牌资料里有刷漆木板、玻璃描金、珐琅和石木雕刻。这几类在侧光下表现不同。纸上油墨随纸纤维变化，漆字露出底层起伏，铸字则应在斜视时看得见侧壁。[NPS《历史招牌的保护》](https://www.nps.gov/orgs/1739/upload/preservation-brief-25-signs.pdf)
- **按场所建立字体层次。** 《赛博朋克 2077》的环境概念设计师 Marta Leydy 展示了任务地点、城市服务设施和住宿场所的标识设计，也提到酒店标识的三维建模。这里把公共导视、地区商号、票务小字和仪表数据分成几套排版，装饰字体用于短标题，连续变化的读数保留等宽。[城市标识设计原作说明](https://leydy.artstation.com/projects/R3edvy)
- **把文字接入材质。** 《最后生还者 Part I》的医疗场景制作展示将贴花、材质混合与场景陈设放在一起处理。Epic 和 Godot 的贴花文档也分别控制底色、法线和材质属性。项目按承托表面选择着色、字形遮罩或立体网格，未搬用其他游戏的字体、标志或美术资源。[医疗场景制作](https://www.artstation.com/artwork/vD2o4A) · [Epic 贴花材质](https://dev.epicgames.com/documentation/en-us/unreal-engine/decal-actors-in-unreal-engine) · [Godot 贴花](https://docs.godotengine.org/en/stable/tutorials/3d/using_decals.html)

## 实现与维护

1. [共用字形绑定](game/scripts/surface_type.gd)保留引擎的字距、断行和后备字体。读取 [Godot Label3D](https://github.com/godotengine/godot/blob/master/scene/3d/label_3d.cpp) 已生成的字形页，按页和材质共享着色器，避免每块牌单开视口。一个标题里使用多个字形页时分别绑定。空白屏幕显示第一行文字、或动态文字变化时用 `Kit.Type.update(label, value)` 更新。
2. [薄层字面着色](game/shaders/surface_type.gdshader)区分漆、墨、金属、背光扩散面和 LED。Forward+ 下从接近且朝向一致的实心承托面取得法线与粗糙度。法线方向距离 6 毫米以内完整采用贴合权重，至 42 毫米逐步关闭，避免把后方其他物件的凹凸带到字面上。磨损采样跟随模型。字形边界做多点取样，屏幕栅格随像素覆盖衰减。[Godot 屏幕读取与法线缓冲](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)
3. [空间站装潢](game/scripts/relay_block_kit.gd)将门牌、抽屉铭牌、悬挂导视按实测承托面定位。[包装与票据](game/shaders/prop_print.gdshaderinc)从现有图集的局部颜色近似估计金色印层和深色墨层，改变反射与微小起伏。[驾驶舱玻璃](game/shaders/lcd.gdshader)在显示层上增加环境反射、密封边和微小擦拭痕。
4. [布雾星的字模](game/worlds/brumere/rail_type.gd)和[维斯珀的实体招牌](game/scripts/vesper/typecase.gd)使用模型厚度或直接在底板上采样字形。Special Elite 的数字 2 在实体三角化测试中出现轮廓问题，保留其平面印刷用途，实体数字采用 Share Tech Mono。镜岚的[石刻遮罩](game/worlds/jing/materials/lettering/SOURCES.md)直接由石材读取，保留原有地名、手绘牌匾和书法。碑文刻槽通过法线模拟，不改变石碑外轮廓。
5. 本轮接入 [Google Fonts 开源项目](https://github.com/google/fonts)的七个字体文件和一套镜岚专用笔画遮罩。[字体清单和许可证](game/assets/fonts/world/SOURCES.md)随项目保存。游戏外的对照页使用中文。各地图原有语言、任务内容、HUD、玩家菜单和主动导航提示保留，布雾星场景继续使用英文。

## 验证与边界

正式启动器指向 `game` 下的项目。检查覆盖当前运行的空间站与飞船、布雾星、维斯珀、镜岚基础版与摄影版。采用全项目文字入口排查、共享模板检查和典型地点实拍。没有逐栋人工检查每个程序生成房间，也没有更新历史发布包。

| 区域 | 检查结果 |
| --- | --- |
| 空间站与飞船 | [七层甲板与实物文字](qa/evidence/type/station/final.log)检查 2,772 个实体文字实例的材质绑定和 48 次站台屏取样。另通过[驾驶舱灯光](qa/evidence/type/mfd_final.log)、[市场、三号线及公园步行](qa/evidence/type/station/qa_station.log)和[六个附属区域交互](qa/evidence/type/station/qa_rooms.log)检查。 |
| 布雾星 | [264 次字模检查](qa/evidence/type/brumere/glyph.log)、[场景复拍](qa/evidence/type/brumere/after.log)和[地图通行](qa/evidence/type/brumere/play.log)通过。 |
| 镜岚 | [79 个字形覆盖 963 个碑名](qa/evidence/type/jing/check.log)，包括 961 个城村与两处特殊地点。另检查了[37 块原有手绘匾](qa/evidence/type/jing/validate.log)和[全图通行](qa/evidence/type/jing/smoke.log)。 |
| 维斯珀 | [57 个文字绑定](qa/evidence/type/vesper/type-after.log)、[486 个街区、972 条街道和 138 个大堂的广告布局](qa/evidence/type/vesper/adverts.log)、[六区及八种朝向的出入](qa/evidence/type/vesper/access.log)通过。实拍集中在首区。 |

实拍使用 Godot 4.8、Forward+、1600 × 900。时钟、列车、行人、天气仍会变化，同时还有场景材质方面的其他更新，前后照片不能当作单一着色器的像素差测量。布雾星站台视角从约 281 万增至 301 万个三角形，绘制调用从 632 次变为 624 次。实体铸字有几何成本，未对全游戏做前后帧率基准。

薄层字面仍有部分使用贴合几何，屏幕法线读取也依赖 Forward+ 的可见实心表面。透明玻璃和画面外的物体无法提供相同信息。若引擎升级改变原生字形纹理参数，需要用实景检查脚本重新验证绑定。下列命令在仓库根目录执行，使用已完成资源导入的 Godot 4.8。复拍会更新本机改后截图。

```powershell
godot --path game --resolution 1600x900 --fixed-fps 60 -s res://tests/ch01_type.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 decks=1
godot --path game --resolution 1600x900 --fixed-fps 60 -s res://tests/ch01_light.gd -- test=light ch=1 q=2 tag=type_mfd_final only=cockpit
godot --path game --resolution 1600x900 -s res://tests/brumere_type.gd
godot --path game --resolution 1600x900 -s res://tests/jing_type.gd -- all
godot --path game --resolution 1600x900 -s res://tests/vesper_type.gd
```
