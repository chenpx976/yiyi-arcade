# 森林记忆屋素材

设计参考：[MapleStory 官方论坛的 Match Cards 图文指南](https://forums.maplestory.nexon.net/discussion/24011/maplestory-mini-games-omok-and-memory-cards)。提取怪物卡面、幻想冒险环境与有边框的游戏面板作为设计方向；本项目没有下载或嵌入该游戏的图像、音频或界面资源。

`creatures.png` 和 `forest.png` 通过内置 image_gen 工具生成，然后复制到本目录。卡牌以 4 × 2 图集读取；未修改生成图像。所有卡框、粒子、翻牌、描边和结算界面由 Godot 实时绘制。

`flip.wav`、`match.wav`、`miss.wav`、`win.wav` 是本项目用正弦波及包络合成的短音效，未引用外部音频。

## creatures.png 最终提示词

Create a production game sprite atlas for a mobile fantasy memory matching card game. Exactly EIGHT different original cute forest monsters in a precise uniform 4 columns by 2 rows grid on transparent background, each sprite centered in its equal cell with 18% empty padding, fully separated. Row 1 left to right: orange spotted mushroom creature with creamy face; mint green jelly blob with a leaf sprout; round lavender bat with tiny wings; peach pink piglet with a flower. Row 2: teal snail with a golden spiral shell; small golden owl with round glasses; blue fuzzy yeti with little horns; brown acorn creature with a leaf cap. Premium cozy 2D Korean fantasy RPG illustration, polished hand painted sprite art with warm dark brown outlines, soft cel shading, lovable expressive little faces, richly detailed but readable at 64px. All characters face forward or three quarter forward, same scale, strong different silhouettes, no card borders, no UI, no letters, no text, no watermarks, no scenery. Landscape 2:1 sprite sheet, transparent RGBA.

## forest.png 最终提示词

Create a beautiful production background illustration for a portrait mobile fantasy memory card minigame called forest memory lodge. Cozy nostalgic 2D Korean fantasy RPG environment, hand-painted storybook game art with clean organic outlines, richly layered mint and emerald forest, huge ancient tree trunks framing BOTH extreme sides, little orange mushroom houses and ferns clustered at bottom corners, soft cream golden sunlight and floating tiny pollen, faint hanging string lanterns in upper corners. IMPORTANT composition: center 70 percent is calm softly lit pale sage clearing with low detail where a 4x4 card board and UI will be overlaid by code; leave central area empty. Top center also clear for a title. Bottom has grass and moss platforms. Soft atmospheric depth, magical adventurous and cheerful, elegant warm muted palette, high quality detailed illustrated edges, no characters, no text, no UI panels, no cards, no logos. Vertical portrait 2:3 composition. Opaque full background.
