# REDSHIFT 真实感问题清单

> [最新分类清单](../sweep/complete.md) · [七层空间站与全地图巡检图](../../qa/evidence/sweep/index.html)　下文保留本轮之前的原始观察和截图。

第二轮只读检查。以下 28 项均待处理。点击机位名可看未调色原图。附图位于本地 QA 目录，单独发布此文档时需一并保留图片。

**建议先复现**　维斯珀与布吕梅尔窗内透视、镜岚船桨位置、空间站公告板遮挡。P0 优先复现明显的空间冲突，P1 影响主要视线或大面积材质，P2 局部精修。旧图及其他专项测试只能作为复测线索。单帧不能确认闪烁、光照时序或具体算法成因。

[实机对照](../../qa/evidence/relief2/index.html) · [图文清单](../../qa/evidence/relief2/review.html) · [网格统计](../../qa/evidence/relief2/triangles.csv)

## 跨地图检查

- **同一空间要有一致的透视**　重点在维斯珀和布吕梅尔的窗。先在正面和两个斜角复拍，再拆开检查反射、窗纸、窗框和室内投影。
- **光要能找到来源**　从镜岚的檐下、空间站卧室、飞船跃迁各取一个机位。锁定曝光，比较开关灯或遮挡变化前后的亮暗与颜色。
- **重复要符合用途**　建筑和设备可以遵循相同规格。检查真正会随楼层、受潮、维修和人流而变化的部位，避免逐窗随机换材质。
- **先排除遮挡和穿插**　先查船桨、公告牌、草石交界。对活动物件看完整运动周期，对静物核对玩家站位和视线。

## 维斯珀

先验证窗后空间，再检查高处和街面的材料。

- [ ] **P0　窗帘折到了窗底，灯像被拉长**
  - 看左图中央亮窗下方，垂直帘纹突然折成斜条。右边的灯像沿顶棚拖出了长轨。转角楼的蓝色工位也有镜像重复感。
  - **待查**　分别隐藏反射、窗帘和室内层，正对窗户和左右斜看各走一遍。
  - **验收**　横移两米时，灯在顶棚、帘在窗后，地板有独立的视差。转角两边的工位能接成一个空间。
  - [after/jamb](../../qa/evidence/relief2/after/jamb.png) · [after/glazing](../../qa/evidence/relief2/after/glazing.png)

- [ ] **P1　俯看平台只有深蓝色拼板**
  - 连续多层退台都显示近似的网格与固定点。大平台、检修面和室外露台的用途难以分辨。
  - **待查**　先给每块平台定用途，核对通道、门、管线、排水和雨后积水是否相连。
  - **验收**　俯视三层时能说出每层的用途和到达方式。保留通行净宽。
  - [after/terraces](../../qa/evidence/relief2/after/terraces.png) · [after/reactor](../../qa/evidence/relief2/after/reactor.png) · [after/ledge](../../qa/evidence/relief2/after/ledge.png)

- [ ] **P1　设备百叶在中景合成一整块青色**
  - 画面中部大面积等距细横条只有同样的分段。紫色灯带边上也难辨材质起伏。
  - **待查**　按真实设备分仓，先检查后方空腔的明暗和灯带的侧向受光，再判断是否需要检修口。
  - **验收**　远看仍有设备分段，斜向移动不出现条纹闪动，近看叶片背面有深浅。
  - [after/ledge](../../qa/evidence/relief2/after/ledge.png)

- [ ] **P1　从街道仰看，飞车底面缺少体积**
  - 远处车底只剩灰面和几个白点，旧版街口近景也很难辨认推进器内壁。
  - **待查**　在相同灯光下追拍一辆车经过头顶，对比近、中、远模型及底面曝光。
  - **验收**　接近和离开时能连续识别腹甲、推进口及其附近受光，没有整片突暗或突亮。
  - [after/vesper_base](../../qa/evidence/relief2/after/vesper_base.png) · [after/street](../../qa/evidence/relief2/../vesper_blocks/after/street.png)

- [ ] **P1　花槽灯把湿地面照成一片浅绿**
  - 花槽右下方的浅绿光斑盖住了砖缝和反射，离灯较远仍然很亮。旧图需复拍。
  - **待查**　分开对照灯带发光、间接光、湿砖和积水四层，锁定曝光。
  - **验收**　在雨前、雨中、雨后三个时刻，灯色有衰减，粗糙砖和水洼的反射宽度有区别。
  - [vesper_after/rain_walk](../../qa/evidence/relief2/../botany/vesper_after/rain_walk.jpg)

- [ ] **P2　高层花坛像一排相同的插枝**
  - 长花坛的黄绿叶簇高度和间隔接近，土面是一条窄带。街面花坛的叶簇也集中在同一层。
  - **待查**　按受风、日照和水源划分成片的长势，保留缺株、露土和检修空间。
  - **验收**　相邻三个花坛有可辨的种植节奏，叶片能追溯到土面，避免均匀撒满。
  - [after/ledge](../../qa/evidence/relief2/after/ledge.png) · [vesper_after/market_bed](../../qa/evidence/relief2/../botany/vesper_after/market_bed.jpg)

## 镜岚

近处先查船桨和岸线，远处先看山体。

- [ ] **P0　船桨疑似穿过船舷**
  - 左侧桨杆在红色舷板下方露出，看不见越过舷顶的支点。第 102 帧最明显。桨轴和船侧的中立姿态坐标也提示交叠风险。
  - **待查**　在船体局部坐标检查桨座和整次摆动的扫掠范围，连同桨叶的水面作用点一起核对。
  - **验收**　从船内外各看一个完整划桨周期，桨杆不穿板，支点固定，入水位置与水花一致。
  - [wake/102](../../qa/evidence/relief2/../../liquids11/jing/after/wake/102.jpg) · [wake/0](../../qa/evidence/relief2/../../liquids11/jing/after/wake/0.jpg) · [wake/60](../../qa/evidence/relief2/../../liquids11/jing/after/wake/60.jpg)

- [ ] **P1　远山出现斜格和纵向拉伸**
  - 白水上方偏右的山谷出现规律斜纹。长街远景右上方的山壁纹理沿坡向拉长。
  - **待查**　已有坡面投影。先分别关闭远景纹理、法线细节和简化网格，找出周期来自哪一层。
  - **验收**　在河面、长街、山脚三个距离缓慢转动镜头，山脊有层次，谷地没有规则格纹。
  - [whitewater/60](../../qa/evidence/relief2/../../liquids11/jing/after/whitewater/60.jpg) · [after/gallery](../../qa/evidence/relief2/after/gallery.png)

- [ ] **P1　侧窗和木框的清晰度不在同一层**
  - 近处墙面和木框能看到细纹，里面的黑色窗格和缝内陈设却一起发糊。
  - **待查**　分开对照纸后透光、实体格栅、闭窗图集和开窗室内。
  - **验收**　站在一至三米处，纸后陈设可柔化，朝向街道的格栅仍清楚且不闪。
  - [after/gable](../../qa/evidence/relief2/after/gable.png) · [after/house](../../qa/evidence/relief2/after/house.png)

- [ ] **P1　主街像连续复制的同一小段**
  - 树、灯、铺面与路心石板沿单一节拍延伸。树池、街口和店前的人流差别很少反映在地面。
  - **待查**　按路口、装卸区、茶摊和静巷检查布置逻辑，再对照常走路线与排水方向。
  - **验收**　沿街截取连续三个街段，收起招牌后也能区分用途。道路仍留出通行视线。
  - [after/gallery](../../qa/evidence/relief2/after/gallery.png) · [jing_after/market](../../qa/evidence/relief2/../../emitters/jing_after/market.png)

- [ ] **P1　屋檐下暗部层次丢失**
  - 白天门扇与灯笼在背阴面连成暗块，街面却很亮。夜间门口有暖光，二楼栏板几乎只剩剪影。
  - **待查**　锁定相机曝光，比较间接光、天空遮蔽和色调映射对同一扇门的贡献。
  - **验收**　从日照处走到檐下，红漆、木材和窗纸始终可辨，灯笼保留纸面纹理。
  - [after/house](../../qa/evidence/relief2/after/house.png) · [after/night](../../qa/evidence/relief2/after/night.png)

- [ ] **P2　岸边草梗与石头重叠**
  - 旧图下沿两块浅灰石上有数根草梗疑似从石面伸出，静帧无法排除前后遮挡。
  - **待查**　沿河岸横移，核对散布系统与石块占地、草根高度。
  - **验收**　近看根部落在石缝或土里，绕行时草茎不穿过实心石块。
  - [jing_after/banks](../../qa/evidence/relief2/../botany/jing_after/banks.jpg)

## 布吕梅尔

重点检查窗内外的透视关系，以及贴图里的旧阴影。

- [ ] **P0　一排窗出现两套透视**
  - 中间拱窗是一块近乎均匀的青黑色。右侧亮窗的斜线和外部格框交错，转角左窗的灯和帘布也有横向拖痕。
  - **待查**　固定同一扇窗的灯光状态，逐层隐藏反射和房间图，再从街口绕到正面。
  - **验收**　屋内物体相对外框有稳定纵深，暗窗仍能读出玻璃和外部天光。
  - [after/brume_iron](../../qa/evidence/relief2/after/brume_iron.png) · [after/brume_return](../../qa/evidence/relief2/after/brume_return.png)

- [ ] **P1　石窗套很清楚，砖面和台下阴影却发糊**
  - 拱石和邻近的砖缝看起来像两种清晰度。多个窗台下出现近似形状的黑带。
  - **待查**　单看无光照底色，再看实时遮挡与材质自带暗色，核对砖块的世界尺寸和纹理密度。
  - **验收**　斜光换向后投影方向随之变化，旧污迹留在原位，交界处没有重复黑边。
  - [after/brume_brick](../../qa/evidence/relief2/after/brume_brick.png) · [after/brume_underside](../../qa/evidence/relief2/after/brume_underside.png)

- [ ] **P1　黄铜扶手和黑铁圈像涂成同一色**
  - 左窗扶手呈连续褐条，深色铁圈难辨圆截面。右侧街灯很亮，金属上相应的亮点很弱。
  - **待查**　在固定位置切换路灯，检查本地光源覆盖、环境反射和金属粗糙度。
  - **验收**　横移时亮点沿圆截面移动，背光侧仍能区分黄铜、黑铁与漆面。
  - [after/brume_return](../../qa/evidence/relief2/after/brume_return.png) · [after/brume_rail](../../qa/evidence/relief2/after/brume_rail.png)

- [ ] **P1　铁路两侧的草层突然消失**
  - 高处看铁路线，左下方草丛过渡成整片灰绿地。桥右下可见斜向拼片。旧图待复测。
  - **待查**　沿列车和高架两个视角检查草层裁剪、地表颜色和远处覆盖率。
  - **验收**　固定路径往返两次，草色不按相机距离成片消失，远坡不显露拼片。
  - [brumere_after/pass](../../qa/evidence/relief2/../botany/brumere_after/pass.jpg) · [brumere_after/ridge](../../qa/evidence/relief2/../botany/brumere_after/ridge.jpg)

- [ ] **P1　逆光树冠的叶簇像扇面**
  - 白桦两侧的大叶簇向外摊开，受光侧成整片黄，背面聚成暗团。
  - **待查**　检查叶片法线、双面透光和树冠内部遮蔽，并复拍风中状态。
  - **验收**　绕树半圈，枝间透光连续，叶簇不会同时翻亮或翻黑。
  - [brumere_after/wood](../../qa/evidence/relief2/../botany/brumere_after/wood.jpg)

- [ ] **P2　浪退后岸线像一条等宽黑带**
  - 浅水下方可见较大的卵石，岸上却以同一粒径的黑碎石为主。退水处缺少渐变。
  - **待查**　对照涨落两帧，检查泥沙、露石和湿痕是否与水位历史对应。
  - **验收**　水退后仍有湿痕，水下石块能延伸到岸上，同一路段有粗细分布。
  - [lip/72](../../qa/evidence/relief2/../../liquids11/brumere/after/lip/72.jpg) · [lip/17](../../qa/evidence/relief2/../../liquids11/brumere/after/lip/17.jpg)

## 空间站

先解决视线被遮和光源关系不清，再判断哪些地方确实缺少陈设。

- [ ] **P0　立柱挡住了任务牌**
  - 一根深色立柱同时挡住了标题和四行任务。站在大厅正常阅读距离就能看到遮挡。此图来自近期灯光测试，需复拍。
  - **待查**　从大厅来路、任务交互点和两侧各看一次。核对 relay_interiors.gd 的公告板位置与建筑立柱是否重叠。
  - **验收**　在交互点及左右各一米处，标题和四行任务都能完整阅读。保留柱体承重关系。
  - [led_post/listings](../../qa/evidence/relief2/../surfaces/led_post/listings.jpg)

- [ ] **P1　卧室右墙有大面积孤立暗斑**
  - 床右侧浅色墙板上有一团边界明显的暗色，横跨多格，当前机位看不出对应的遮挡物。
  - **待查**　固定曝光，从相反方向看一次，逐个对照灯光遮挡、环境遮蔽和材质底色。
  - **验收**　暗区能对应到实际挡光物或墙体材质，相机前进时没有忽然浮现的黑斑。
  - [relief2_after/sleep](../../qa/evidence/relief2/../surfaces/relief2_after/sleep.jpg) · [relief2_after/room9](../../qa/evidence/relief2/../surfaces/relief2_after/room9.jpg)

- [ ] **P1　餐桌和工作台的物件像按样板间摆放**
  - 两桌咖啡壶、杯、立牌和汤碗的相对位置几乎一致。工作台笔筒和单支笔的位置也很规整。
  - **待查**　先区分刚摆台、用餐中、待收拾、正在工作几种状态。逐件检查摆放与手能触及的位置。
  - **验收**　相邻两桌能辨认使用阶段，杯、票据和餐盘有对应关系，拾取与碰撞位置不变。
  - [relief2_after/booth](../../qa/evidence/relief2/../surfaces/relief2_after/booth.jpg) · [relief2_after/supper](../../qa/evidence/relief2/../surfaces/relief2_after/supper.jpg) · [relief2_after/drawing](../../qa/evidence/relief2/../surfaces/relief2_after/drawing.jpg)

- [ ] **P1　街区整面墙按单层模版向上复制**
  - 浅蓝楼的黑格框、窗外花坛和整列竖条跨层重现。俯视时整条街的同类楼形成长色带。
  - **待查**　区分设备层、住宅层、转换层和屋顶的功能，抽查连续五层的灯光、开合、遮阳与管线。
  - **验收**　同一栋楼保持一致的材料与轴线，跨层能看出用途差异，远看不出现随机花窗。
  - [fronts/blocks](../../qa/evidence/relief2/fronts/blocks.jpg) · [fronts/levels](../../qa/evidence/relief2/fronts/levels.jpg) · [fronts/tower](../../qa/evidence/relief2/fronts/tower.jpg)

- [ ] **P1　道路和门前铺地缺少使用分区**
  - 车位、人行道、店门口和树池附近的铺地相近。常行走的线路在地面上缺少线索。
  - **待查**　先核对车轮、脚步、清扫和排水会集中在哪些带状区域，再检查材质的反光与磨耗。
  - **验收**　低角度看能区分车辙、店前和墙根，雨后水迹能找到低点与出水方向。
  - [fronts/row](../../qa/evidence/relief2/fronts/row.jpg) · [fronts/avenue](../../qa/evidence/relief2/fronts/avenue.jpg) · [fronts/jamb](../../qa/evidence/relief2/fronts/jamb.jpg)

- [ ] **P2　近看花草与背景树冠的复杂度落差大**
  - 长椅后的大叶片像同色长条，低机位草地后方也有宽扁的叶面。远处果树的叶脉和透光丰富得多。
  - **待查**　先复测椅背距离下的叶片厚度、弯曲和背光，再对照远近模型。
  - **验收**　坐姿和站姿都能读出叶片朝向，主叶脉与叶柄连续。
  - [relief2_after/bench](../../qa/evidence/relief2/../surfaces/relief2_after/bench.jpg) · [park_after/lawn](../../qa/evidence/relief2/../botany/park_after/lawn.jpg) · [park_after/orchard](../../qa/evidence/relief2/../botany/park_after/orchard.jpg)

## 飞船与轨道

重点看强光变化和设备的工作状态，保留飞船本身的设计秩序。

- [ ] **P1　强光跃迁时舱内反应不够明确**
  - 窗外从暗星空变成大面积亮线和白色中心，仪表台前沿、杯架和窗框的亮度变化相对小。这几张不是严格配准的连续帧。
  - **待查**　锁定机位重放充能、跃迁、退出三个阶段，单独检查仪表台漫反射、金属反光及自动曝光。
  - **验收**　能在舱内看到光脉冲的来向和衰减，恢复过程连续，仪表文字全程可读。
  - [emitter_review/charge](../../qa/evidence/relief2/../phase8/emitter_review/charge.jpg) · [emitter_review/jump](../../qa/evidence/relief2/../phase8/emitter_review/jump.jpg) · [emitter_review/approach](../../qa/evidence/relief2/../phase8/emitter_review/approach.jpg)

- [ ] **P1　发动机点火时多个喷口变成相似白圆**
  - 点火近景中几组喷口中心同时发白，外圈层次被光晕盖住。远处仅剩相近亮度的圆点。
  - **待查**　分开看点火、巡航和制动状态的喷口亮部、泛光和尾迹，确认压白发生在哪一层。
  - **验收**　除最亮核心外还能看清喷口环，尾流与推力变化同步，低推力下能分辨内壁。
  - [emitter_review/ignition](../../qa/evidence/relief2/../phase8/emitter_review/ignition.jpg) · [emitter_review/chase](../../qa/evidence/relief2/../phase8/emitter_review/chase.jpg) · [emitter_review/rings](../../qa/evidence/relief2/../phase8/emitter_review/rings.jpg)

- [ ] **P1　走廊两侧的维护状态像镜像复制**
  - 沿走廊看，橙色锁扣、铜环和警示色带反复成对出现。近景锁扣有磨损，但很难看出哪些更常开。
  - **待查**　逐段核对检修编号、替换件、手触区和轨道油迹是否对应到实际功能，保留标准件布局。
  - **验收**　玩家能区分常用门、应急门和刚换过的面板，状态标记不会遮住操作说明。
  - [relief2_after/cabin](../../qa/evidence/relief2/../surfaces/relief2_after/cabin.jpg) · [relief2_after/jamb](../../qa/evidence/relief2/../surfaces/relief2_after/jamb.jpg) · [relief2_after/release](../../qa/evidence/relief2/../surfaces/relief2_after/release.jpg)

- [ ] **P2　深蓝舷窗近景只读出一条横向亮带**
  - 掠过船头时几块深蓝面板的亮带几乎接成一条。机库里能看到顶灯反射，轨道近景却很难区分镀膜玻璃与深色金属。
  - **待查**　确认设计上哪些区域是玻璃。用同一角度分别在机库、地球边缘和背光侧查看环境反射。
  - **验收**　能凭反射变化区分玻璃、密封条与涂层。背光时仍保留少量环境色，避免整条统一提亮。
  - [emitter_review/flyby](../../qa/evidence/relief2/../phase8/emitter_review/flyby.jpg) · [emitter_review/parked](../../qa/evidence/relief2/../phase8/emitter_review/parked.jpg) · [emitter_review/wing](../../qa/evidence/relief2/../phase8/emitter_review/wing.jpg)
