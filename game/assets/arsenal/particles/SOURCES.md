# Weapon particles

Four unmodified, 2D alpha masks from [Kenney Particle Pack 1.1](https://kenney.nl/assets/particle-pack) by Kenney Vleugels. The [Godot mirror](https://github.com/Calinou/kenney-particle-pack/tree/master/addons/kenney_particle_pack) provided the PNGs. The original [CC0 dedication](LICENSE.txt) is included. The materials supply color, timing and orientation at runtime.

| File | In-game use | Git blob |
| --- | --- | --- |
| muzzle_03.png | Side ports and maul exhaust | `b529fafdd9d0f6ad79ac86c29e6281ec0d572104` |
| smoke_05.png | Muzzle gas and delayed floor dust | `4a77199d4ddab9d6482d8285ed3cd962983d8ffa` |
| spark_04.png | Branches under procedural arcs | `6eaf328696ec8640571a69318b6211223c14224e` |
| scorch_02.png | Blast marks and broken ground | `e0554e3f8f75a4e9ed0991695dbca1304c02d39c` |

## Design references

These references informed the original Godot implementation. No models, animations, sounds or code were imported from the games or example projects.

- [Lab Zero animation talk](https://www.gdcvault.com/play/1020971/Animation-Bootcamp-Fluid-and-Powerful) and [God of War combat discussion](https://blog.playstation.com/2022/10/04/game-developers-explain-what-makes-god-of-war-2018s-combat-tick/) informed anticipation, readable contact poses and secondary motion. The rig holds a hit pose while the target responds along the strike direction.
- [ozz-animation foot IK](https://github.com/guillaumeblanc/ozz-animation/blob/master/samples/foot_ik/sample_foot_ik.cc) and [Godot Trail System](https://github.com/OBKF/Godot-Trail-System) informed the leg and ribbon work. Feet blend between the gait and a local stance. The blade samples its actual travel between updates.
- [Bungie first-person animation](https://gdcvault.com/play/1022297/The-Art-of-First-Person) and [Godot procedural recoil](https://github.com/vi4hu/godot-procedural-recoil) informed per-weapon impulse timing and grip placement.
- [PlatinumGames on Bayonetta 2 effects](https://www.platinumgames.com/official-blog/article/6690), [2XKO's parry feedback](https://2xko.riotgames.com/en-gb/news/game-updates/whats-new-in-alpha-lab-2/) and [ReeBoo's Godot effects](https://github.com/reeboolabs/reeboo-stylized-vfx-free) informed the short contact flash, longer trails and distinct parry silhouette.
