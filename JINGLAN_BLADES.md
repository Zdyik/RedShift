# 镜岚 · 镇岳仙剑

[看 42 个机位的改前改后](镜岚仙剑实机对照.html)　[看 48 秒实机跟拍](qa/evidence/jing_blades/Immortals.mp4)　[查看九张参考图](qa/evidence/jing_blades/reference)

## 看哪几处

- [凌霄剑宗 · 悬剑](qa/evidence/jing_blades/after/guard.png)　放大看双翼间露出的殿门、玄钢中脊上的七颗金钉和护手铜底的浅压纹。转到背面，仍能看见镂空、线脚和青玉。旧版整面青光已撤，刃口保留一线冷光。悬剑仅轻微起伏和偏转。
- [三峰 · 镇山剑](qa/evidence/jing_blades/after/trinity.png)　山门、殿前和三座峰顶共七柄，峰顶的剑格更宽、翼尖更高。七座八角剑台共用一批几何实例，带分层石座、铜箍、压榫和七个独立凸形碰撞体。
- [问剑崖 · 封印](qa/evidence/jing_blades/after/seal.png)　主剑穿过原有铜环和锁链。两对配剑高低错列，内外剑尖相差 17 米。近看主剑的铜格、两股交叉握带和凹槽，远看剑阵和山脊的层次。
- [御剑 · 掠水](qa/evidence/jing_blades/after/ride.png)　刃尖两侧的金线回折，剑格末端收薄。尾迹从两翼各自引出，随转向更新，停剑后消失。实拍隐藏人物并用固定路径驱动游戏内御剑效果，人物、操控和战斗规则保持原样。

## 实拍与边界

9 张生成图用于设计轮廓、色调和金工，图像未贴进场景。下方记录本轮生成工具的完整提示词。对照页可以切换参考与实机、改前改后、普通与高画质以及单看实机，按 Z 可放大。改前和改后机位与时辰一致，云、飞禽、树和悬剑的动画相位可能不同。

短片由 Godot 4.8 Forward+ 在 1600 × 900 下逐帧输出。共 12 段，1440 帧，固定 30 帧每秒，无声。片长与输出帧率不能用来判断实际游戏帧率。镜头从三峰进入山门，在第 16 秒看悬剑护手，第 28 秒到问剑崖，第 36 秒起看御剑和尾迹。

画面仍有可辨的手工建模痕迹。金线和青玉边界比较规整，御剑护手朝向太阳时金边会偏亮。刃面由实体折面、场景光和按视角变化的辅助高光共同表现。青玉云絮为表面着色，剑气是受控的刃光与小光点。镇剑碰撞保留主体与翼部的近似外形，装饰线和孔隙未逐面碰撞。悬剑高于步行路线，未增加战斗或拾取交互。

## 复核记录

| 项目 | 结果 |
| --- | --- |
| 三款凌霄剑模 | 悬剑 9,718 三角面，峰顶与山门剑各 9,646 三角面。每款一个实体表面。各款退化面和反向面均为 0。左右翼的三条检测线均依次穿过实体、窗口、实体 |
| 问剑崖 | 普通与高画质分别 64,788 和 83,780 个顶点，双翼镂空、主刃槽、配剑高度差、封印和台阶碰撞检查通过 |
| 玩家御剑 | 14,136 三角面，单个实体表面。两翼通孔、静止、收剑、30 / 60 / 120 / 240 帧的尾迹、跨 512 米坐标原点切换和传送检查通过 |
| 宗门原有环境 | 三座宗门共 252 级踏面，两档各 1,584 次路线射线检测，29,160 段空中巡查检查通过。两档昼夜和云层检查通过 |
| 画面与对照 | 42 张改前、42 张改后高画质、42 张改后普通画质、9 张参考，共 135 张。对照页 168 次模式切换及图片路径检查通过。成片完整解码并抽查每段中间帧 |
| 退出提示 | 普通画质首次拍完 42 张时，进程退出报告 2 个对象和 1 个资源未释放。开启详细日志后，局部 12 个机位和完整 42 个机位各复跑一次，均未再现，原因未定位 |

## 复测入口

在项目根目录用本机 Godot 4.8 控制台程序运行。静态回归用下列脚本分别替换 SCRIPT。重新烘焙只需要宗门编号 0，会重写凌霄剑宗的资源。画面脚本会覆盖对应的实拍目录，改前留样请保留。

```text
godot --headless --path game -s res://tests/SCRIPT.gd
godot --headless --path game -s res://tests/bake_peak_sects.gd -- 0
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_blades.gd -- photo quality=high
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_blades.gd -- base
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_blades_film.gd -- photo quality=high
```

静态回归包括 `jing_sacred_jian`、`jing_sword`、`jing_rider_sword`、`jing_summit_weather`、`jing_temple_relief`、`jing_orders` 和 `jing_peak_routes`。高画质路线检测给 `jing_orders` 加 `-- photo quality=high`。影片脚本写入临时文件 `qa/evidence/jing_blades/flight.mjpeg`，导出时使用 30 帧每秒和 BT.709。

## 生成参考与原始提示词

### [剑格 · guard](qa/evidence/jing_blades/reference/guard.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Close-up, front three-quarter view. The guard dominates the composition. Two interlocking swept blades on each side like fierce falcon wings, stepped Chinese thunder pattern fretwork, deep split between outer spikes. An angular lozenge of carved translucent celadon in the centre is inset in a pointed black and gold setting. Shallow mossy mountain temple courtyard background, clarity in darks. Show the base of the blade, the bronze ends of the guard, a black cord wrapped handle.

### [悬剑 · court](qa/evidence/jing_blades/reference/court.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Sacred sword levitating vertically with point down over a round bronze ceremonial pavement, clear of the ground, in front of the dark entrance to a timber monastery, front on, narrow 85mm lens. Entire sword visible from sculpted dark jade pommel to the sharp tip just above the stone. Steel blade with contrasting planes. A few pinpoints of backlit flecks, thin cool air motion like a strand of incense drifting, intense calm, cold sunlight between pillars. Hero weapon, no other weapons.

### [开刃 · steel](qa/evidence/jing_blades/reference/steel.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Extreme macro with shallow background, nearly the entire image shows the blade only, running obliquely across the frame. Two honed razor glints running along the silver edges, a recessed blood groove beside a blued steel blade ridge bordered by thin gold thread. Real subtle rippling weld seams and dark flowing steel figuring, fine hand polish parallel to the edges, small angular gold inlay cloud ornament at taper. Metal catches alternating hard window light and dark reflections.

### [剑首 · tang](qa/evidence/jing_blades/reference/tang.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Macro of the hilt against a near-black monastery doorway. Long supple near-black Chinese silk cord crossed tightly over a handle, end in multiple turned gold and gunmetal fittings, pierced architectural arrowhead-shaped pommel with small dark jade suspended in the empty centre of its intricately etched lozenge frame. Fine worn edges on the bronze, hair-thin scratches, and dark residue in recesses. Pommel dominates the composition.

### [夜光 · night](qa/evidence/jing_blades/reference/night.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. A very low angle close view of the singular imposing levitating spirit sword at night, against Ming-era dark red pillars of a monastery, lanterns in distance. A glacial silver reflection runs up the cutting edge of the gleaming dark blade, seven tiny stars in a recessed groove beneath the sharp golden guard. Tiny specks catch the light, one moonlight arc of drifting vapour, restrained. Photographically credible metal even in deep shadow.

### [三峰 · trinity](qa/evidence/jing_blades/reference/trinity.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Wide long-lens vista of a colossal Chinese cultivation sect on pine covered mountain summits. Exactly three towering bronze-and-cold-steel swords embedded point DOWN in different mountain peaks. All three have distinct crisp angular strongly forked quillons, spearheaded pommels, long dark shafts, narrow sharp sunlight running down their length. The central one is tallest and most regal, the two side swords are subordinate. They stand guard over a majestic temple, stone entrance stairs between pine trees under high clouds. Grand and intimidating.

### [问剑崖 · seal](qa/evidence/jing_blades/reference/seal.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. A low view from the ancient forecourt of a Chinese monastery. One huge solitary guardian sword stands vertical, buried point down with a formidable massive blade. Giant ritual bronze armillary ring behind it and huge supporting chains drawn taut to rock anchors. Monument framed by karst cliffs, tiled temple roofs and thin clouds. The blade towers over the roofs. Its almost black facets reflect a silver edge of bright sky.

### [剑阵 · host](qa/evidence/jing_blades/reference/host.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. Realistic grand ancient sword shrine along the floor of a misty Chinese mountain gorge, disciplined ranks of ancient daoist ceremonial swords thrust into the rocks at differing angles, a strong vertical rhythm with hazy separation. Sharp gold tips and forest of slim upturned wing-shaped sword guards with traditional openwork and blackened metal, dominant monumental blade with fetters in the far distance. Cold morning sidelight and ancient dark stone steps, no theatrical light beams.

### [御剑 · ride](qa/evidence/jing_blades/reference/ride.png)

A cinematic photograph of a sublime ancient Chinese immortal straight double-edged jian in the original xianxia world Jinglan. Sacred, severe, forbidding authority and dangerous precision. No cartoon styling, Western broadswords, neon, flames, ornate clutter or plastic ornament, no typography, no people. Long, strictly axial mirrored facets, deep ink-blue blued steel, narrow glint of honed silver edges, small stone-jade green accents and intricate worn gold wire inlays on dark patinated bronze. Winged guard forged in the manner of an ancient Chinese ritual bronze altar with long sharp upturned wingtips and physical pierced openings. Physically realistic hard sidelight, truthful reflections, museum-quality detail, 16:9 wide landscape, full-bleed, one shot only. An exquisite long flying sword hovering horizontally above rolling cloud banks over a Chinese mountain range. Clean long tapered tip toward lower left and an ornate hilt with a black silk herringbone wrap and a dark jade pommel toward upper right. Entire weapon close enough to fill frame, no crop. A pair of very thin trailing silver streamlines above the clouds. No rider.
