# 维斯珀 · 道路碰撞

[市区实机录像](qa/vesper/roads/vesper_impacts.mp4) · [路网说明](VESPER_INTERCHANGES.md) · [场景测试](game/tests/vesper_road_impacts.gd)

## 在游戏里观察

从玻璃市集落点向北走到轨道下的路口，在人行道上等信号灯。路人会随灯过街。车有机会发现行人时会减速让行，安全距离不足时才会撞上。正常车流继续遵守红绿灯、转弯预约和匝道让行规则。

录像里专门缩短了初始车距，侧撞时让两车都从停止线以内起步，过街测试则给了车辆一次穿越红灯的通行权。这些布置只在测试场景生效。车速变化、撞击时刻、人物抛距和扣血都由游戏计算。

## 从研究到实现

### 判断撞得多重

两辆车同向行驶时，速度表上的数值不能直接代表撞击强度。以 50 km/h 的后车为例，前车同向开 45 km/h，正追尾的接近速度只有 5 km/h。前车停住，接近速度就达到 50 km/h。两车质量相同且先忽略转动，后一种情形可用于变形和反弹的相对动能是前者的 100 倍。

游戏先求接触点速度，把车身转动产生的局部速度也算进去。取接触法线 n 从甲车指向乙车，以 c 表示沿 n 的正接近速度。分离中的车辆仅消除重叠。偏心碰撞通过力臂改变角速度。公式依据 [Baraff 刚体动力学讲义](https://www.myphysicslab.com/develop/docs/Baraff_Siggraph_97_Course_Notes.pdf) 和 [Box2D 接触求解说明](https://box2d.org/posts/2024/02/solver2d/)。

```text
有效逆质量 K = 1/m甲 + 1/m乙 + (r甲 × n)²/I甲 + (r乙 × n)²/I乙
法向冲量 J = (1 + e) × c / K
速度变化 Δv = ±Jn / m
角速度变化 Δω = ±(r × Jn) / I
```

甲乙双方分别承受大小相等、方向相反的冲量。之后计算切向摩擦，摩擦冲量上限取法向冲量的 31%。用碰前碰后的平动及转动动能差驱动车身变形、碎屑和声音。低速保险杠碰撞的回弹较明显，较高速度发生永久变形后，回弹比例会下降。参见 [SAE 低速碰撞试验](https://saemobilus.sae.org/papers/vehicle-restitution-response-low-velocity-collisions-931842) 和 [追尾碰撞数据研究](https://saemobilus.sae.org/papers/a-supplemental-analysis-selected-two-vehicle-front-rear-collisions-nass-cds-2013-01-0223)。

### 能否及时停住

反应期间继续前进，刹车后还要消耗制动距离。简化平路估算为 v × 反应时间 + v² / (2 × 减速度)。路面积水会改变可用附着力。[美国联邦公路管理局湿路制动资料](https://highways.fhwa.dot.gov/safety/speed-management/guidelines-use-variable-speed-limit-systems-wet-weather/chapter-2-driver)

游戏中不同驾驶员的制动响应延迟为 0.32–0.565 秒，代表带辅助制动的未来车队。紧急减速度按路面含水量从 8.1 降到 5.25 m/s²。以 15 m/s 车速和 0.46 秒延迟计算，理论停车距离从干地约 20.8 米增加到湿地约 28.3 米。这些数值用于游戏调校，现实驾驶需要考虑实际车辆和道路条件。

### 行人怎么飞出和落地

行人受撞分为首次接触、抛起、撞地或撞墙、滑行和恢复几个阶段。矮车头倾向把人带上引擎盖，高而平的车头更多向前推。角色当时的移动方向、车头高度、有效质量和是否擦到角落，都会影响抛射。参见 [SAE 行人抛射模型](https://saemobilus.sae.org/papers/throw-model-frontal-pedestrian-collisions-2001-01-0898)、[行人抛距与摩擦](https://saemobilus.sae.org/papers/physics-throw-distance-accident-reconstruction-930659) 和 [IIHS 车头形状与行人受伤研究](https://www.iihs.org/research-areas/pedestrians-and-bicyclists)。

主角与路人共享伤害曲线。游戏将低于 2.6 m/s 的轻微冲击设为不扣血，较重撞击按修正后的速度平方逐渐增加损失。落地和撞墙按新接触面的法向速度单独结算。持续挤压有去重保护。主角生命清零后保留完整摔落过程，停稳后在附近检查过净空与地面的步行区恢复。伤害曲线只用于游戏平衡。真实重伤风险还受年龄等因素影响，参见 [AAA Foundation 行人撞击速度研究](https://aaafoundation.org/research/impact-speed-pedestrians-risk-severe-injury-death/)。

## 车型与范围

| 车型 | 设定载重后质量 | 全长 | 车身肩线高度 |
| --- | ---: | ---: | ---: |
| MICA 出租车 | 1,740 kg | 4.60 m | 0.906 m |
| LANCET 跑车 | 1,430 kg | 4.55 m | 0.781 m |
| PACKET 货运厢车 | 2,910 kg | 5.34 m | 1.064 m |
| KARST 四驱车 | 2,350 kg | 4.86 m | 1.102 m |
| VIGIL 行政轿车 | 2,010 kg | 5.16 m | 0.906 m |
| PEBBLE 城市小车 | 1,110 kg | 3.79 m | 0.815 m |
| TRESTLE 工程车 | 3,180 kg | 5.54 m | 1.117 m |
| ARDEN 旅行车 | 1,810 kg | 4.94 m | 0.921 m |
| NEST 微型面包车 | 1,280 kg | 3.67 m | 0.966 m |
| HATCHET 肌肉车 | 1,780 kg | 4.98 m | 0.927 m |
| CIRRUS 双座超跑 | 1,370 kg | 4.74 m | 0.754 m |
| BRANT 跨界车 | 1,980 kg | 4.56 m | 1.003 m |
| ORIEL 商务接驳车 | 2,520 kg | 5.36 m | 1.040 m |
| RIME 冷藏货车 | 3,620 kg | 5.55 m | 1.142 m |
| GANTRY 电力抢修车 | 3,290 kg | 5.44 m | 1.129 m |
| FEN 拉力掀背车 | 1,340 kg | 4.036 m | 0.875 m |
| REGENT 长轴礼宾车 | 2,580 kg | 5.53 m | 0.969 m |
| PIP 双座微型车 | 905 kg | 3.065 m | 0.818 m |

质量为虚构车型的调校值，尺寸来自[车辆模型](game/scripts/vesper/motor_body.gd)。主角与路人的等效质量取 78 kg。涉事车辆在车流里保留最深处的局部凹陷和漆面损伤，车辆从远处车流中退场后不永久存档。

- 主角周围 92 米内建立底盘与座舱实体，包括镜头背后的车。车流规划每秒更新 20 次，物理帧独立检测。外圈继续以原路网规则运行。停在充电位的车使用固定碰撞体。PACKET、RIME 和 GANTRY 的货箱或工具柜独立分层。梯架和小附件没有单独模拟。
- 路面、高架和匝道使用实际高度和坡度分层。车辆采用受道路约束的平面刚体响应，有侧滑、偏航和短时制动，停稳后恢复路线。没有车身翻滚、底盘解体或逐零件软体模拟。
- 人物采用碰撞胶囊和关节姿态。起飞、滑行和墙面阻挡使用物理运动，没有为每块骨骼创建独立刚体。

## 城区实测

同一段路上，出租车从 29 米外以 11 m/s 接近，在距主角脚下约 1.43 米处停车，未扣血。跑车从 13 米外以 15 m/s（54 km/h）接近，制动后依然撞上。这里的距离从车身中心量起，速度均为制动前初速。

| 录像时间 | 场景 | 结果 |
| --- | --- | --- |
| 0 秒 | 减速让行 | 行人让开后车辆重新起步 |
| 3.9 秒 | 工程车追尾小车 | 前车从静止被推至约 8.03 m/s，双方车体受损 |
| 6.9 秒 | 路口侧撞 | 两车中最大偏航约 35.7° |
| 10 秒 | 路人过街 | 一次撞击，起飞到停下共约 9.71 米 |
| 13.9 秒 | 主角受撞，路侧视角 | 脚部最高离地约 1.07 米，腾空和滑行合计约 17.03 米，生命从 100 降到 43.25 |
| 19.7 秒 | 主角受撞，跟随视角 | 重跑同一组初始条件，落地停稳后起身，重新交还控制 |

在同一初速度下单独测试滑行，水平方向 13 m/s，竖直向上 3.8 m/s，干地总位移 17.92 米，湿地 22.19 米。路网独立运行 180 秒，通过约 181 万次车辆配对检查。

## 验证入口

在项目的 game 目录下用 Godot 4.8 运行下列脚本。录像里的数值会随路面含水量略有差别。

| 测试 | 重点 |
| --- | --- |
| [碰撞公式](game/tests/vesper_impulse.gd) | 18 款车两两组合及三个接触偏移，共 972 组，另测侧撞、相对行进、擦碰、匝道、分层和穿透 |
| [主角](game/tests/vesper_pedestrian.gd) | 轻碰、干湿抛距、撞墙、生命清零与复苏 |
| [路人](game/tests/vesper_commuters.gd) | 信号灯、受撞、起身、重定位与加载 |
| [碰撞特效](game/tests/vesper_crash_fx.gd) | 声道和碎片上限、实际落地与回收 |
| [完整城区](game/tests/vesper_road_impacts.gd) | 录制时每秒输出 30 帧，启动参数见下方 |
| [路网回归](game/tests/vesper_mobility.gd) | 车流、路口预约、上下层分离和坡面轮胎接地 |
| [性能](game/tests/vesper_motion.gd) | 1080p 关闭垂直同步，沿人行道接近斑马线，按北向绿灯完成跨区冲刺 |


在 game 目录下录制城区测试时，可将 godot 替换为本机的 Godot 4.8 可执行文件。省略 `--write-movie impacts.avi` 可只跑验证。

```
godot --resolution 1600x900 --windowed --fixed-fps 30 --disable-vsync --write-movie impacts.avi --script res://tests/vesper_road_impacts.gd -- review film
```

录像经过剪辑和排序。脚本会按拍摄顺序打印每段的起始帧。
