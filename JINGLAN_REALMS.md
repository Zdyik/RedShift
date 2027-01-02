# 镜岚 · 洞天福地

[打开 60 个机位的对照页](镜岚洞天福地实机对照.html)　[播放一分钟实机短片](qa/evidence/jing_realms/Realms.mp4)　[查看 15 个镜头的缩略图](qa/evidence/jing_realms/preview.jpg)

## 游览路线

按 M 打开山河志，选择左侧宗门下方的洞天，或直接按对应的字母键。按同一个键可以取消标记。标记只给方向和相对高度。按 R 御剑，空格升高、Ctrl 下降、Shift 加速。按 N 切换时辰。三处都在原有连续地图内。

| 标记 | 地点 | 位置与高度 | 建议看法 |
| --- | --- | --- | --- |
| Z | 照花洞 | 凌霄剑宗以东，高出绛京地面 429 米 | 从南面靠近，看桃花、倒悬的岩锥、垂藤和亭后的山。升高绕开亭顶，穿过岩窗后，在另一侧回望暮光 |
| X | 叠玉泉 | 百草丹谷以西，高出澄江府地面 335 米 | 先俯看十二池的浅滩与钙华边，再贴水看分段越过池沿的水幕、日光与薄汽。落在浅池里能踩到池床 |
| L | 悬星台 | 摘星阁以东，高出雁回关地面 445 米 | 从塔侧斜看石璧厚度，透过中心圆孔看山。按 N 到夜间，星尘沿断璧上方流动 |
| 6 | 太虚宫 | 绛京上方，主岛 345 米 | 从两翼与后岛之间看链环、铜钟和红绸。沿主岛东泉下方飞出，能看到水流的分股和雾羽 |

## 环境设计

照花洞借用了山中修行居所的意象，借洞口取景，在同一地形上容纳迎光的桃树和背光的岩檐。[《成语典》洞天福地](https://dict.idioms.moe.edu.tw/idiomView.jsp?ID=-1478&la=0&webMd=2)

叠玉泉取材于真实石灰岩地貌、瀑布和泉群，悬星台把中空玉璧放大成可以穿行的分段石构。古塔、灯阵、断裂和星河是镜岚的原创组合。[黄龙风景名胜区](https://whc.unesco.org/en/list/638)　[大都会艺术博物馆的玉璧馆藏讲解](https://www.metmuseum.org/fr/audio-guide/7330)

远处岩壁和松林参考山峰、林冠及深谷相互穿插的层次。最远地形采样间距由 64 米收至 32 米，高画质远林的淡出区间为 2,310 至 2,860 米。向阳面保留暖色岩脊，背阴面加深林地。长焦下仍能看到个别山肩的折线，普通画质保留简化植被。[黄山](https://whc.unesco.org/en/list/547)　[武陵源](https://whc.unesco.org/en/list/640/)

## 实测与局限

- 太虚宫四道主索改为悬链线排列的 206 个锻铁环，八个锚座和二十只铜钟。环孔保留几何空隙，钟与绸随风摆动。主链按静态载重曲线布置，不会因角色踩踏实时变形。206 处环孔检测与 412 次双侧环壁检测通过。角色仍受自身碰撞体宽度限制。
- 七处浮岛瀑布和五处丹谷山泉共用新的出水与风漂逻辑。普通档 16 股，高画质 32 股。近端有湿岸、闭合水束和飞沫，下段逐渐化雾，局部侧视仍能看到成束流线。水流采用预计算浅水场与实时弹道，没有模拟下方地面受水。叠玉泉的水幕、浅水光纹和天空反光由几何与着色表现，水位固定。
- 三个新地点本轮最终烘焙通过 7,102 条射线检查。检查覆盖岩窗、断璧、亭基、落脚面、125 棵树和 1,054 处可见池水采样。池床最大实测深度约 0.31 米。旧宗门路线两档各 1,584 条检查、高画质空中巡路 46,170 段、远山拼缝 65 个采样与 726 个插值探针通过。
- 共 11 张生成参考图、51 个高画质改前机位、60 个高画质改后机位、60 个普通画质机位。全部 182 张图片路径与 231 次对照模式切换通过脚本检查。生成图仅作参考。9 个补拍视角没有改前画面。改前改后的机位和时辰一致，活动云层、飞禽、风向和花瓣的位置可能不同。
- 实机短片从 Godot 4.8 Forward+ 逐帧输出，1,600 × 900，1,800 帧，30 帧每秒，无声。完整解码和 15 段中间帧抽查通过。0 秒看远山，4 秒看太虚宫，8 秒看链环，12 秒看瀑布，20 秒进照花洞，32 秒到叠玉泉，44 秒后看悬星台与夜色。

### 连续帧开销

本机 RTX 5070 Ti Laptop GPU，1,600 × 900 高画质，固定机位各 150 帧。数值为引擎报告的单帧 GPU 时间，单位为毫秒。它不包括完整的 CPU 和加载时间，也不代表其他设备的帧率。此次对照中叠玉泉最重。

| 机位 | 中位数 | 第 90 百分位 | 第 99 百分位 |
| --- | ---: | ---: | ---: |
| 长焦远山 | 12.65 | 13.12 | 13.41 |
| 主链近景 | 16.61 | 17.34 | 18.91 |
| 六岛与瀑布 | 16.67 | 17.02 | 17.22 |
| 照花洞内 | 17.53 | 18.00 | 18.74 |
| 叠玉泉全景 | 25.95 | 26.69 | 27.22 |
| 悬星台夜景 | 17.61 | 18.17 | 18.71 |

## 复测与重建

烘焙脚本会重写 `game/worlds/jing/materials/vale0.res` 至 `vale2.res`，末尾可以加 `-- 0`、`-- 1` 或 `-- 2` 只更新一处。外观和碰撞应同时验收。实拍命令覆盖改后图片，请保留已有改前留样。短片脚本写入 `qa/evidence/jing_realms/flight.mjpeg`，按 30 帧每秒转码至 BT.709。

```text
godot --headless --path game -s res://tests/bake_hidden_vales.gd
godot --headless --path game -s res://tests/jing_vale_contacts.gd
godot --headless --path game --fixed-fps 60 -s res://tests/jing_vale_marks.gd -- photo
godot --headless --path game -s res://tests/jing_tethers.gd
godot --headless --path game -s res://tests/jing_cataracts.gd
godot --headless --path game -s res://tests/jing_ridge_relief.gd
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_realms.gd -- photo quality=high
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_realms.gd -- base
godot --path game --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_realms_film.gd -- photo quality=high
```

## 十一张生成参考图及原始提示词

### [照花洞 · grotto](qa/evidence/jing_realms/reference/grotto.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Fly toward a vast freestanding, irregular stone arch suspended in a lake of clouds. An island with an open grotto, a jagged rounded natural karst window through it. Through the hole one sees another mountain. Light shaft at an angle, a weathered tiny Chinese hexagonal pavilion sitting inside on the floor of the cave with pink flowering peaches and hanging wisteria, wind pines on top. Dark vertical grotto sides frame a luminous sky through the arch, layers of embedded rock plates, mossy green ledges and dangling roots. Shot from slightly above the cave floor just outside the island.

### [桃坞 · petals](qa/evidence/jing_realms/reference/petals.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Looking from within a high secret window through a karst mountain, dark roof of wet stalactites and hanging rooted vines overhead, luxuriant mature twisted peach blossom trees surround a little Chinese tea pavilion near a stone path on a moss-covered ledge, wind-blown pale pink petals and sunshafts. A sea of cloud and the bright sky glinting beyond through the mouth of the grotto. Secret garden of the immortals.

### [叠玉泉 · pools](qa/evidence/jing_realms/reference/pools.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Elevated oblique view of a secret hanging spring of the immortals. Mesmerizing layered turquoise pools, like Huanglong travertine calcium rimstone terraces, many arresting irregular softly scalloped cream mineral lips spilling thin ripples of flow down asymmetrically stepped clear jade shallows. Form a compact cluster of about eight overlapping natural pools at different heights on a cliff surrounded by small mossy crags and pine, a roofed tea pavilion higher to one side. A sea of clouds glimmers beyond. Low morning light.

### [泉沿 · rim](qa/evidence/jing_realms/reference/rim.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Ground level closeup of jade clear thermal water in a shallow pool on a mountaintop. A convoluted cream and honey colored calcite rim, water beads and spilling foam, wet rough dimpled surface with fine laminations in the pale stone, water-caustics on the edges, ferns and white flowers. Ripples mirror swaying leaves and sky. A thread of vapor. The edge drops into clouds.

### [悬星台 · star](qa/evidence/jing_realms/reference/star.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Close aerial view of a vast ancient broken bi disc of weathered blue-grey carved stone and narrow gold channels standing vertically at an angle, pieces physically suspended in a near circle, a round luminous moon seen through its center at blue hour. Ancient Chinese astronomical observatory on a wind-scoured isolated peak. A miniature seven-story Chinese pagoda to the side dwarfed by the age and scale of this relic. Concentric stone ring and carved bronze track containing seven small glowing spheres. Craft, lichen, silhouettes, gravitas, not science fiction, no modern ruin.

### [星河 · night](qa/evidence/jing_realms/reference/night.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. A night photograph at a Daoist stargazing sanctuary at the top of a dark rocky mountain. A river of thousands of small stars and pale turquoise glowing dust arcs high across a huge broken stone halo, floating astrolabe pieces, deep navy night sky, a few warm pinpricks of lantern light in the pavilions. Dreamlike milky way, elegant and restrained.

### [锁链 · links](qa/evidence/jing_realms/reference/links.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. A close sidelong view of an ancient chain crossing an immense void above the clouds from one floating Chinese temple island to another higher island. Huge dark, heavily forged interlocking oval links alternate at right angles, heavy catenary silhouette, weathered gilded bronze collars and carved octagonal granite mooring piers. Two patinated old Chinese bronze bells on short drop chains, frayed narrow faded vermilion prayer silks in crosswind. Crisp metal close in front, sunlight clipping only the rub marks. An imperial pagoda distant.

### [泉眼 · source](qa/evidence/jing_realms/reference/source.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Right at the source of a spectacular waterfall on a mythical Chinese mountain, where the clear stream accelerates around broken outcrops of mossy dark granite and fern, before flying in a broken sheet of glass-like water over the precipice and spraying white foam around ledges over an abyss of cold blue air. No human artifacts.

### [飞瀑 · falls](qa/evidence/jing_realms/reference/falls.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Telephoto looking sideways across two tall waterfalls spilling off separate flying islands. Broken mossy rock lips, clear curved incoming tongue darkening to aquamarine, sunlit white water shears into a lacework of many slender streams of different width, feather-thin downwind spray and bottomless drift evaporating into a luminous white cloud bank with an extremely subtle partial rainbow. Show the source and the full vertical passage of water together, pavilion and pine on top for scale.

### [远山 · range](qa/evidence/jing_realms/reference/range.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. Midday in a huge valley from a high monastery. A long serrated range of real Huangshan and Wulingyuan style vertical granite ribs recedes over 5 km into silvery atmospheric perspective. Densely pine-forested folds, staggered triangular talus fans, light glancing across sunlit mineral ribs contrasting with shady gullies, thin wedges of cloud cling in the saddles only. Natural contrast, strong sideways sunlight, tiny ancient pavilion on shoulder.

### [云海 · isles](qa/evidence/jing_realms/reference/isles.png)

Create one extraordinary location reference for Jinglan, an original Chinese Xianxia open world. Wide 16:9 composition. A believable, breathtaking live action landscape photograph, cinematic natural light, heavy ancient materials, real microtexture, soft atmospheric depth, restrained physically plausible color. No people, type, borders, panels, game UI, graphic design, painted illustration, concept art brushwork, or cartoon. A real Chinese landscape at the very last crimson light through haze. A hidden garden on a chain of floating islands. The silhouette of three heavily eroded masses, one of them with a natural cave-window large enough to fly through, above a flowing sea of mist. Trees, bell towers and thick suspended chains with wind bells. Trails of amber shrine lights across the gorge. Shards of rock visibly separated and suspended at different heights. Sun cutting through empty space.
