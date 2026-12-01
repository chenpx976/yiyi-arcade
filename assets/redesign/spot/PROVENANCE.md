# 找不同原画与来源

2026-12-01，使用本会话原生 `image_gen.imagegen` 工具生成。工具没有披露具体模型版本。四张原始生成文件原样复制进本目录；不使用第三方插画、角色或品牌。生成原画为项目原创 AI 素材，随项目分发；不声称第三方 CC 或公有领域授权。生成工具服务条款适用，仓库代码许可证不自动代表生成图有独立版权保证。

所有画面 1536×1024；每对图使用共享底图与另一张生成图中的六个局部区域混合。`spot_pair.gdshader` 仅在规则给定的矩形内改变像素，边缘 0.006 UV 羽化；非激活区域严格共用底图。A/B 的装饰存在与否按轮次交替，包含“物件消失”和“物件出现”。热点坐标保存于 `hotspots.json` 与 `ClassicSpotRules`；shader 接收同一组坐标，避免美术与点击判定漂移。命中在屏幕空间扩展到至少 44×44 点，仍取最近目标；图像本身保持等比。

## tea_house_base.png

来源文件：`exec-dd7ee81b-fac3-4df8-a3ac-657f3e337899.png`

原始提示词：

> Create a premium hand-painted editorial puzzle illustration, landscape aspect ratio 3:2, no text, no borders, no watermark. A cozy coastal botanical tea cottage on a stone quay, refined gouache watercolor storybook style, warm apricot sunlight, muted teal sea, sage foliage, terracotta and buttery yellow, crisp beautifully composed readable shapes, not childish clipart. Frontal wide scene: cottage fills middle and left, arched teal door at x40% y60%, a large plain cream circular sign mounted on wall centered x25% y30%; a quiet large rectangular teal shutter at x58% y36%; foreground terracotta flowerpot centered x17% y72% with green leaves; small sailboat at x82% y65% with cream triangular sail; roof weather vane pole at x68% y15% with a simple plain cream pennant; large round cream cafe table at x58% y80% with a small empty plate. Background sea and distant hills, a sleeping ginger cat beside door, flowers along edges, a few books, beautifully lit stones. Keep the circular sign, shutter face, sail, pennant, plate and terracotta pot front simple and unobstructed so small decorative emblems can be added precisely later. Full bleed composed scene, all important objects visible, no humans.

## tea_house_edit.png

来源文件：`exec-3c35dd07-43ce-43d8-8978-749bd274c1ec.png`；输入为 tea_house_base 原始生成文件。

原始提示词：

> Image 1 is the exact edit target for a spot-the-difference puzzle. Preserve its composition, all positions, perspective, lighting, every other pixel as closely as possible. Make ONLY these six large readable local object changes, painted in precisely the same beautiful textured gouache style: (1) add a large elegant teal teapot silhouette painted on the blank round cream wall sign at x24% y31%, wholly inside the sign; (2) add a large terracotta red heart-shaped wooden ornament centered on the teal closed shutters at x60% y40%, wholly inside the shutters; (3) add a broad teal horizontal stripe across the interior of the cream pennant at top x73% y9%, leave flag shape unchanged; (4) add a broad cream painted wavy stripe around the front of the large terracotta pot at x16% y79%, wholly on pot surface; (5) add a broad terracotta diagonal stripe painted on the large cream boat sail at x86% y47%, leave boat and sail shape unchanged; (6) add two ripe yellow lemons with a single dark green leaf on the empty plate centered x60% y71%. Nothing else changes. Do not move, scale, crop or redraw the composition. Landscape 1536x1024 matching original.

## observatory_base.png

来源文件：`exec-efd1e37a-45dd-40ae-8b81-09c676b718ab.png`

原始提示词：

> Premium spot-the-difference puzzle background, 1536x1024 landscape. Beautiful refined textured gouache watercolor editorial illustration, cozy midnight observatory reading room in a treehouse, lavender blue sky and amber lamps, NOT clipart, no text no watermark no border. Exact frontal composition with well separated large readable objects: large blank circular cream celestial map hanging on left wall centered x24% y31%; a large closed muted blue rectangular cabinet centered x60% y40% with clear undecorated door surface; a cream pennant hanging at upper right centered x73% y9%; large terracotta plant pot in bottom left centered x16% y79% with green fern leaves; a small model sailboat on right bookshelf with its cream sail centered x86% y48%; round wooden reading table foreground center x60% y72% with an empty cream plate. A large arched window on far left reveals stars and distant mountains. Telescope near right edge, thoughtful sleeping fox curled beneath books, curved wood beams overhead, rich charming atmospheric room. Keep circular wall map, cabinet door face, pennant, pot front, sail and plate blank and unobstructed, ready for decorative emblems. The six focal objects have generous visual separation; avoid clutter. Beautiful layered brush textures, art-book quality, warm / cool lighting contrast. Entire composition clearly visible.

## observatory_edit.png

来源文件：`exec-b9c7595e-4924-4499-95ef-91056a51d13f.png`；输入为 observatory_base 原始生成文件。

原始提示词：

> Exact spot-the-difference edit of Image 1. Preserve framing, object locations and all other pixels closely. Six changes only, painted in the same exquisite gouache watercolor texture: (1) on the giant blank circular cream wall chart, add a large dark blue ringed planet with small gold stars, wholly inside circle, centered x29% y31%; (2) on the closed blue cabinet add a large golden crescent moon wood ornament centered x58% y38%, wholly inside cabinet panel; (3) add a large muted blue five-point star to the blank cream triangular pennant centered x75% y15%; (4) paint a broad cream wavy stripe across the terracotta pot front at x14% y78%; (5) add a large terracotta red five-point star on the model boat's cream sail centered x81% y43%; (6) put three large golden star-shaped biscuits on the cream plate centered x58% y70%. Changes should be obvious readable object details, not tiny pixels. Keep composition, shadows, perspective, dimensions, lighting and everything else identical. Landscape 1536x1024. No text.
