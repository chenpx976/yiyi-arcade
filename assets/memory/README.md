# 森林记忆屋素材

设计参考：[MapleStory 官方论坛的 Match Cards 图文指南](https://forums.maplestory.nexon.net/discussion/24011/maplestory-mini-games-omok-and-memory-cards)。提取怪物卡面、幻想冒险环境与有边框的游戏面板作为设计方向；本项目没有下载或嵌入该游戏的图像、音频或界面资源。

`creatures.png` 和 `forest.png` 通过内置 image_gen 工具生成，然后复制到本目录。卡牌以 4 × 2 图集读取；未修改生成图像。所有卡框、粒子、翻牌、描边和结算界面由 Godot 实时绘制。

`flip.wav`、`match.wav`、`miss.wav`、`win.wav` 是本项目用正弦波及包络合成的短音效，未引用外部音频。

## creatures.png 最终提示词

Create a production game sprite atlas for a mobile fantasy memory matching card game. Exactly EIGHT different original cute forest monsters in a precise uniform 4 columns by 2 rows grid on transparent background, each sprite centered in its equal cell with 18% empty padding, fully separated. Row 1 left to right: orange spotted mushroom creature with creamy face; mint green jelly blob with a leaf sprout; round lavender bat with tiny wings; peach pink piglet with a flower. Row 2: teal snail with a golden spiral shell; small golden owl with round glasses; blue fuzzy yeti with little horns; brown acorn creature with a leaf cap. Premium cozy 2D Korean fantasy RPG illustration, polished hand painted sprite art with warm dark brown outlines, soft cel shading, lovable expressive little faces, richly detailed but readable at 64px. All characters face forward or three quarter forward, same scale, strong different silhouettes, no card borders, no UI, no letters, no text, no watermarks, no scenery. Landscape 2:1 sprite sheet, transparent RGBA.

## forest.png 最终提示词

Create a beautiful production background illustration for a portrait mobile fantasy memory card minigame called forest memory lodge. Cozy nostalgic 2D Korean fantasy RPG environment, hand-painted storybook game art with clean organic outlines, richly layered mint and emerald forest, huge ancient tree trunks framing BOTH extreme sides, little orange mushroom houses and ferns clustered at bottom corners, soft cream golden sunlight and floating tiny pollen, faint hanging string lanterns in upper corners. IMPORTANT composition: center 70 percent is calm softly lit pale sage clearing with low detail where a 4x4 card board and UI will be overlaid by code; leave central area empty. Top center also clear for a title. Bottom has grass and moss platforms. Soft atmospheric depth, magical adventurous and cheerful, elegant warm muted palette, high quality detailed illustrated edges, no characters, no text, no UI panels, no cards, no logos. Vertical portrait 2:3 composition. Opaque full background.


## 104 种共享角色卡池

保留原有 16 种角色，新增 `maple-01.png` 至 `maple-11.png` 共 11 张 4 × 2 透明图集（88 种角色）。全部通过内置 image_gen 重新绘制，采用圆润、友好、可爱的造型，没有下载官方游戏贴图。最终逐图提示词、角色顺序、英文选角名称见 [maple-prompts.json](maple-prompts.json)。此前偏凶的候选图未用于项目。

选角参考 [MapleStory 经典怪物列表](https://mapleclassic.wiki/wiki/Monsters) 与 [MapleStory 怪物表](https://maplestorywiki.github.io/MonsterTable/)，包括早期冒险岛的水灵、蘑菇、蜗牛、海洋怪物、玩具、猫狮、雪人和企鹅等。中文名称使用项目内易读短名。

`scripts/data/monster_catalog.gd` 统一管理稳定编号、名称、图集裁切、相似轮廓分组及随机选角，供记忆配对和 Tap Match 共同使用。`tools/build_monster_regions.gd` 只分析原图的透明通道，生成 `scripts/data/monster_portraits.gd` 的主角色边界，排除邻格残片，原始 PNG 不做修改。

每局按轮廓分组选角，避免仅换色的近似怪物同时出现；记忆配对每种两张，Tap Match 每种以三张为组。角色不会增加单关牌数。记忆续玩从存档恢复角色编号及位置，旧版 16 角色存档继续有效。

运行 `tools/capture_monster_catalog.gd` 可重新渲染 104 种角色总览和两款游戏的手机截图，输出位于 `docs/screenshots/monster-*.png`。
