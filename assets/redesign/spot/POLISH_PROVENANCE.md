# 2026-12-01 新增画境

工具：本会话原生 `image_gen.imagegen`，工具未披露具体模型版本。四张 1536×1024 PNG 原样复制；未用外部素材、已有 IP 或人工画圈装饰替代差异。原创 AI 生成素材随项目分发，生成工具条款适用；不声称 CC0 或独立版权保证。保留原图，运行时 shader 只混合标定的真实物件区域，屏蔽生成编辑导致的其他画面漂移。导入开启 mipmaps。

生成目录：`/Users/color/.codex/generated_images/01a23088-673f-7bd1-8cc5-404224868324/`。

## greenhouse_base.png

来源 `exec-a5658f80-654c-4587-a126-1f405a3cf995.png`。

完整提示词：

> Create one premium hand-painted gouache storybook illustration for a spot-the-difference game, landscape 1536x1024 3:2. A beautiful sunlit greenhouse potting studio after rain, jade glass roof, warm honey wood, copper pipes, a lush garden outside, soft sophisticated textures, richly atmospheric but large readable uncluttered objects. Composition DISTINCT from a cottage or observatory: view diagonally into a greenhouse, central wooden workbench, terracotta floor. Six visually separated focal objects: top LEFT a large round wall clock with two simple black hands; upper middle a red watering can resting on a shelf; upper RIGHT a hanging wicker basket holding three large yellow pears; lower LEFT on a stool a large blue ceramic pot holding a single red tulip flower; middle RIGHT a folded purple gardening glove on the bench; lower CENTER foreground an open empty wooden seed tray with three compartments. All six objects should be large, entire and well separated, suitable for object removal/replacement edits, no labels or text, no watermarks, no humans. Add subtle botanical details elsewhere but keep the six focal objects unobstructed. Art book quality, harmonious natural daylight and beautiful original scene, no graphic circles or game UI.

## greenhouse_edit.png

来源 `exec-d0075cbd-aaca-4337-bb29-dc166df7ed6c.png`；输入为 greenhouse_base 的上述原始生成文件。

完整提示词：

> Image 1 is the exact edit target, a spot-the-difference illustration. Preserve canvas 1536x1024, framing, perspective, lighting and positions; all pixels outside the following six objects must remain visually identical. Make six large meaningful object changes in same gouache style: 1 clock at upper left: rotate the long clock hand to point straight down to six, preserving short hand and clock; 2 red watering can on shelf: REMOVE the entire arched handle ABOVE its lid, leaving red can body and long spout unchanged and showing greenhouse glass behind the removed handle; 3 hanging basket upper right: replace all three yellow pears with three bright RED APPLES with round apple silhouettes; 4 red tulip flower at left: replace ONLY the red blossom with a large golden yellow sunflower with dark brown central disk, preserving stalk and pot; 5 purple gloves on right bench: replace the gloves with one small garden hand trowel with a wooden handle and blue-gray metal blade resting diagonally in same footprint; 6 empty three-compartment seed tray foreground: place a small terracotta nursery pot with TWO broad green seedling leaves in the central compartment. No circles, no outlines, no labels. These are physical object differences, not symbolic decoration. Keep exact object positions and all other details unchanged.

## snow_post_base.png

来源 `exec-2557cbba-da69-47d8-93fd-f238c076ed52.png`。

完整提示词：

> Premium original gouache storybook spot-the-difference illustration, landscape 1536x1024 3:2. A cozy snowy alpine postal railway platform at sunset, no humans, no text, no numerals, no watermark, no UI. Distinct cinematic outdoor composition: timber postal hut at left, snowy mountains and a curving railway track behind, amber lamp light, powder blue shadows, russet wood, warm cream highlights. Arrange six large uncluttered objects spread across image: upper LEFT near hut door a dark metal wall lantern with clearly visible warm flame; upper CENTER a large wooden cuckoo-clock-like triangular birdhouse with a single ROUND entry hole mounted on a post; upper RIGHT a chunky red and white striped windsock horizontal on its own pole against the pale sky; lower LEFT foreground a wooden bench holding a large CLOSED teal suitcase; lower CENTER foreground a red wooden sled with an EMPTY tan wicker basket on top; middle RIGHT near track a friendly snowman wearing a broad RED wool scarf and black top hat. All six focal objects entire, well separated and readable, no overlap, logical perspective. A few fir trees, snowdrifts, mail parcels on ground, railway tracks curving into distance. Beautiful painterly high-end illustrated travel postcard, textured brushwork. No signage or symbols. Make objects large enough for easy smartphone recognition.

## snow_post_edit.png

来源 `exec-28cc2b5e-26ca-4d10-9f27-fb4a3b86d48e.png`；输入为 snow_post_base 的上述原始生成文件。

完整提示词：

> Image 1 is exact edit target for spot-the-difference. Preserve original canvas 1536x1024 and ALL composition, positions, lighting and other pixels as closely as possible. Make exactly SIX object changes, in same exquisite gouache style: (1) upper left lantern: extinguish the flame and make interior dark blue-gray, keeping frame and exterior light on wall unchanged; (2) wooden birdhouse: change ROUND entry hole to a clearly SQUARE hole of same size, leave house unchanged; (3) upper right windsock: remove all RED stripes, making the whole windsock warm cream-white with its physical fabric shading and shape preserved; (4) suitcase on bench: REMOVE the brown arched handle at top of suitcase, leaving suitcase body unchanged; (5) empty basket on red sled: put two large green fir cones and a red wool mitten inside the basket protruding above rim, keep basket and sled unchanged; (6) snowman: replace its black tall top hat with a blue knitted winter beanie with a large cream pompom, leave entire snowman's face and red scarf unchanged. No labels, no symbolic markings, no circles. All other objects and pixels unchanged.

## 实际审阅

全部 24 处（旧场景 12 + 新场景 12）用规则热点驱动 shader 和点击命中，JSON 坐标供审阅。新图生成符合物体替换/出现/消失要求。夜间、花房、雪地各自有不同布局和轮廓线索；不是相同图重排或换色。新增内容在第 7–10 轮，前六轮映射未改。

- 花房 0：长针右上 / 向下；1：水壶顶部提手有 / 无；2：梨 / 苹果，形状和色彩双线索；3：郁金香 / 向日葵，花瓣轮廓明显；4：手套 / 园艺铲；5：育苗格空 / 有幼苗。区域包含两个状态的完整变化部分，花瓣与叶片不会被矩形截断。
- 邮站 0：灯笼亮 / 灭；1：圆 / 方入口；2：条纹 / 素色风向袋；3：箱提手有 / 无；4：空篮 / 松果与手套；5：礼帽 / 针织帽。最小源区为提手约 98×49 像素，320 点窗口放大后为约 41×20 逻辑点，触点扩大到至少 44×44；可以比较实物轮廓而非寻找一两个像素。
- 所有未激活热点在 A/B 中使用同样的图源状态，热点外共同使用 base，不把全幅生成偏差当作额外答案。
- 真实 GPU 截图证据见 `docs/polish/spot-captures/round-07.png` 至 `round-10.png`、`detail-9-*.png`、`detail-10-*.png`；脚本逐一点击两图中的热点验证可解。无需先用提示才能拖动到这些区域。
