# REDSHIFT 画面巡检与分类清单

1,169 张巡检图 · 63 项新增 · 28 项上轮记录 · 91 项待复核与优化

[维斯珀动态夜景与 E、G 优化前后](../../qa/evidence/eg/index.html) · [E、G 改动与参考资料](../eg/README.md) · [B、C 两类优化前后](../../qa/evidence/bc/index.html) · [B、C 改动与参考资料](../bc/README.md) · [A、D 两类优化前后](../../qa/evidence/ad/index.html) · [A、D 改动与参考资料](../ad/README.md) · [图文筛选与全部机位](../../qa/evidence/sweep/index.html) · [原清单](../relief2/audit.md) · [空间站坐标](../../qa/evidence/sweep/stops.tsv) · [镜岚聚落目录](../../qa/evidence/sweep/jing_sites.tsv)

## 维斯珀改动与复核

维斯珀六区都能在同一条街上混合多种灯色。LED 店招约 8–15 秒换一轮，建筑上的 LED 灯具约 12–24 秒一轮。玻璃后方是稳定的室内照明和暗窗。近处店灯、车窗和湿路用同一组招牌位置与时间。下方的旧图保留作历史参照。

[36 秒街景与高楼](../../qa/evidence/eg/vesper.mp4) · [六区 24 组对比](../../qa/evidence/eg/index.html#neon) · [上轮 18 秒固定镜头](../../qa/evidence/sweep/afterglow.mp4) · [上轮外观](../../qa/evidence/sweep/vesper_compare.jpg) · [上轮换色](../../qa/evidence/sweep/neon_shift.jpg)

## 先核对哪些位置

P0 先复现空间冲突或严重黑面。P1 影响主视线、整片材质或重复出现。P2 近距离精修。改后对照保留了维斯珀旧描述和原图，先看本轮新图再判断是否还需改。

- Q01　维斯珀　[窗帘折到了窗底，灯像被拉长](#Q01) · 改后对照
- Q07　镜岚　[船桨疑似穿过船舷](#Q07) · 上轮待复核
- Q13　布吕梅尔　[一排窗出现两套透视](#Q13) · 上轮待复核
- Q19　D0 · Concourse　[立柱挡住了任务牌](#Q19) · 本轮复现
- Q47　镜岚　[雁回关问剑崖 · 金环贯穿塔檐](#Q47) · 本轮新增
- Q58　布吕梅尔　[Rook Viaduct · 指定第 5 号站出生时行李车悬空](#Q58) · 本轮新增
- Q68　D0 · Concourse　[Canopy、Dry Dock 出口 · 回望大厅出现黑色矩形](#Q68) · 本轮新增

## 分类分布

| 类 | 方向 | 合计 | 维斯珀 | 镜岚 | 布吕梅尔 | 空间站 | 飞船与轨道 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A | 结构、厚度与接触 | 14 | 1 | 5 | 3 | 4 | 1 |
| B | 玻璃、反射与透视 | 9 | 2 | 1 | 3 | 1 | 2 |
| C | 光源、受光与曝光 | 9 | 3 | 2 | 0 | 3 | 1 |
| D | 材质、工艺与使用痕迹 | 18 | 4 | 2 | 4 | 5 | 3 |
| E | 模块重复与空间用途 | 12 | 1 | 1 | 1 | 5 | 4 |
| F | 植被、地貌与水岸 | 17 | 2 | 4 | 3 | 8 | 0 |
| G | 载具、机械与动态反馈 | 5 | 2 | 0 | 0 | 2 | 1 |
| H | 远景、细节切换与边界 | 7 | 1 | 2 | 2 | 2 | 0 |

## 覆盖范围

当前巡检在维斯珀改完后进行。使用 Godot 4.8 Forward+ 固定机位，无角色美术评价。按独立文件计数，补拍替换旧机位不重复计数。张数不等于缺陷频率。近墙、前景遮挡与模板复用要与游戏错误分开，单帧无法确认闪烁、帧率和动态光照。

- 维斯珀 135 张。六区街面、广场、公共塔楼、私楼窗型、高空和东岸。另有 30 张外观专项图和 18 秒固定时间步录像。558,828 个非广场地块做的是生成规则检查，未逐栋渲染。堤外与海床为巡检镜头。
- 镜岚 182 张。绛京、澄江府、雁回关、霜山、梯田、古树和六类村落。核过 961 个聚落目录，958 个非主城地点按地域、村型和景观组合抽查了全部 26 种。
- 布吕梅尔 135 张。五城及 Rook Viaduct、North Junction、Copper Pines、Saltwater Bay。指定站点出生的结果不能直接外推至连续旅行。
- 空间站 657 张。七层 83 处目录地点正反向，六个附属舱、五条高架连廊、13 类房间和五座地标逐层各一室，共 155 层。全站 10,121 个地址、121,077 层为生成统计。其余建筑按路段和类型抽样。
- 飞船与轨道 60 张。停泊状态下的 44 个舱内机位、8 个外壳机位与 8 个轨道机位。启动与跃迁沿用旧专项图，未在本轮重跑。

| 层 | 导航点 | 截图 | 生成地址 | 生成楼层 | 逐层地标 |
| --- | --- | --- | --- | --- | --- |
| D0 Concourse | 11 | 59 | 48 | 284 | — |
| D1 Dock Control | 11 | 66 | 48 | 288 | — |
| M2 Trade Canyon | 14 | 123 | 2136 | 24821 | Meridian Exchange · 34 层 |
| R3 Cedar Rise | 14 | 106 | 1973 | 23513 | Sakura Hall · 25 层 |
| R4 Tideglass | 11 | 101 | 1972 | 23636 | Pelagic Institute · 32 层 |
| R5 Ember Mesa | 11 | 98 | 1972 | 24255 | Solstice Foundry · 29 层 |
| R6 Aurora Vale | 11 | 104 | 1972 | 24280 | Polar Observatory · 35 层 |

## 按地点查找

- 维斯珀　[Q01](#Q01)　[Q02](#Q02)　[Q03](#Q03)　[Q04](#Q04)　[Q05](#Q05)　[Q06](#Q06)　[Q37](#Q37)　[Q38](#Q38)　[Q39](#Q39)　[Q40](#Q40)　[Q41](#Q41)　[Q42](#Q42)　[Q43](#Q43)　[Q44](#Q44)　[Q45](#Q45)　[Q46](#Q46)
- 镜岚　[Q07](#Q07)　[Q08](#Q08)　[Q09](#Q09)　[Q10](#Q10)　[Q11](#Q11)　[Q12](#Q12)　[Q47](#Q47)　[Q48](#Q48)　[Q49](#Q49)　[Q50](#Q50)　[Q51](#Q51)　[Q52](#Q52)　[Q53](#Q53)　[Q54](#Q54)　[Q55](#Q55)　[Q56](#Q56)　[Q57](#Q57)
- 布吕梅尔　[Q13](#Q13)　[Q14](#Q14)　[Q15](#Q15)　[Q16](#Q16)　[Q17](#Q17)　[Q18](#Q18)　[Q58](#Q58)　[Q59](#Q59)　[Q60](#Q60)　[Q61](#Q61)　[Q62](#Q62)　[Q63](#Q63)　[Q64](#Q64)　[Q65](#Q65)　[Q66](#Q66)　[Q67](#Q67)
- 空间站通用　[Q20](#Q20)　[Q21](#Q21)　[Q22](#Q22)　[Q23](#Q23)　[Q24](#Q24)
- 飞船与轨道　[Q25](#Q25)　[Q26](#Q26)　[Q27](#Q27)　[Q28](#Q28)　[Q29](#Q29)　[Q30](#Q30)　[Q31](#Q31)　[Q32](#Q32)　[Q33](#Q33)　[Q34](#Q34)　[Q35](#Q35)　[Q36](#Q36)
- D0 · Concourse　[Q19](#Q19)　[Q68](#Q68)　[Q69](#Q69)　[Q70](#Q70)　[Q71](#Q71)
- D1 · Dock Control　[Q72](#Q72)　[Q73](#Q73)　[Q74](#Q74)　[Q75](#Q75)
- M2 · Trade Canyon　[Q76](#Q76)　[Q77](#Q77)　[Q78](#Q78)　[Q79](#Q79)
- R3 · Cedar Rise　[Q80](#Q80)　[Q81](#Q81)　[Q82](#Q82)
- R4 · Tideglass　[Q83](#Q83)　[Q84](#Q84)　[Q85](#Q85)
- R5 · Ember Mesa　[Q86](#Q86)　[Q87](#Q87)　[Q88](#Q88)
- R6 · Aurora Vale　[Q89](#Q89)　[Q90](#Q90)　[Q91](#Q91)

## A　结构、厚度与接触

先查穿插和悬空，再看物体靠什么连接、在哪里承重。用正侧面和贴地镜头验证。

<a id="Q07"></a>

- [ ] **P0　Q07　镜岚　船桨疑似穿过船舷**　上轮待复核
  - 左侧桨杆在红色舷板下方露出，看不见越过舷顶的支点。第 102 帧最明显。桨轴和船侧的中立姿态坐标也提示交叠风险。
  - **复核**　在船体局部坐标检查桨座和整次摆动的扫掠范围，连同桨叶的水面作用点一起核对。 从船内外各看一个完整划桨周期，桨杆不穿板，支点固定，入水位置与水花一致。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q07) · [1 102](../../qa/evidence/sweep/../relief2/../../liquids11/jing/after/wake/102.jpg) · [2 0](../../qa/evidence/sweep/../relief2/../../liquids11/jing/after/wake/0.jpg) · [3 60](../../qa/evidence/sweep/../relief2/../../liquids11/jing/after/wake/60.jpg)

<a id="Q19"></a>

- [ ] **P0　Q19　D0 · Concourse　立柱挡住了任务牌**　本轮复现
  - 一根深色立柱同时挡住了标题和四行任务。站在大厅正常阅读距离就能看到遮挡。此图来自近期灯光测试，需复拍。
  - **复核**　从大厅来路、任务交互点和两侧各看一次。核对 relay_interiors.gd 的公告板位置与建筑立柱是否重叠。 在交互点及左右各一米处，标题和四行任务都能完整阅读。保留柱体承重关系。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q19) · [1 D0_jobs](../../qa/evidence/sweep/station/D0_jobs.jpg) · [2 listings](../../qa/evidence/sweep/../relief2/../surfaces/led_post/listings.jpg)

<a id="Q47"></a>

- [ ] **P0　Q47　镜岚　雁回关问剑崖 · 金环贯穿塔檐**　本轮新增
  - 侧面补拍能看见两根金色弧条插进上层瓦片，又从檐下穿出。正面两塔也都截断了圆弧。
  - **复核**　沿金环平面复核两座塔第六、七檐和亮球的净空。区分法器悬空设计和实体交叠。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q47) · [1 pass_ring](../../qa/evidence/sweep/jing/pass_ring.jpg) · [2 pass_sword](../../qa/evidence/sweep/jing/pass_sword.jpg) · [3 pass_chains](../../qa/evidence/sweep/jing/pass_chains.jpg)

<a id="Q58"></a>

- [ ] **P0　Q58　布吕梅尔　Rook Viaduct · 指定第 5 号站出生时行李车悬空**　本轮新增
  - 两个方向都能看见 KESTREL 车轮落在栏杆外，下面没有桥面。仅在此站作为起点时确认。
  - **复核**　分别测试直接出生、从相邻站抵达。按当地轨道轴核对四轮支承、护栏净空和通路。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q58) · [1 05_rook_viaduct_trolley](../../qa/evidence/sweep/brumere/05_rook_viaduct_trolley.jpg) · [2 05_rook_viaduct_express](../../qa/evidence/sweep/brumere/05_rook_viaduct_express.jpg)

<a id="Q35"></a>

- [ ] **P1　Q35　飞船与轨道　餐厅 · 白盘像印在桌面上的圆形**　本轮新增
  - 盘口到盘心的明度几乎一致，侧边也看不到底圈，与旁边杯子缺少高度参照。
  - **复核**　贴近桌面横移，确认盘唇、凹面、底圈和木面接触影能分开。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q35) · [1 ship_mess_table](../../qa/evidence/sweep/ship/ship_mess_table.jpg) · [2 ship_mess](../../qa/evidence/sweep/ship/ship_mess.jpg)

<a id="Q42"></a>

- [ ] **P1　Q42　维斯珀　Ion Exchange 106 · 珊瑚展台像串珠教具**　本轮新增
  - 粉青枝条多为等径直管加圆珠，展台边沿像平盘，顶部白环缺少可读的固定点。
  - **复核**　侧看连接座、杆件和底盘接触，明确是人工雕塑还是水景，与 R4 对照。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q42) · [1 market_suite_pelagic](../../qa/evidence/sweep/vesper/market_suite_pelagic.jpg)

<a id="Q48"></a>

- [ ] **P1　Q48　镜岚　问剑崖 · 锁链止于剑面**　本轮新增
  - 黑链直接没入巨剑的青色中轴，缺少能读懂的挂点，剑面像两张色纸。
  - **复核**　绕两侧核对穿环、锁座或法术连接处的受光和遮挡。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q48) · [1 pass_sword_high](../../qa/evidence/sweep/jing/pass_sword_high.jpg) · [2 pass_span](../../qa/evidence/sweep/jing/pass_span.jpg)

<a id="Q49"></a>

- [ ] **P1　Q49　镜岚　问剑崖索桥 · 桥板连成无缝坡带**　本轮新增
  - 板缝在视线方向消失，长索与吊杆像白色胶管，接点没有可读的传力结构。
  - **复核**　沿桥走近检查已有板缝、纹向及吊点缠结。远看不能变成闪烁的密线。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q49) · [1 pass_east_bridge](../../qa/evidence/sweep/jing/pass_east_bridge.jpg) · [2 pass_span](../../qa/evidence/sweep/jing/pass_span.jpg)

<a id="Q60"></a>

- [ ] **P1　Q60　布吕梅尔　车站和山林线 · 道砟像铺在枕木下的印花毯**　本轮新增
  - 枕木端面完整露出，石层几乎全平，仅有几颗突出碎石。
  - **复核**　沿轨肩平视，核对石粒堆积、枕木压入和磨亮铁轨下的接触影。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q60) · [1 00_belford_track](../../qa/evidence/sweep/brumere/00_belford_track.jpg) · [2 07_copper_pines_sleepers](../../qa/evidence/sweep/brumere/07_copper_pines_sleepers.jpg)

<a id="Q80"></a>

- [ ] **P1　Q80　R3 · Cedar Rise　Wish Garden、Kite House · 廊亭像一组彩色几何片**　本轮新增
  - 粗木柱顶端直接接到整片绿色叶形板，悬饰与红梁之间很难找出连接方式。
  - **复核**　从座椅仰看支架、檐下收口、挂点与灯笼骨架，避免给整个亭子均匀加边。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q80) · [1 R3_stop_03_reverse](../../qa/evidence/sweep/station/R3_stop_03_reverse.jpg) · [2 R3_stop_04](../../qa/evidence/sweep/station/R3_stop_04.jpg) · [3 R3_stop_04_reverse](../../qa/evidence/sweep/station/R3_stop_04_reverse.jpg)

<a id="Q84"></a>

- [ ] **P1　Q84　R4 · Tideglass　Coral Pier · 跨水步道与水面像直接拼接**　本轮新增
  - 低矮平直的步道边缘与水面几乎齐平，宽水面切到岸边时看不到靠水侧厚度。
  - **复核**　贴岸降低镜头，检查挡水边、反射断点、立边投影与接水湿线。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q84) · [1 R4_stop_03](../../qa/evidence/sweep/station/R4_stop_03.jpg) · [2 R4_garden393](../../qa/evidence/sweep/station/R4_garden393.jpg) · [3 R4_garden464](../../qa/evidence/sweep/station/R4_garden464.jpg)

<a id="Q87"></a>

- [ ] **P1　Q87　R5 · Ember Mesa　Sunwheel 外围 · 岩塔像摞起的交通锥**　本轮新增
  - 红色塔身以规则折面收尖，金色层带像套环，和地面之间的过渡被压成一条线。
  - **复核**　区分人工标志与自然岩柱，分别核对分段接头或侵蚀、砂砾和入土关系。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q87) · [1 R5_garden442](../../qa/evidence/sweep/station/R5_garden442.jpg) · [2 R5_stop_02_reverse](../../qa/evidence/sweep/station/R5_stop_02_reverse.jpg)

<a id="Q12"></a>

- [ ] **P2　Q12　镜岚　岸边草梗与石头重叠**　上轮待复核
  - 旧图下沿两块浅灰石上有数根草梗疑似从石面伸出，静帧无法排除前后遮挡。
  - **复核**　沿河岸横移，核对散布系统与石块占地、草根高度。 近看根部落在石缝或土里，绕行时草茎不穿过实心石块。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q12) · [1 banks](../../qa/evidence/sweep/../relief2/../botany/jing_after/banks.jpg)

<a id="Q66"></a>

- [ ] **P2　Q66　布吕梅尔　Saltwater Bay · 盘缆像圆环插直杆**　本轮新增
  - 绳尾笔直穿过盘面，线圈高度和截面近乎一致。
  - **复核**　从系缆点沿绳路追到绳尾，核对上下压绳、承重变形和落地接触。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q66) · [1 08_saltwater_bay_hawser](../../qa/evidence/sweep/brumere/08_saltwater_bay_hawser.jpg)


## B　玻璃、反射与透视

横移镜头，分开观察反射、透过玻璃的空间和表面痕迹。重点排查一张图同时承担三种深度。

<a id="Q01"></a>

- [ ] **P0　Q01　维斯珀　窗帘折到了窗底，灯像被拉长**　改后对照
  - 上轮记录 · 看左图中央亮窗下方，垂直帘纹突然折成斜条。右边的灯像沿顶棚拖出了长轨。转角楼的蓝色工位也有镜像重复感。
  - **复核**　分别隐藏反射、窗帘和室内层，正对窗户和左右斜看各走一遍。 横移两米时，灯在顶棚、帘在窗后，地板有独立的视差。转角两边的工位能接成一个空间。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q01) · [1 jamb](../../qa/evidence/sweep/neon_after/jamb.png) · [2 glazing](../../qa/evidence/sweep/neon_after/glazing.png) · [3 jamb](../../qa/evidence/sweep/../relief2/after/jamb.png) · [4 glazing](../../qa/evidence/sweep/../relief2/after/glazing.png)

<a id="Q13"></a>

- [ ] **P0　Q13　布吕梅尔　一排窗出现两套透视**　上轮待复核
  - 中间拱窗是一块近乎均匀的青黑色。右侧亮窗的斜线和外部格框交错，转角左窗的灯和帘布也有横向拖痕。
  - **复核**　固定同一扇窗的灯光状态，逐层隐藏反射和房间图，再从街口绕到正面。 屋内物体相对外框有稳定纵深，暗窗仍能读出玻璃和外部天光。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q13) · [1 brume_iron](../../qa/evidence/sweep/../relief2/after/brume_iron.png) · [2 brume_return](../../qa/evidence/sweep/../relief2/after/brume_return.png)

<a id="Q09"></a>

- [ ] **P1　Q09　镜岚　侧窗和木框的清晰度不在同一层**　上轮待复核
  - 近处墙面和木框能看到细纹，里面的黑色窗格和缝内陈设却一起发糊。
  - **复核**　分开对照纸后透光、实体格栅、闭窗图集和开窗室内。 站在一至三米处，纸后陈设可柔化，朝向街道的格栅仍清楚且不闪。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q09) · [1 gable](../../qa/evidence/sweep/../relief2/after/gable.png) · [2 house](../../qa/evidence/sweep/../relief2/after/house.png)

<a id="Q32"></a>

- [ ] **P1　Q32　飞船与轨道　医务舱 · 柜面白色反光和白药瓶叠在一起**　本轮新增
  - 柜面中央一枚实白圆斑，标签、透明瓶和白色层板几乎融成剪影。
  - **复核**　视线左右移动并分离玻璃反射与柜内照明，确保高光会移动且能辨别药瓶前后层。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q32) · [1 ship_med_cabinet](../../qa/evidence/sweep/ship/ship_med_cabinet.jpg) · [2 ship_medbay](../../qa/evidence/sweep/ship/ship_medbay.jpg)

<a id="Q45"></a>

- [ ] **P1　Q45　维斯珀　东岸 · 雨点在柏油上印出清晰同心圈**　本轮新增
  - 同心灰圈跨过灯的倒影，干湿不同位置的轮廓都很相似。
  - **复核**　低机位录一段雨景，核对涟漪是否随积水深度、法线和时间逐渐消散。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q45) · [1 shore_rail](../../qa/evidence/sweep/vesper/shore_rail.jpg) · [2 market_wet_street](../../qa/evidence/sweep/vesper/market_wet_street.jpg)

<a id="Q62"></a>

- [ ] **P1　Q62　布吕梅尔　钟表店与五金店 · 隔壁货架突然退回剪影**　本轮新增
  - 主柜是实体，左右和后排却是整列矩形、削肩瓶，毗邻的橱窗深度不连续。
  - **复核**　离窗两三米斜行，检查前后商品、层板遮挡和玻璃反光的相对运动。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q62) · [1 00_belford_pendulum](../../qa/evidence/sweep/brumere/00_belford_pendulum.jpg) · [2 00_belford_hardware](../../qa/evidence/sweep/brumere/00_belford_hardware.jpg) · [3 01_cinderwick_north_street](../../qa/evidence/sweep/brumere/01_cinderwick_north_street.jpg)

<a id="Q64"></a>

- [ ] **P1　Q64　布吕梅尔　Verdant · 成排温室屋面像白格纸**　本轮新增
  - 画面右侧玻璃坡顶明暗相似，烟囱与方格交界像直接插入屋面。
  - **复核**　对照屋脊和坡面，查玻璃角度反射、檩条阴影与烟囱泛水收边。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q64) · [1 02_verdant_roofs](../../qa/evidence/sweep/brumere/02_verdant_roofs.jpg)

<a id="Q90"></a>

- [ ] **P1　Q90　R6 · Aurora Vale　Polar Lodge · 冰面出现固定宽度的白色波纹**　本轮新增
  - 同一段冰蓝表面上有粗细相同的浅色曲线，倒影、裂痕和雪覆盖难以区分。
  - **复核**　镜头侧移核对哪些线应随视角变化，分离冰下裂纹与表面反光。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q90) · [1 R6_garden393](../../qa/evidence/sweep/station/R6_garden393.jpg) · [2 R6_stop_03_wide](../../qa/evidence/sweep/station/R6_stop_03_wide.jpg) · [3 R6_garden464](../../qa/evidence/sweep/station/R6_garden464.jpg)

<a id="Q28"></a>

- [ ] **P2　Q28　飞船与轨道　深蓝舷窗近景只读出一条横向亮带**　上轮待复核
  - 掠过船头时几块深蓝面板的亮带几乎接成一条。机库里能看到顶灯反射，轨道近景却很难区分镀膜玻璃与深色金属。
  - **复核**　确认设计上哪些区域是玻璃。用同一角度分别在机库、地球边缘和背光侧查看环境反射。 能凭反射变化区分玻璃、密封条与涂层。背光时仍保留少量环境色，避免整条统一提亮。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q28) · [1 flyby](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/flyby.jpg) · [2 parked](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/parked.jpg) · [3 wing](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/wing.jpg)


## C　光源、受光与曝光

锁定曝光，分别检查自发光、直接光、反弹光与辉光。黑墙先查法线和遮挡。

<a id="Q68"></a>

- [ ] **P0　Q68　D0 · Concourse　Canopy、Dry Dock 出口 · 回望大厅出现黑色矩形**　本轮新增
  - 水培舱外的大黑面对应酒吧背墙，另一块对应市场摊位背板。侧面能看到灰色，正对玩家的一面几乎没有灰阶。
  - **复核**　在原导航点分别显示法线、中灰材质和补光。先排除朝向及间接光，再判断背板需要多少接缝。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q68) · [1 D0_stop_06_reverse](../../qa/evidence/sweep/station/D0_stop_06_reverse.jpg) · [2 D0_stop_07_reverse](../../qa/evidence/sweep/station/D0_stop_07_reverse.jpg) · [3 D0_stop_06_wide](../../qa/evidence/sweep/station/D0_stop_06_wide.jpg)

<a id="Q05"></a>

- [ ] **P1　Q05　维斯珀　花槽灯把湿地面照成一片浅绿**　改后对照
  - 上轮记录 · 花槽右下方的浅绿光斑盖住了砖缝和反射，离灯较远仍然很亮。旧图需复拍。
  - **复核**　分开对照灯带发光、间接光、湿砖和积水四层，锁定曝光。 在雨前、雨中、雨后三个时刻，灯色有衰减，粗糙砖和水洼的反射宽度有区别。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q05) · [1 gardens_rain_walk](../../qa/evidence/sweep/vesper/gardens_rain_walk.jpg) · [2 rain_walk](../../qa/evidence/sweep/../relief2/../botany/vesper_after/rain_walk.jpg)

<a id="Q11"></a>

- [ ] **P1　Q11　镜岚　屋檐下暗部层次丢失**　上轮待复核
  - 白天门扇与灯笼在背阴面连成暗块，街面却很亮。夜间门口有暖光，二楼栏板几乎只剩剪影。
  - **复核**　锁定相机曝光，比较间接光、天空遮蔽和色调映射对同一扇门的贡献。 从日照处走到檐下，红漆、木材和窗纸始终可辨，灯笼保留纸面纹理。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q11) · [1 house](../../qa/evidence/sweep/../relief2/after/house.png) · [2 night](../../qa/evidence/sweep/../relief2/after/night.png)

<a id="Q20"></a>

- [ ] **P1　Q20　空间站　卧室右墙有大面积孤立暗斑**　上轮待复核
  - 床右侧浅色墙板上有一团边界明显的暗色，横跨多格，当前机位看不出对应的遮挡物。
  - **复核**　固定曝光，从相反方向看一次，逐个对照灯光遮挡、环境遮蔽和材质底色。 暗区能对应到实际挡光物或墙体材质，相机前进时没有忽然浮现的黑斑。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q20) · [1 sleep](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/sleep.jpg) · [2 room9](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/room9.jpg)

<a id="Q25"></a>

- [ ] **P1　Q25　飞船与轨道　强光跃迁时舱内反应不够明确**　上轮待复核
  - 窗外从暗星空变成大面积亮线和白色中心，仪表台前沿、杯架和窗框的亮度变化相对小。这几张不是严格配准的连续帧。
  - **复核**　锁定机位重放充能、跃迁、退出三个阶段，单独检查仪表台漫反射、金属反光及自动曝光。 能在舱内看到光脉冲的来向和衰减，恢复过程连续，仪表文字全程可读。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q25) · [1 charge](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/charge.jpg) · [2 jump](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/jump.jpg) · [3 approach](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/approach.jpg)

<a id="Q37"></a>

- [ ] **P1　Q37　维斯珀　商业楼内透 · 局部仍显整排色卡**　本轮新增
  - 右侧两扇粉窗和远处一整排绿色窗像同一片滤色膜，室内亮部和遮帘同色。
  - **复核**　分别对照换色前后及熄灯窗，核对上沿反射、窗帘遮挡和暗侧是否保留独立层次。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q37) · [1 wall_terraces](../../qa/evidence/sweep/vesper/wall_terraces.jpg) · [2 gardens_penthouse](../../qa/evidence/sweep/vesper/gardens_penthouse.jpg) · [3 zenith_cluster](../../qa/evidence/sweep/vesper/zenith_cluster.jpg)

<a id="Q38"></a>

- [ ] **P1　Q38　维斯珀　公共入口 · 左侧线路屏白斑盖住信息**　本轮新增
  - 同一个入口右屏仍可读，左屏上半部大面积发白，电梯门中央也有白斑。
  - **复核**　锁曝光平移，分别关玻璃高光、指示灯和辉光，字和线路应始终可读。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q38) · [1 market_entrance](../../qa/evidence/sweep/vesper/market_entrance.jpg) · [2 afterglow_entrance](../../qa/evidence/sweep/vesper/afterglow_entrance.jpg) · [3 market_lift_hall](../../qa/evidence/sweep/vesper/market_lift_hall.jpg)

<a id="Q51"></a>

- [ ] **P1　Q51　镜岚　绛京太虚宫 · 青灯缺少灯芯和罩体明暗**　本轮新增
  - 灯罩整圈近乎纯青，立柱与光滑金边和旁边裂石、木构的精度落差大。
  - **复核**　用同机位拍日夜两组，辨认灯芯、透光罩、金属帽及石基，核对脚边反光。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q51) · [1 capital_isle](../../qa/evidence/sweep/jing/capital_isle.jpg) · [2 capital_shrine_rapids](../../qa/evidence/sweep/jing/capital_shrine_rapids.jpg)

<a id="Q77"></a>

- [ ] **P1　Q77　M2 · Trade Canyon　Garden Gate 与 Foundry · 商品被发光剪影吞掉**　本轮新增
  - 种子和晶体的整面亮度接近，后排桶身被等距发光环完全主导。
  - **复核**　关掉辉光后检查表面和棱角是否可读，亮度应从光芯向底座递减。
  - [本轮改动与实机对照](../../qa/evidence/bc/index.html#Q77) · [1 M2_stop_04_wide](../../qa/evidence/sweep/station/M2_stop_04_wide.jpg) · [2 M2_stop_05_wide](../../qa/evidence/sweep/station/M2_stop_05_wide.jpg)


## D　材质、工艺与使用痕迹

看受力面、经常抓握处和雨水路径。先确认材料和制造工艺，再决定划痕与沉积的位置。

<a id="Q02"></a>

- [ ] **P1　Q02　维斯珀　俯看平台只有深蓝色拼板**　改后对照
  - 上轮记录 · 连续多层退台都显示近似的网格与固定点。大平台、检修面和室外露台的用途难以分辨。
  - **复核**　先给每块平台定用途，核对通道、门、管线、排水和雨后积水是否相连。 俯视三层时能说出每层的用途和到达方式。保留通行净宽。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q02) · [1 terraces](../../qa/evidence/sweep/neon_after/terraces.png) · [2 terraces](../../qa/evidence/sweep/../relief2/after/terraces.png) · [3 reactor](../../qa/evidence/sweep/../relief2/after/reactor.png) · [4 ledge](../../qa/evidence/sweep/../relief2/after/ledge.png)

<a id="Q14"></a>

- [ ] **P1　Q14　布吕梅尔　石窗套很清楚，砖面和台下阴影却发糊**　上轮待复核
  - 拱石和邻近的砖缝看起来像两种清晰度。多个窗台下出现近似形状的黑带。
  - **复核**　单看无光照底色，再看实时遮挡与材质自带暗色，核对砖块的世界尺寸和纹理密度。 斜光换向后投影方向随之变化，旧污迹留在原位，交界处没有重复黑边。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q14) · [1 brume_brick](../../qa/evidence/sweep/../relief2/after/brume_brick.png) · [2 brume_underside](../../qa/evidence/sweep/../relief2/after/brume_underside.png)

<a id="Q15"></a>

- [ ] **P1　Q15　布吕梅尔　黄铜扶手和黑铁圈像涂成同一色**　上轮待复核
  - 左窗扶手呈连续褐条，深色铁圈难辨圆截面。右侧街灯很亮，金属上相应的亮点很弱。
  - **复核**　在固定位置切换路灯，检查本地光源覆盖、环境反射和金属粗糙度。 横移时亮点沿圆截面移动，背光侧仍能区分黄铜、黑铁与漆面。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q15) · [1 brume_return](../../qa/evidence/sweep/../relief2/after/brume_return.png) · [2 brume_rail](../../qa/evidence/sweep/../relief2/after/brume_rail.png)

<a id="Q23"></a>

- [ ] **P1　Q23　空间站　道路和门前铺地缺少使用分区**　上轮待复核
  - 车位、人行道、店门口和树池附近的铺地相近。常行走的线路在地面上缺少线索。
  - **复核**　先核对车轮、脚步、清扫和排水会集中在哪些带状区域，再检查材质的反光与磨耗。 低角度看能区分车辙、店前和墙根，雨后水迹能找到低点与出水方向。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q23) · [1 row](../../qa/evidence/sweep/../relief2/fronts/row.jpg) · [2 avenue](../../qa/evidence/sweep/../relief2/fronts/avenue.jpg) · [3 jamb](../../qa/evidence/sweep/../relief2/fronts/jamb.jpg)

<a id="Q30"></a>

- [ ] **P1　Q30　飞船与轨道　船长室与铺位 · 枕头和被子像两层泡棉板**　本轮新增
  - 床尾轮廓绷直、色面完整，双枕厚度和亮边相同，缺少枕下压痕和垂落。
  - **复核**　贴床边斜看，分辨床单、包边、承压褶皱与床垫接触阴影。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q30) · [1 ship_captain_bed](../../qa/evidence/sweep/ship/ship_captain_bed.jpg) · [2 ship_berth](../../qa/evidence/sweep/ship/ship_berth.jpg)

<a id="Q34"></a>

- [ ] **P1　Q34　飞船与轨道　维修台 · 工具成了黑底上的细划线**　本轮新增
  - 工具板上的扳手、钳子与色卡像符号，维修台和墙板同样干净，和旁边的设备细节断层。
  - **复核**　从操作距离检查挂钩投影、工具握柄、常用位置留下的擦痕。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q34) · [1 ship_engine_repair](../../qa/evidence/sweep/ship/ship_engine_repair.jpg) · [2 ship_engine_console](../../qa/evidence/sweep/ship/ship_engine_console.jpg)

<a id="Q40"></a>

- [ ] **P1　Q40　维斯珀　玻璃市场 · 停靠板与雨路割裂**　本轮新增
  - 雨路到车位边界突然变成紫灰色平面，车下水膜、遮光与邻近路面不连贯。
  - **复核**　掠角俯看雨中停车位，核对排水缝、推进器下方水迹以及车辆遮蔽。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q40) · [1 market_taxi](../../qa/evidence/sweep/vesper/market_taxi.jpg) · [2 market_wet_street](../../qa/evidence/sweep/vesper/market_wet_street.jpg)

<a id="Q46"></a>

- [ ] **P1　Q46　维斯珀　东岸通道 · 沿街挡墙连续到消失点**　本轮新增
  - 人眼高度的一侧是近乎等宽等高的蓝灰板，与灯火丰富的店面断层。高机位才能看清另一侧的海。
  - **复核**　沿街步行核对分段、排水、海盐流挂、维护入口和接地，不要继续加密凸块。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q46) · [1 shore_return](../../qa/evidence/sweep/vesper/shore_return.jpg) · [2 shore_backstreet](../../qa/evidence/sweep/vesper/shore_backstreet.jpg) · [3 shore_wall](../../qa/evidence/sweep/vesper/shore_wall.jpg)

<a id="Q50"></a>

- [ ] **P1　Q50　镜岚　雁回关演武场 · 鼓与靶像圆桶和套色盘**　本轮新增
  - 鼓缘分段明显，红鼓腔反光像塑胶，三面箭靶都是完整硬边圆环。
  - **复核**　侧光检查鼓皮、绷钉、击打区与编织靶旧箭孔是否能分别读出。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q50) · [1 pass_drums](../../qa/evidence/sweep/jing/pass_drums.jpg) · [2 pass_training](../../qa/evidence/sweep/jing/pass_training.jpg)

<a id="Q59"></a>

- [ ] **P1　Q59　布吕梅尔　Belford · 站台边缘被拉成竖条码**　本轮新增
  - 越过铁轨看对面站台，侧壁整段沿高度方向拖出等长色条。
  - **复核**　蹲姿沿轨横移，检查站台铺装投影是否在竖直面也取水平坐标。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q59) · [1 00_belford_fastener](../../qa/evidence/sweep/brumere/00_belford_fastener.jpg) · [2 00_belford_track](../../qa/evidence/sweep/brumere/00_belford_track.jpg)

<a id="Q88"></a>

- [ ] **P1　Q88　R5 · Ember Mesa　Copper Arcade · 篷顶与立柱近看像双色条块**　本轮新增
  - 橙白顶棚交替等宽，厚边与立柱连接缺少折边、支撑和材质区分。
  - **复核**　站在篷下斜看遮阳板的断面、背光、固定方式和积尘位置。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q88) · [1 R5_garden367](../../qa/evidence/sweep/station/R5_garden367.jpg) · [2 R5_stop_03_wide](../../qa/evidence/sweep/station/R5_stop_03_wide.jpg)

<a id="Q91"></a>

- [ ] **P1　Q91　R6 · Aurora Vale　Glass Pines 与街面 · 雪层像整张同色涂层**　本轮新增
  - 通路、车行道与临街铺面边界都很干净，树下、轮迹、除雪边和入口缺少积雪厚度变化。
  - **复核**　从入口走到路缘，检查清扫范围、脚下压实反光、路缘堆雪和湿痕。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q91) · [1 R6_stop_04](../../qa/evidence/sweep/station/R6_stop_04.jpg) · [2 R6_street640](../../qa/evidence/sweep/station/R6_street640.jpg) · [3 R6_stop_06](../../qa/evidence/sweep/station/R6_stop_06.jpg)

<a id="Q33"></a>

- [ ] **P2　Q33　飞船与轨道　武器舱 · 箱盖和锁扣像贴在军绿色方盒上的色片**　本轮新增
  - 台面两只箱子几乎同色，薄盖线、黑方扣和提手缺少厚度变化。
  - **复核**　在顶灯斜照下确认盖缝、扣件翻边、提手转轴和提举磨损能分别读出。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q33) · [1 ship_armory_bench](../../qa/evidence/sweep/ship/ship_armory_bench.jpg) · [2 ship_armory_rack](../../qa/evidence/sweep/ship/ship_armory_rack.jpg)

<a id="Q44"></a>

- [ ] **P2　Q44　维斯珀　玻璃市场 · 夹单近看只剩几条黑线**　本轮新增
  - 右侧三张纸几乎等长，笔画像尺子画的横杠，很难分出纸边和夹持点。
  - **复核**　贴近复核票据印刷层次、卷曲、夹头与杆件净空，保持英文票据。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q44) · [1 market_worktop](../../qa/evidence/sweep/vesper/market_worktop.jpg)

<a id="Q57"></a>

- [ ] **P2　Q57　镜岚　澄江府青窑埠 · 粮筐和鱼摊缺少取用痕迹**　本轮新增
  - 四筐谷物轮廓都是光滑球冠，已有颗粒在边沿读不出来。两块砧板的鱼近乎同形。
  - **复核**　贴近筐沿核对散粒、舀取凹痕与堆高，斜光下看鱼身湿印和现有刀痕。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q57) · [1 river_bulk](../../qa/evidence/sweep/jing/river_bulk.jpg) · [2 river_fish](../../qa/evidence/sweep/jing/river_fish.jpg)

<a id="Q67"></a>

- [ ] **P2　Q67　布吕梅尔　Belford · 排水箅旁落叶像一张印花**　本轮新增
  - 落叶在箅边齐切，杆底和槽口缺少翘起、卡住或跨过缝隙的叶片。
  - **复核**　贴地斜看遮挡、湿叶反光与流向沉积。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q67) · [1 00_belford_drain](../../qa/evidence/sweep/brumere/00_belford_drain.jpg)

<a id="Q75"></a>

- [ ] **P2　Q75　D1 · Dock Control　Aqua Club · 卡座像直立的一排长方砖**　本轮新增
  - 座垫缝和靠背等宽等深，扣点像小圆钉，皮面弯曲和坐压难以辨认。
  - **复核**　贴近卡座边沿侧看包边、拉扣凹陷、缝线和高频接触区。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q75) · [1 D1_aqua_table](../../qa/evidence/sweep/station/D1_aqua_table.jpg)

<a id="Q79"></a>

- [ ] **P2　Q79　M2 · Trade Canyon　Kessari Leaf · 吧台背后的彩色柱像矩形色样**　本轮新增
  - 饮品展示柱的彩色面和柱间黑色背板反差很大，支座、容器壁厚和内部结构不易辨认。
  - **复核**　斜角核对顶部和底托、液面、反光及台面投影。
  - [本轮改动与实机对照](../../qa/evidence/ad/index.html#Q79) · [1 M2_stop_02_reverse](../../qa/evidence/sweep/station/M2_stop_02_reverse.jpg) · [2 M2_tea](../../qa/evidence/sweep/station/M2_tea.jpg)


## E　模块重复与空间用途

沿同一条路线并排比较不同楼层、房间和城市，保留制式部件，改变使用状态。

<a id="Q10"></a>

- [ ] **P1　Q10　镜岚　主街像连续复制的同一小段**　上轮待复核
  - 树、灯、铺面与路心石板沿单一节拍延伸。树池、街口和店前的人流差别很少反映在地面。
  - **复核**　按路口、装卸区、茶摊和静巷检查布置逻辑，再对照常走路线与排水方向。 沿街截取连续三个街段，收起招牌后也能区分用途。道路仍留出通行视线。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q10) · [1 gallery](../../qa/evidence/sweep/../relief2/after/gallery.png) · [2 market](../../qa/evidence/sweep/../relief2/../../emitters/jing_after/market.png)

<a id="Q21"></a>

- [ ] **P1　Q21　空间站　餐桌和工作台的物件像按样板间摆放**　上轮待复核
  - 两桌咖啡壶、杯、立牌和汤碗的相对位置几乎一致。工作台笔筒和单支笔的位置也很规整。
  - **复核**　先区分刚摆台、用餐中、待收拾、正在工作几种状态。逐件检查摆放与手能触及的位置。 相邻两桌能辨认使用阶段，杯、票据和餐盘有对应关系，拾取与碰撞位置不变。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q21) · [1 booth](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/booth.jpg) · [2 supper](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/supper.jpg) · [3 drawing](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/drawing.jpg)

<a id="Q22"></a>

- [ ] **P1　Q22　空间站　街区整面墙按单层模版向上复制**　上轮待复核
  - 浅蓝楼的黑格框、窗外花坛和整列竖条跨层重现。俯视时整条街的同类楼形成长色带。
  - **复核**　区分设备层、住宅层、转换层和屋顶的功能，抽查连续五层的灯光、开合、遮阳与管线。 同一栋楼保持一致的材料与轴线，跨层能看出用途差异，远看不出现随机花窗。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q22) · [1 blocks](../../qa/evidence/sweep/../relief2/fronts/blocks.jpg) · [2 levels](../../qa/evidence/sweep/../relief2/fronts/levels.jpg) · [3 tower](../../qa/evidence/sweep/../relief2/fronts/tower.jpg)

<a id="Q27"></a>

- [ ] **P1　Q27　飞船与轨道　走廊两侧的维护状态像镜像复制**　上轮待复核
  - 沿走廊看，橙色锁扣、铜环和警示色带反复成对出现。近景锁扣有磨损，但很难看出哪些更常开。
  - **复核**　逐段核对检修编号、替换件、手触区和轨道油迹是否对应到实际功能，保留标准件布局。 玩家能区分常用门、应急门和刚换过的面板，状态标记不会遮住操作说明。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q27) · [1 cabin](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/cabin.jpg) · [2 jamb](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/jamb.jpg) · [3 release](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/release.jpg)

<a id="Q29"></a>

- [ ] **P1　Q29　飞船与轨道　驾驶舱 · 两张驾驶椅像摆在空场中央**　本轮新增
  - 座椅和控制台只占一小块，和侧舷之间隔着整片灰色地砖，侧边连到窗下的结构读不出来。
  - **复核**　从入口走到主驾，核对驾驶台的供电、固定基座和舷侧功能区能否接成整体。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q29) · [1 ship_bridge](../../qa/evidence/sweep/ship/ship_bridge.jpg) · [2 ship_bridge_entry](../../qa/evidence/sweep/ship/ship_bridge_entry.jpg)

<a id="Q31"></a>

- [ ] **P1　Q31　飞船与轨道　船长室与餐厅 · 重复的彩色书脊连倾斜顺序都相似**　本轮新增
  - 红、白、绿、橙、黑书组在几层书架和另一舱室重复，远看成彩条。
  - **复核**　并排看两处书架，检查书高、卷册、书挡、留空和磨损是否随藏书用途变化。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q31) · [1 ship_captain_books](../../qa/evidence/sweep/ship/ship_captain_books.jpg) · [2 ship_mess_shelf](../../qa/evidence/sweep/ship/ship_mess_shelf.jpg)

<a id="Q43"></a>

- [ ] **P1　Q43　维斯珀　六区塔楼 · 接待处和顶层连杂物都能重合**　本轮新增
  - 花盆、星图、灯、长凳、相机和杯子在不同街区几乎原位复用。
  - **复核**　隐去颜色和招牌后，检查能否从动线、桌上物和活动区分辨建筑用途。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q43) · [1 afterglow_lobby](../../qa/evidence/sweep/vesper/afterglow_lobby.jpg) · [2 brass_lobby](../../qa/evidence/sweep/vesper/brass_lobby.jpg) · [3 market_penthouse](../../qa/evidence/sweep/vesper/market_penthouse.jpg) · [4 gardens_penthouse](../../qa/evidence/sweep/vesper/gardens_penthouse.jpg)

<a id="Q63"></a>

- [ ] **P1　Q63　布吕梅尔　五城站台 · 行李和广告都停在同一位置**　本轮新增
  - 五站的椅子、箱子、广告与亮暗窗位置高度一致。
  - **复核**　遮住站名，检查是否能凭货运品类、当地公告和候车区认出港口或工厂城。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q63) · [1 00_belford_canopy](../../qa/evidence/sweep/brumere/00_belford_canopy.jpg) · [2 01_cinderwick_canopy](../../qa/evidence/sweep/brumere/01_cinderwick_canopy.jpg) · [3 02_verdant_canopy](../../qa/evidence/sweep/brumere/02_verdant_canopy.jpg) · [4 03_starminster_canopy](../../qa/evidence/sweep/brumere/03_starminster_canopy.jpg) · [5 04_capehaven_canopy](../../qa/evidence/sweep/brumere/04_capehaven_canopy.jpg)

<a id="Q74"></a>

- [ ] **P1　Q74　D1 · Dock Control　Vitals、Dynamo 与 Canopy · 三类设备的波形高度相似**　本轮新增
  - 仪器工作内容不同，折线、右侧数值区和键盘占比却高度相同。
  - **复核**　对照操作前后画面，分别判断生命体征、功率和生长状态能否从读数和曲线辨认。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q74) · [1 D1_vitals_control](../../qa/evidence/sweep/station/D1_vitals_control.jpg) · [2 D1_dynamo_control](../../qa/evidence/sweep/station/D1_dynamo_control.jpg) · [3 D0_canopy_control](../../qa/evidence/sweep/station/D0_canopy_control.jpg) · [4 D1_aqua_control](../../qa/evidence/sweep/station/D1_aqua_control.jpg)

<a id="Q76"></a>

- [ ] **P1　Q76　M2 · Trade Canyon　Meridian Exchange · 同一间工作室按固定楼层周期出现**　本轮新增
  - 一、八、十五层首间的双屏内容、椅子、书堆空位与桌上纸条相同。相似陈设也跨地标出现。
  - **复核**　按楼层并排看，检查使用状态、设备任务和窗向能否打破周期，同时保留统一装修标准。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q76) · [1 M2_tower_01](../../qa/evidence/sweep/station/M2_tower_01.jpg) · [2 M2_tower_08](../../qa/evidence/sweep/station/M2_tower_08.jpg) · [3 M2_tower_15](../../qa/evidence/sweep/station/M2_tower_15.jpg) · [4 R3_tower_04](../../qa/evidence/sweep/station/R3_tower_04.jpg)

<a id="Q85"></a>

- [ ] **P1　Q85　R4 · Tideglass　Pearl Locks、Coral Pier 和 Kelp Gardens · 导向点正反向都近乎同景**　本轮新增
  - 三个地点门架、白色台面、左右花架和远端拱门布局近似，主要靠字牌区分。
  - **复核**　按正常路线连续转场，遮住地名后核对是否有独立的候车、观景和种植设施。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q85) · [1 R4_stop_02_reverse](../../qa/evidence/sweep/station/R4_stop_02_reverse.jpg) · [2 R4_stop_03_reverse](../../qa/evidence/sweep/station/R4_stop_03_reverse.jpg) · [3 R4_stop_04_reverse](../../qa/evidence/sweep/station/R4_stop_04_reverse.jpg)

<a id="Q36"></a>

- [ ] **P2　Q36　飞船与轨道　货舱 · 储物架像按颜色分层陈列的样板**　本轮新增
  - 蓝箱、橙箱、油桶等距排在架上，与旁边成组捆扎的货箱缺乏同一种运输逻辑。
  - **复核**　沿货架检查小件的约束、取放空间、货号和缺件位置。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q36) · [1 ship_hold_supplies](../../qa/evidence/sweep/ship/ship_hold_supplies.jpg) · [2 ship_hold_crates](../../qa/evidence/sweep/ship/ship_hold_crates.jpg)


## F　植被、地貌与水岸

对照生长、冲刷、风积和踩踏方向，优先检查树根入土、岸边和沙雪过渡。

<a id="Q17"></a>

- [ ] **P1　Q17　布吕梅尔　逆光树冠的叶簇像扇面**　上轮待复核
  - 白桦两侧的大叶簇向外摊开，受光侧成整片黄，背面聚成暗团。
  - **复核**　检查叶片法线、双面透光和树冠内部遮蔽，并复拍风中状态。 绕树半圈，枝间透光连续，叶簇不会同时翻亮或翻黑。
  - [1 wood](../../qa/evidence/sweep/../relief2/../botany/brumere_after/wood.jpg)

<a id="Q41"></a>

- [ ] **P1　Q41　维斯珀　Ion Exchange 111 · 樱树盆景像插在圆垫上的纸花**　本轮新增
  - 树枝等粗直折，白花尖角突出，苔土和树根间缺少过渡。
  - **复核**　绕台观察枝杈分叉、锥度、花瓣透光和根颈入土，和空间站 R3 同款联查。
  - [1 market_suite_sakura](../../qa/evidence/sweep/vesper/market_suite_sakura.jpg)

<a id="Q52"></a>

- [ ] **P1　Q52　镜岚　太虚宫 · 溪流在直线上变成白帘**　本轮新增
  - 落水边缘等宽而平，水体与岸石间看不到分流和湿润过渡。
  - **复核**　斜角沿河移动，检查跌水口绕石股流、下游泡沫和湿岸的连续性。
  - [1 capital_shrine_rapids](../../qa/evidence/sweep/jing/capital_shrine_rapids.jpg) · [2 capital_brook](../../qa/evidence/sweep/jing/capital_brook.jpg)

<a id="Q53"></a>

- [ ] **P1　Q53　镜岚　村口 · 车辙和路肩像直尺裁出的道路**　本轮新增
  - 土路两条等距直辙一直延伸，部分路肩在矩形截面突然换到泥地。
  - **复核**　从野外走入村口，检查弯道、车辙宽度、草石覆盖和地面过渡。
  - [1 village_homes_walk](../../qa/evidence/sweep/jing/village_homes_walk.jpg) · [2 village_farm_roof](../../qa/evidence/sweep/jing/village_farm_roof.jpg) · [3 capital_road](../../qa/evidence/sweep/jing/capital_road.jpg)

<a id="Q54"></a>

- [ ] **P1　Q54　镜岚　浮月庄 · 菜田像十根并排的塑料半管**　本轮新增
  - 补拍地面视角能看见长条平滑黄绿表面，节缝清楚，叶片、泥土与畦沟反而难辨。
  - **复核**　在村口、田埂、低空检查垄沟、作物轮廓和缺苗处，保留耕作行列。
  - [1 village_farm_beds](../../qa/evidence/sweep/jing/village_farm_beds.jpg) · [2 village_farm_roof](../../qa/evidence/sweep/jing/village_farm_roof.jpg) · [3 atlas_0_farm_plain](../../qa/evidence/sweep/jing/atlas_0_farm_plain.jpg)

<a id="Q56"></a>

- [ ] **P1　Q56　镜岚　千愿古树 · 侧枝和树根像折管**　本轮新增
  - 根端形成棱柱，左侧粗枝在分叉处突然折转，树皮纹也在这里中断。
  - **复核**　沿树绕半圈，检查枝领、树瘤、树皮走向和根须入土。
  - [1 vows_clearing](../../qa/evidence/sweep/jing/vows_clearing.jpg) · [2 vows_branch](../../qa/evidence/sweep/jing/vows_branch.jpg)

<a id="Q65"></a>

- [ ] **P1　Q65　布吕梅尔　Copper Pines · 草根暴露交叉面片**　本轮新增
  - 画面中下沿可见相交的黑片和接近十字的阴影。
  - **复核**　绕草簇从俯视降到眼高，核对弯曲叶片、背光和贴地阴影，单独查近景。
  - [1 07_copper_pines_floor](../../qa/evidence/sweep/brumere/07_copper_pines_floor.jpg)

<a id="Q69"></a>

- [ ] **P1　Q69　D0 · Concourse　Canopy · 水培床像黑板插着几排绿针**　本轮新增
  - 细杆叶片在同一高度分叉，种植层压成纯黑，中央树干也像直插板面。
  - **复核**　查看定植孔、植株根颈、湿基质和生长灯的透叶光，检查围边有无根部遮挡。
  - [1 D0_canopy_beds](../../qa/evidence/sweep/station/D0_canopy_beds.jpg) · [2 D0_canopy_pods](../../qa/evidence/sweep/station/D0_canopy_pods.jpg) · [3 D0_canopy_interior](../../qa/evidence/sweep/station/D0_canopy_interior.jpg)

<a id="Q72"></a>

- [ ] **P1　Q72　D1 · Dock Control　Aqua Club · 珊瑚像彩色塑料分叉棒**　本轮新增
  - 玻璃后的粉蓝珊瑚等径分叉、末端圆球，前后排没有明显水深与粗糙度差。
  - **复核**　沿长窗移动，核对枝体分级、底床固定、远近衰减和玻璃反光。
  - [1 D1_aqua_reef](../../qa/evidence/sweep/station/D1_aqua_reef.jpg) · [2 D1_aqua_interior](../../qa/evidence/sweep/station/D1_aqua_interior.jpg)

<a id="Q81"></a>

- [ ] **P1　Q81　R3 · Cedar Rise　Sakura Hall · 樱花盆景的枝叶和土丘像纸模**　本轮新增
  - 主干由直管硬接，花瓣是尖角纸片，圆形树池内为光滑绿丘，与台面材质断层。
  - **复核**　和维斯珀樱树同角度检查。若按工艺摆件处理也要能看到连接、折痕和底座。
  - [1 R3_suite_09](../../qa/evidence/sweep/station/R3_suite_09.jpg) · [2 R3_suite_09_b](../../qa/evidence/sweep/station/R3_suite_09_b.jpg)

<a id="Q82"></a>

- [ ] **P1　Q82　R3 · Cedar Rise　Moonwell 附近 · 草地裸土呈大块平涂**　本轮新增
  - 桥下及主路侧出现平滑黄绿斑块，过渡范围大，边界和脚下使用方向关系弱。
  - **复核**　沿桥脚到草坪看树下阴湿区、通行带、贴地草簇和土色是否随环境变化。
  - [1 R3_garden367](../../qa/evidence/sweep/station/R3_garden367.jpg) · [2 R3_stop_01_reverse](../../qa/evidence/sweep/station/R3_stop_01_reverse.jpg) · [3 R3_garden393](../../qa/evidence/sweep/station/R3_garden393.jpg)

<a id="Q83"></a>

- [ ] **P1　Q83　R4 · Tideglass　Kelp Gardens · 旋转花架像一层层绿色多面球**　本轮新增
  - 近景能看见整列等大绿色块和白环交替，叶尖、生长方向和根部均不易读。
  - **复核**　绕过花架侧边，看叶丛是否有前后关系、架体承托和不规则空隙。
  - [1 R4_garden442](../../qa/evidence/sweep/station/R4_garden442.jpg) · [2 R4_stop_04_reverse](../../qa/evidence/sweep/station/R4_stop_04_reverse.jpg) · [3 R4_garden367](../../qa/evidence/sweep/station/R4_garden367.jpg)

<a id="Q86"></a>

- [ ] **P1　Q86　R5 · Ember Mesa　Dune Steps · 沙纹像等距印在地上的波浪线**　本轮新增
  - 横贯大块沙面的等宽橙色条纹经过道路和物件附近时仍近乎平行。
  - **复核**　沿沙面掠视，查风向、遮挡背风区、脚印、砂脊高低和靠路的沉积带。
  - [1 R5_garden464](../../qa/evidence/sweep/station/R5_garden464.jpg) · [2 R5_garden393](../../qa/evidence/sweep/station/R5_garden393.jpg) · [3 R5_stop_04](../../qa/evidence/sweep/station/R5_stop_04.jpg)

<a id="Q89"></a>

- [ ] **P1　Q89　R6 · Aurora Vale　Ice Chimes · 冰柱像底部套着圆角底座的蓝塑料管**　本轮新增
  - 近处立面几乎只剩宽色带，底部多边形斜面和雪地界线清楚，缺少冰层厚薄。
  - **复核**　逆光看透射、气泡、裂纹与根部堆雪，分开判断是否为人工装饰。
  - [1 R6_garden442](../../qa/evidence/sweep/station/R6_garden442.jpg) · [2 R6_garden393](../../qa/evidence/sweep/station/R6_garden393.jpg)

<a id="Q06"></a>

- [ ] **P2　Q06　维斯珀　高层花坛像一排相同的插枝**　改后对照
  - 上轮记录 · 长花坛的黄绿叶簇高度和间隔接近，土面是一条窄带。街面花坛的叶簇也集中在同一层。
  - **复核**　按受风、日照和水源划分成片的长势，保留缺株、露土和检修空间。 相邻三个花坛有可辨的种植节奏，叶片能追溯到土面，避免均匀撒满。
  - [1 close_ledge](../../qa/evidence/sweep/vesper/close_ledge.jpg) · [2 ledge](../../qa/evidence/sweep/../relief2/after/ledge.png) · [3 market_bed](../../qa/evidence/sweep/../relief2/../botany/vesper_after/market_bed.jpg)

<a id="Q18"></a>

- [ ] **P2　Q18　布吕梅尔　浪退后岸线像一条等宽黑带**　上轮待复核
  - 浅水下方可见较大的卵石，岸上却以同一粒径的黑碎石为主。退水处缺少渐变。
  - **复核**　对照涨落两帧，检查泥沙、露石和湿痕是否与水位历史对应。 水退后仍有湿痕，水下石块能延伸到岸上，同一路段有粗细分布。
  - [1 72](../../qa/evidence/sweep/../relief2/../../liquids11/brumere/after/lip/72.jpg) · [2 17](../../qa/evidence/sweep/../relief2/../../liquids11/brumere/after/lip/17.jpg)

<a id="Q24"></a>

- [ ] **P2　Q24　空间站　近看花草与背景树冠的复杂度落差大**　上轮待复核
  - 长椅后的大叶片像同色长条，低机位草地后方也有宽扁的叶面。远处果树的叶脉和透光丰富得多。
  - **复核**　先复测椅背距离下的叶片厚度、弯曲和背光，再对照远近模型。 坐姿和站姿都能读出叶片朝向，主叶脉与叶柄连续。
  - [1 bench](../../qa/evidence/sweep/../relief2/../surfaces/relief2_after/bench.jpg) · [2 lawn](../../qa/evidence/sweep/../relief2/../botany/park_after/lawn.jpg) · [3 orchard](../../qa/evidence/sweep/../relief2/../botany/park_after/orchard.jpg)


## G　载具、机械与动态反馈

用停机、启动、运行的同机位序列验证运动、发光和周围表面的反馈。

<a id="Q04"></a>

- [ ] **P1　Q04　维斯珀　从街道仰看，飞车底面缺少体积**　改后对照
  - 上轮记录 · 远处车底只剩灰面和几个白点，旧版街口近景也很难辨认推进器内壁。
  - **复核**　在相同灯光下追拍一辆车经过头顶，对比近、中、远模型及底面曝光。 接近和离开时能连续识别腹甲、推进口及其附近受光，没有整片突暗或突亮。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q04) · [1 vesper_base](../../qa/evidence/sweep/neon_after/vesper_base.png) · [2 vesper_base](../../qa/evidence/sweep/../relief2/after/vesper_base.png) · [3 street](../../qa/evidence/sweep/../relief2/../vesper_blocks/after/street.png)

<a id="Q26"></a>

- [ ] **P1　Q26　飞船与轨道　发动机点火时多个喷口变成相似白圆**　上轮待复核
  - 点火近景中几组喷口中心同时发白，外圈层次被光晕盖住。远处仅剩相近亮度的圆点。
  - **复核**　分开看点火、巡航和制动状态的喷口亮部、泛光和尾迹，确认压白发生在哪一层。 除最亮核心外还能看清喷口环，尾流与推力变化同步，低推力下能分辨内壁。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q26) · [1 ignition](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/ignition.jpg) · [2 chase](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/chase.jpg) · [3 rings](../../qa/evidence/sweep/../relief2/../phase8/emitter_review/rings.jpg)

<a id="Q39"></a>

- [ ] **P1　Q39　维斯珀　玻璃市场 · 列车车窗像复制的奶白方格**　本轮新增
  - 多节车厢的灰色剪影和亮窗排列近似，清晰度低于桥架。
  - **复核**　用静止和跟车视角各拍近中远三档，分开核对车窗、顶灯、座椅和远景替代模型。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q39) · [1 market_train](../../qa/evidence/sweep/vesper/market_train.jpg) · [2 market_rail](../../qa/evidence/sweep/vesper/market_rail.jpg)

<a id="Q70"></a>

- [ ] **P1　Q70　D0 · Concourse　Dry Dock 与机坪 · Pipit 风扇和外罩像塑料玩具**　本轮新增
  - 橙色厚圈、白色扇叶、黑色圆筒之间的大块纯色在近景特别突出。
  - **复核**　在工位和机坪同角度看叶片厚度、导流罩内壁、转轴、螺栓及检修缝。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q70) · [1 D0_stop_08_wide](../../qa/evidence/sweep/station/D0_stop_08_wide.jpg) · [2 D0_dry_dock_pipit](../../qa/evidence/sweep/station/D0_dry_dock_pipit.jpg)

<a id="Q73"></a>

- [ ] **P1　Q73　D1 · Dock Control　Dynamo · 涡轮看起来像单层扇形图标**　本轮新增
  - 叶片平直收向粉色圆心，叶根和轮毂之间几乎没有转接结构，外圈灯压过机械细节。
  - **复核**　侧向核对扭转、叶根、内圈间隙与支撑，运行时再查转动反馈。
  - [本轮改动与实机对照](../../qa/evidence/eg/index.html#Q73) · [1 D1_dynamo_turbine](../../qa/evidence/sweep/station/D1_dynamo_turbine.jpg) · [2 D1_dynamo_interior](../../qa/evidence/sweep/station/D1_dynamo_interior.jpg)


## H　远景、细节切换与边界

在固定视角下由近及远再返回，检查中尺度结构、雾和远景替代模型的交接。

<a id="Q03"></a>

- [ ] **P1　Q03　维斯珀　设备百叶在中景合成一整块青色**　改后对照
  - 上轮记录 · 画面中部大面积等距细横条只有同样的分段。紫色灯带边上也难辨材质起伏。
  - **复核**　按真实设备分仓，先检查后方空腔的明暗和灯带的侧向受光，再判断是否需要检修口。 远看仍有设备分段，斜向移动不出现条纹闪动，近看叶片背面有深浅。
  - [1 ledge](../../qa/evidence/sweep/neon_after/ledge.png) · [2 ledge](../../qa/evidence/sweep/../relief2/after/ledge.png)

<a id="Q08"></a>

- [ ] **P1　Q08　镜岚　远山出现斜格和纵向拉伸**　上轮待复核
  - 白水上方偏右的山谷出现规律斜纹。长街远景右上方的山壁纹理沿坡向拉长。
  - **复核**　已有坡面投影。先分别关闭远景纹理、法线细节和简化网格，找出周期来自哪一层。 在河面、长街、山脚三个距离缓慢转动镜头，山脊有层次，谷地没有规则格纹。
  - [1 60](../../qa/evidence/sweep/../relief2/../../liquids11/jing/after/whitewater/60.jpg) · [2 gallery](../../qa/evidence/sweep/../relief2/after/gallery.png)

<a id="Q16"></a>

- [ ] **P1　Q16　布吕梅尔　铁路两侧的草层突然消失**　上轮待复核
  - 高处看铁路线，左下方草丛过渡成整片灰绿地。桥右下可见斜向拼片。旧图待复测。
  - **复核**　沿列车和高架两个视角检查草层裁剪、地表颜色和远处覆盖率。 固定路径往返两次，草色不按相机距离成片消失，远坡不显露拼片。
  - [1 pass](../../qa/evidence/sweep/../relief2/../botany/brumere_after/pass.jpg) · [2 ridge](../../qa/evidence/sweep/../relief2/../botany/brumere_after/ridge.jpg)

<a id="Q55"></a>

- [ ] **P1　Q55　镜岚　金穗梯田 · 稻穗呈棋盘条纹**　本轮新增
  - 近处稻穗与地面色调接近，斜看和俯视都能辨认方格状纹路。
  - **复核**　沿田埂升高，分别隔离穗粒裁切、地表行纹与远近交接，复核移动画面。
  - [1 paddy_harvest](../../qa/evidence/sweep/jing/paddy_harvest.jpg) · [2 paddy_rice](../../qa/evidence/sweep/jing/paddy_rice.jpg) · [3 paddy_terrace](../../qa/evidence/sweep/jing/paddy_terrace.jpg)

<a id="Q61"></a>

- [ ] **P1　Q61　布吕梅尔　Rook Viaduct · 中距桥墩成为整片红直条**　本轮新增
  - 柱头到水线缺少中尺度变化，砖纹在远处消失后只读出长方体。
  - **复核**　由桥头移到对岸，核对收坡、柱基、砌筑分段和水痕在中景能否保留。
  - [1 05_rook_viaduct_bridge](../../qa/evidence/sweep/brumere/05_rook_viaduct_bridge.jpg) · [2 05_rook_viaduct_express](../../qa/evidence/sweep/brumere/05_rook_viaduct_express.jpg)

<a id="Q71"></a>

- [ ] **P1　Q71　D0 · Concourse　D0 与 D1 西街尽头 · 道路通向整片黑色**　本轮新增
  - 两层西侧约 450 米处都看不到尽端的材料或尺度，车像浮在黑色背景前。代码有封闭舱壁和碰撞。
  - **复核**　沿 z=199 正常步行复核端墙受光、板缝和停止线，检查正反走向，不按漏模处理。
  - [1 D0_end](../../qa/evidence/sweep/station/D0_end.jpg) · [2 D0_west477](../../qa/evidence/sweep/station/D0_west477.jpg) · [3 D1_west477](../../qa/evidence/sweep/station/D1_west477.jpg) · [4 D1_end](../../qa/evidence/sweep/station/D1_end.jpg)

<a id="Q78"></a>

- [ ] **P1　Q78　M2 · Trade Canyon　主路上空 · 楼脚和车道在蓝灰面上消失**　本轮新增
  - 高处看楼间是连片的蓝灰色，路缘与底商的关系难辨，和街面视角反差大。
  - **复核**　从街道升至 42 米，拆看雾、湿面反射及细节切换，核对墙脚和路缘有无连续的高度线索。
  - [1 M2_aerial1166](../../qa/evidence/sweep/station/M2_aerial1166.jpg) · [2 M2_aerial1312](../../qa/evidence/sweep/station/M2_aerial1312.jpg) · [3 M2_street1166](../../qa/evidence/sweep/station/M2_street1166.jpg)
