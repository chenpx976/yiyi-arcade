# 一一游廊 · Yiyi Arcade

Godot 4.7.2 / GDScript 实现的离线小游戏合集。打开 `project.godot`，按 F6 运行当前主场景，或按 F5 运行项目。

- 首页：十一款游戏卡片，点击爱心收藏 / 取消收藏，收藏项优先排列，同组保持默认顺序。
- 记忆配对「森林记忆屋」：100 关、10 章，从 8 种角色、16 张牌起步，每 20 关增加两种角色，逐步达到 16 种角色、32 张牌，每种角色恰好两张；全部采用横竖对齐的整齐网格。包含预览、步数限制、按名单配对、封印卡、连击与限时挑战。逐关解锁、每关最高三星、章节星数及未完成牌局自动保存，采用章节配色与植物/星月纹样卡背、深色棋盘、独立角色卡面和章节星级卡片；保留发牌、翻牌、配对星光、失配抖动与音效。
- 合成大西瓜：手指按住拖动瞄准，松手投放，鼠标同样可用；同级水果物理碰撞后合成，共 11 级；超线持续 1.6 秒结束，新水果有落下宽限时间。包含预计落点、危险倒计时、合成粒子与音效、连锁提示和结算。
- UNO：单人与两名电脑对战，108 张牌，支持跳过、反转、+2、换色与 +4。罚抽不叠加，+4 仅无当前颜色的牌时可出，手动喊 UNO，漏喊可被电脑罚抽两张，不设质疑。抽到可用牌时可以打出或保留，牌堆耗尽会回收弃牌。

- 五子棋：15 × 15 自由规则，选点后确认落子；电脑 / 双人同屏、悔棋、建议落点。三档电脑难度，挑战档进行有界两步攻防推演；五子高亮与结算。
- 飞行棋「云端航线」：四色机场、飞机棋子、中央可点击骰子、逐格航线预览、腾空轨迹、撞机返航动画与终点到达灯。经典航程为 6 点起飞、4 架抵达获胜；菜单可选极速航班（5 或 6 点起飞，2 架抵达获胜），成绩分别记录，两种模式均只有 6 点奖励再掷。支持单人与三名电脑 / 四人同屏，电脑评估落点受袭风险；休闲变体不设连续三次 6 惩罚。
- 2048：滑动或键盘控制，菜单提供方向按钮；每回合每块只合并一次，移动、合并弹跳和新块出现动画。最多缓冲两次连续滑动，暂停清空缓冲；一步撤销恢复随机状态，无路可走时可先撤销再决定结算。合出 2048 后可继续。
- 翻转棋：8 × 8，合法落点提示、确认前高亮将被翻转的棋子、多方向翻转、自动让行、终局子数结算；电脑有 1–3 层搜索难度，支持双人和悔棋。
- Tap Match：四关递进（30 / 54 / 54 / 90 张），7 格槽三消、点选飞入动画。前两关 3 次撤销和 2 次洗牌，后两关 2 次撤销和 1 次洗牌；过关可直接下一关，失败可消耗剩余撤销补救。关卡按可行消除顺序生成；提示考虑槽内配对和下层露出，避免推荐立即失败的一步；洗牌优先补齐已有配对，6 格全不同时不扣次数并提示先撤销。
- 贪吃蛇：18 × 18，三档起始速度，吃果子后逐步提速。经典撞墙 / 穿墙模式分别记录成绩；滑动即出发，十字方向按钮和键盘均可操作，双转向缓冲、速度提示、暂停及长度结算。
- 森林拼图：9 / 16 / 25 片，分组碎片托盘、拖拽或点选拼合、正确位置吸附。菜单可把边缘碎片优先排列；原图每次显示 3 秒，提示同一片只计一次辅助。按耗时、误放和辅助次数计分：无辅助且误放不超过 2 次三星，辅助不超过 3 次二星，其余通关一星。

收藏写入 `user://library.cfg`；成绩写入 `user://arcade_progress.cfg`，按游戏与记忆模式分别记录。所有游戏均支持暂停、规则说明、重新开局和局末结算。无需账号或网络。iPhone、iPad 以竖屏游玩，兼顾分屏窗口和桌面自适应布局，尚未实现联网对战。

## 移动端

- 默认以 440 × 956（iPhone 17 Pro Max 逻辑尺寸）预览，项目设计视口与窗口覆盖尺寸保持一致。Web 跟随浏览器实际可用 CSS 尺寸，原生移动端按系统显示缩放系数转换逻辑尺寸。移动端以竖屏游玩；不支持方向锁定的浏览器横屏时显示转回竖屏提示并暂停对局。窗口变化不重开游戏。
- 首页按可用宽度分为单列（<700）、双列（700–1039）、三列（≥1040）。iPad 窄分屏自动单列；短屏允许纵向滚动。
- 记忆配对在 iPad 横竖屏优先为棋盘分配空间，辅助信息收于底部，手机和平板横竖屏均根据牌数选择完整行列，无末行空位；iPad 横屏 16 张牌固定为 8 列 2 行。窄竖屏允许适度横向卡片，小屏压缩辅助区，保证至少 44 点点击区域；西瓜窄窗口上下布局、宽窗口并排布局，显示放大但物理坐标保持 432 × 510；UNO 平板牌桌和手牌加大。弹窗随旋转重新调整宽度。
- 新增七款采用紧凑统计、棋盘优先布局，取消棋盘容器上下均分留白；竖屏常用按钮紧贴棋盘下方，手机和平板横屏均使用右侧操作区，难度和对战设置收进暂停菜单。
- 记忆配对、西瓜、UNO 优先分配空间给游戏区：紧凑导航与统计，规则说明收进暂停菜单；平板放大棋盘及牌桌，避免辅助控件挤占主操作区。
- 配对棋盘按屏宽调整；西瓜通过独立视口缩放显示，保持物理世界尺寸不变；UNO 手牌按 1–3 层扇形展开，点按出牌；大量手牌可分页。
- 西瓜支持单指捕获、多指过滤、取消手势和区域外松手取消；UNO 区分点按与滑动，屏蔽触摸生成的重复鼠标事件。
- 移动设备按系统安全区留出刘海、状态栏和底部手势区。Android 游戏内返回键先打开暂停菜单，首页返回键退出。
- 测试主视口为 440 × 956，另测工具栏场景 440 × 780，兼容 iPhone 320 × 568 至 430 × 932、844 × 390 横屏；iPad 744 × 1133、768 × 1024、820 × 1180、834 × 1194、1024 × 1366、1194 × 834、1366 × 1024；分屏 507 × 1024、694 × 1024。检查 2×/3× Retina 换算、安全区旋转更新、三款游戏局中旋转和分屏不丢状态。
- `tools/capture_apple_layouts.gd` 在独立视口渲染 iPhone / iPad 及安全区预览，截图输出到 `/tmp/yiyi-apple-*.png`。这些是尺寸模拟，不是 iOS 模拟器或真机认证。
- iOS 导出时必须选择 iPhone & iPad 设备族（Godot 配置值 2）；本仓库尚无签名后的 iOS 工程，分屏运行能力还需导出后验证 Xcode 的窗口与多任务配置。
- 当前验证为桌面渲染及注入触摸事件；尚未进行 Android / iOS 真机测试，也未生成安装包。导出时需安装对应 Godot 导出模板及平台工具链。

## 运行

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

其他系统使用 Godot 4.7.2 打开项目，或将 Godot 加入 PATH 后运行 `godot --path .`。

## 验证

```sh
bash tools/verify.sh
```

也可以通过 `GODOT_BIN=/path/to/godot bash tools/verify.sh` 指定引擎。验证包含资源导入、项目脚本语法检查、gdUnit4 测试和启动检查。测试覆盖收藏持久化、完整配对、中途重开、真实水果碰撞合成、溢出结算、UNO 特殊牌、抽牌回收，以及 50 局自动对战的 108 张牌守恒。新增覆盖难度切换、超时取消判定、暂停计时、成绩最佳值、UNO 漏喊惩罚与策略、西瓜落点与结算后合成保护。

`tools/capture.gd` 是开发用渲染检查脚本，会把四个界面的样例截图存入 `/tmp/yiyi-*.png`；它不参与正式游戏运行。

`godot --path . --script res://tools/capture_layouts.gd` 检查多个手机、平板与桌面尺寸，额外捕获 UNO 换色状态；截图位于 `/tmp/yiyi-宽x高-页面.png`。

直接试玩新记忆配对：`godot --path . --script res://tools/preview_memory.gd`。
动画状态截图：`godot --path . --script res://tools/capture_memory.gd`。
自动动画演示：`godot --path . --script res://tools/demo_memory.gd`，可配合 Godot 的 `--write-movie` 录制。

记忆配对每对基础 100 分，同一连续配对中每次额外增加 50 分；失配清空连击，不扣已有分数。闯关模式的二星、三星目标按关卡配置，在章节详情和暂停页明确显示；一星只需通关，失败无星。通关上一章全部 10 关解锁下一章，不要求满星。发牌和配对判定期间锁定卡牌输入，重开会取消旧动画及延迟结算。素材来源与生成提示词见 [assets/memory/README.md](assets/memory/README.md)。

## 代码与素材

- `scripts/core`：入口、游戏列表和收藏存储。
- `scripts/games`：十一款游戏界面；`scripts/rules` 放置新增七款的独立规则，UNO 规则也独立于界面。
- `scripts/ui`：公共主题和代码绘制的封面、水果。
- `assets/fonts`：Noto Sans CJK SC，SIL Open Font License，许可证随字体附带。
- `addons/gdUnit4`：MIT 许可的 gdUnit4 7.0.0，来自 https://github.com/MikeSchulze/gdUnit4 ，版本提交 `2e4c574fa5fc989396e3e6444dfaeeb04c1a3d9d`。

UNO 使用单局计分：赢家获得其他玩家剩余牌点数，数字牌按数字、功能牌 20、万能牌 50。电脑只使用自己的手牌和公开的对手张数作决策。当前采用数字首牌、无质疑的休闲规则，不含官方 500 分多局赛制。

设备缩放与方向设置参考 [Godot DisplayServer 文档](https://docs.godotengine.org/en/latest/classes/class_displayserver.html)；iOS 打包参考 [官方导出文档](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_ios.html)。

新增七款的预览脚本：`godot --path . --script res://tools/capture_expansion.gd`，覆盖 iPhone 390 × 844、iPad 834 × 1194 和 1194 × 834。新增规则和触控回归位于 `tests/test_new_games.gd`、`tests/test_new_game_input.gd`；深度玩法、预览与补救回归位于 `tests/test_game_depth.gd`。所有模式均为离线本地玩法，未实现联网对战；拼图目前使用原创森林插画的方形裁片，不含自选照片或异形拼块。

拼图专用原创插画保存在 `assets/jigsaw/woodland-village.png`，内置图像工具生成，完整提示词和来源见 `assets/jigsaw/provenance.txt`。

## 记忆配对闯关

顶部关卡按钮打开章节地图；点击已解锁关卡可查看规则与星级要求，再开始挑战。每关牌面固定，便于重试训练；更高星级覆盖旧成绩，较低星级不会覆盖。暂停时冻结时间与动画。

关卡定义位于 `scripts/data/memory_levels.gd`。进度独立保存到 `user://arcade_progress_memory_campaign.cfg`，通过临时文件替换并保留 `.bak` 备份。完成一次配对判定、暂停、退出及游玩中定期保存；若在翻牌判定动画中退出，恢复最近一次已保存的稳定状态，单张翻开的牌会合上。

`tests/test_memory_campaign.gd` 覆盖全部关卡数据、300 星进度、解锁、恢复、规则及手机/平板尺寸；`tools/capture_memory_campaign.gd` 使用独立测试存档渲染章节页与特色关截图，不改动玩家进度。

深度玩法预览：`godot --path . --script res://tools/capture_game_depth.gd`，展示落点预览、90 张三消与 25 片拼图，截图输出 `/tmp/yiyi-depth-*.png`；已检查的样例位于 `docs/screenshots/depth-*.png`。

## Web 构建与 GitHub Pages

在线试玩：https://chenpx976.github.io/yiyi-arcade/

使用 Godot **4.7.2 stable**，安装同版本官方导出模板后运行：

```sh
bash tools/build_web.sh
python3 -m http.server 8000 --directory builds/web
```

在浏览器打开 `http://localhost:8000`。输出目录为 `builds/web/`，入口为 `index.html`，需通过 HTTP 服务访问，不能直接双击 HTML 文件。导出使用 Compatibility 渲染器和单线程，不要求托管方配置跨源隔离响应头。首次加载需要下载引擎和游戏素材；存档保存在当前浏览器站点数据中，清除站点数据会删除进度。

推送 `main` 后，`.github/workflows/pages.yml` 自动运行完整验证、导出 Web 发布版并部署 GitHub Pages。GitHub 仓库 Settings → Pages 的 Source 使用 **GitHub Actions**。Actions 中保留 `yiyi-arcade-web` 可下载产物 30 天；本地构建产物不提交到源码仓库。

参考：[Godot Web 导出](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html)、[GitHub Pages 自定义工作流](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)。

紧凑布局试玩：`godot --path . --script res://tools/preview_layout.gd -- jigsaw`（末尾可换成其他游戏 ID）。新布局截图见 `docs/screenshots/layout-tight-*.png`，包含 iPhone 与 iPad 横竖屏。

卡背纹样由 `MemoryCardArt` 绘制，同一章节所有卡片使用完全相同的图案，不泄露配对信息。横向卡面使用角色与名称左右分栏，竖向卡面放大角色并增加名牌与细金线；自动去除素材透明边距，图像保持等比缩放。

旋转交互回归见 `tests/test_rotation_playthrough.gd`：新增七款依次经过手机竖屏、手机横屏、平板竖屏、平板横屏再回到手机竖屏，注入安全区、点按/拖拽/滑动及实际按钮点击；覆盖轻微手指抖动、布局变化时取消未完成手势。非 headless 运行时输出 `/tmp/yiyi-playthrough-*.png`，已检查画面保存在 `docs/screenshots/playthrough-*.png`。这仍是桌面渲染和输入注入，不代替真机触控测试。

## 摇骰子

首页新增「摇骰子」，支持点击骰子或按钮投掷，1–3 颗切换、真实六面圆角 3D 刚体、骰盘内滚动/碰撞/弹跳与自然落定，以及最近五次结果。手机/iPad 使用陀螺仪来回转动或加速度连续脉冲检测摇晃，要求先静止就绪；动画、暂停、后台及布局切换时防止重复或意外投掷。菜单可关闭摇晃触发。桌面始终可点按；传感器需要导出到 iOS/Android 真机验证和调校，详见 [Godot Input 官方文档](https://docs.godotengine.org/en/stable/classes/class_input.html#class-input-method-get-gyroscope)。

`tests/test_dice.gd` 覆盖实际落地弹跳、碰壁、骰子间碰撞、朝上面判点、斜卡不计分、点按、摇晃检测、普通转屏过滤、冷却、暂停和布局；`tools/capture_dice.gd` 渲染四种横竖屏的单骰子/三骰子画面。

飞行棋主题与动画预览：`godot --path . --script res://tools/capture_ludo.gd`。输出四色机场、路线、飞行与返航四种状态的手机和平板截图；新版动画暂停/重开保护及极速模式测试位于 `tests/test_ludo_polish.gd`。

骰子的 3D 模型由 `scripts/ui/dice_model.gd` 生成，包含圆角网格与六面的点数几何；独立 3D 视口、灯光和相机由 `dice_board.gd` 管理。投掷仅随机初始位置附近的姿态、冲量和角冲量，由真实重力、摩擦、围边及骰子间碰撞决定运动。持续稳定 0.7 秒且朝上面明确才计分；斜卡或异常投掷不记成绩，可重新投掷。结果读取世界坐标朝上的面，不预设点数，不矫正停稳姿态。

闯关规模：1–20 关为 16 张，21–40 关为 20 张，41–60 关为 24 张，61–80 关为 28 张，81–100 关为 32 张。每次增加角色的首关提供预览，暂不叠加顺序、步数或限时条件；三星目标和时间按配对数量调整。小屏密集棋盘隐藏辅助积分栏，保留目标提示和至少 44 点的点击区域。已有星级保留，规模变化的旧未完成牌局会重开。

新增 8 种角色图集：`assets/memory/creatures-expansion.png`，内置 imagegen 生成，提示词和来源见 `assets/memory/creatures-expansion-provenance.txt`。

飞行棋统一美术资源位于 `assets/ludo/`：木质海岛棋盘、四色烤漆飞机图集、跑道/航点/停机位图集、六面骰子图集。均由内置图像生成工具制作；原图保留透明通道，使用运行时图集区域和 mipmap 缩放。完整提示词、生成来源与图集布局见 `assets/ludo/provenance.json`；实际游戏截图见 `docs/screenshots/ludo-art-*.png`。首页飞行棋封面同步使用这套素材。

骰盘使用独立长方形布局：竖屏扩展主区域、底部保留操作余量，横屏将按钮放在右侧。相机按可用宽高适配长骰盘，转屏仅调整镜头而不重置刚体。碰撞音效 `assets/dice/knock.wav` 为程序原创合成，音量和音高随碰撞速度变化；弱接触过滤避免停稳时连续响声。

记忆配对原生试玩复核（2026-11-30）：使用 `tools/play_memory_review.gd` 独立存档，数字 1–7 切换代表关卡，8/9/0 切换小屏/横屏/普通手机安全区。第 1 关实际点击完成，16 次尝试、原评价两星；第 43 关检查名单与翻牌，第 63 关检查 28 张牌边缘点击、牌缝无响应、拖出取消及失配恢复，第 81 关在普通手机和小屏实际配对并旋转横屏。观察后将手机 28/32 张牌的辅助栏压成一行，扩大紧凑卡面角色，名单提示增加头像。首章三星从 18 次渐收至 16 次，第二章 15 次；扩大牌数的入门关三星允许每对两次尝试，二星始终留出独立区间。32 张牌入门预览 8.1 秒、一般预览 6.3 秒，显示倒计时且不计入游戏时间。试玩耗时包含截图操作延迟，不作为限时关调参依据。这些是桌面原生窗口模拟尺寸和鼠标点击，不代表 iOS 真机触控误触率已经验证；320 点宽度的 32 张牌仍是需要真机重点验证的最密集场景。

## iPhone / iPad 原生试玩

已增加 iOS 导出预设和 `python3 tools/export_ios.py`。安装与真机检查步骤见 [iOS 试玩说明](docs/ios-playtest.md)。导出的未签名 Xcode 工程需要选择自己的 Apple Team 并连接设备后才能安装。

32 张牌辨识度优化：手机密集牌阵统计栏采用紧凑单行、保留 44 点导航按钮与原有牌缝，减薄棋盘内衬和小卡阴影；320×548 可用安全区中卡片为 67×49.25，角色可用高度由约 35.25 提升至 44.25。小卡角色完整等比显示，大卡保留名称与装饰。五尺寸原生渲染见 `docs/screenshots/memory-readable-*.png`，可用 `tools/capture_memory_readability.gd` 复现，使用独立存档。

Web 加载页模板位于 `web/loading.html`：内联矢量插画、真实下载进度、初始化状态和失败重试，支持减少动画偏好。导出后运行 `node tools/test_web_loading.cjs` 检查加载状态与错误处理；GitHub Actions 会自动执行该检查。

## 封面与导航

11 款游戏使用独立原创封面，位于 `assets/covers/`；内置图像生成工具的提示词与来源记录在 `assets/covers/provenance.json`。发布素材为 768px JPEG，Godot 使用有损纹理导入控制网页包体。

首页采用大标题与分段筛选；手机展示方形封面列表，平板与桌面展示封面网格。游戏内导航固定于顶部：左侧返回，居中标题或章节入口，右侧暂停。触控区域至少 44 × 44 逻辑像素，留出系统安全区。返回会暂停并确认；继续玩保持当前对局，返回列表保留滚动位置和键盘焦点。记忆闯关使用现有自动存档恢复稳定进度。

设计参考 [Apple 游戏设计指南](https://developer.apple.com/design/human-interface-guidelines/designing-for-games) 和 [工具栏导航指南](https://developer.apple.com/design/human-interface-guidelines/toolbars)。这是 Godot 自定义 UI，并非 UIKit 原生导航栏。Web 与移动端均按屏幕缩放系数换算逻辑尺寸，避免 Retina 网页上的按钮与文字过小。`tests/test_navigation.gd` 覆盖固定导航、返回确认、暂停区别和列表位置恢复；`tools/capture_navigation.gd` 输出手机及平板截图到 `/tmp/yiyi-navigation-*.png`。

### PWA 安装与离线

Web 导出启用 PWA，使用「一一游廊」名称和项目骰子图标（含 192/512px 安装图标、180px Apple touch icon），以独立窗口打开。iPhone/iPad 在 Safari 分享菜单选择「添加到主屏幕」；Android 和桌面浏览器可使用其安装入口。

首次联网打开会完整缓存约 75 MB 游戏资源。看到「已可离线游玩」后，即可断网重新进入。浏览器清理站点数据或回收存储空间后，需要联网重新缓存；离线提示页会说明如何恢复。游戏存档仍使用 Godot 的 user://，应用缓存更新不删除存档。

`tools/prepare_pwa.cjs` 在导出后生成相对路径 manifest 和带内容版本、文件完整性校验的 Service Worker。`web/service-worker.js` 一次性缓存完整发布文件；新版下载失败保留旧版，下载完成后等待所有游廊窗口关闭再激活，不中断游戏。缓存仅清理当前站点路径的旧版本。`web/pwa.js` 显示离线就绪与更新提示，`web/offline.html` 提供缓存缺失时的说明。无需额外服务器，兼容 GitHub Pages 子路径。

验证：`bash tools/build_web.sh`、`node tools/test_web_loading.cjs`、`node tools/test_pwa.cjs`；PWA 检查覆盖离线启动资源、根路径/查询参数、缓存完整性、作用域隔离和更新行为，CI 自动执行。

### 竖屏游玩与移动端文字

iPhone/iPad 使用竖屏布局；原生项目方向为 Portrait，PWA manifest 为 portrait。`web/portrait.js` 请求浏览器方向锁定；Safari 等不支持强制锁定时，横屏显示转回竖屏提示，Godot 暂停当前对局，转回后恢复，已有暂停菜单保持暂停。

Web 按 canvas 的 CSS 显示尺寸设置逻辑视口，不再通过设备像素比推算；安全区读取 CSS env，适配刘海与底部手势区。共享按钮默认 17px，辅助 Label 最小 14px，导航标题 18px。棋盘保持正确比例并在可用区域居中，操作区靠底；UNO 牌面随屏幕放大，西瓜保留固定物理世界并利用长屏余量展示合成路线。

`tools/capture_portrait.gd` 输出全部 11 款游戏在 320×568、390×844、834×1194、1024×1366 下的截图。移动端回归覆盖页面溢出、底部操作区、旋转暂停所有权及恢复时的对局保留。

### iPhone 17 Pro Max 逐款体验检查

以 440×956 逻辑像素作为主视口，另测 440×780 的浏览器工具栏场景。自动测试中人为预留顶部 62、底部 34 点用于安全区压力测试；它不是实机安全区测量值。浏览器尺寸模拟和原生渲染截图不等同于真机 Safari、触感或传感器验证。

| 游戏 | 本轮体验改进 |
| --- | --- |
| 记忆配对 | 长卡片显示伙伴名称；关卡入口用可读文字替代缺失字形 |
| 合成大西瓜 | 下一颗水果同时显示图示和名称，重开后同步 |
| UNO | 可出牌描边与数量提示，扇形分层手牌；不可出牌数字保持可读 |
| 五子棋 | 可拖动微调落点，显示十字定位与坐标确认，不自动落子 |
| 翻转棋 | 显示可落点数量，确认按钮注明翻转数量 |
| 飞行棋 | 独立全宽掷骰按钮，四个编号按 2×2 排列；明确电脑行动和选子阶段 |
| 2048 | 整个浅色游戏区可滑动，显示最大数字与无效移动反馈；仅终局显示结算按钮 |
| Tap Match | 显示剩余牌数、强化金框提示；空白点击不再误报遮挡 |
| 贪吃蛇 | 整个浅色游戏区可滑动，方向键扩大到 56 点高、26px 箭头 |
| 森林拼图 | 显示碎片分页、选中后的操作提示；未选碎片时禁用提示；拖动预览抬高避免手指遮挡 |
| 摇骰子 | 展示各颗点数的加总过程；Web 明确点按与数量切换入口 |

`tests/test_phone_experience.gd` 覆盖上述安全区与关键交互；`tools/capture_phone_experience.gd` 生成 11 款游戏的操作后截图及总览到 `/tmp/yiyi-17-*.png`。截图节选位于 `docs/screenshots/iphone-17-pro-max/`。

### UNO 与骰子视觉重做

UNO 使用新生成的四色牌面、万能牌与深绿金饰牌背图集（见 `assets/uno/README.md`）。牌面数值、功能图形和中文说明由 `UnoCard` 精确绘制，避免图片文字失真；牌桌明确区分抽牌、弃牌、对手手牌和当前颜色。手机短视口选色时收起中央大牌，确保选色与取消入口完整可见，原有规则与手牌呈现保持独立。

骰子采用圆角陶瓷网格与真实下凹点数，增大实体、缩短木质骰盘，并加入织物纹理与柔和光照。整片骰盘可点按投掷，底部直接选择 1–3 颗；结果条展示各颗点数与合计。结果仍来自刚体停稳后的朝上面，斜卡不会产生虚构分数；暂停、重开、传感器触发与碰撞回归继续覆盖。

`tools/capture_uno_redesign.gd`、`tools/capture_dice_redesign.gd` 用于渲染检查；`tests/test_uno_redesign.gd` 和 `tests/test_dice.gd` 覆盖新界面与真实投掷行为。

### 分享单个游戏（Web）

打开游戏后，在右上角暂停菜单选择「分享这个游戏」，可用系统分享或复制链接。链接使用 GitHub Pages 子路径下的 `#game=<id>`，刷新、浏览器前进后退和已缓存版本的离线打开都能识别目标游戏；无效 ID 回到首页。分享只包含游戏入口，不包含对局状态、成绩或存档。

示例：[UNO](https://chenpx976.github.io/yiyi-arcade/#game=uno)、[摇骰子](https://chenpx976.github.io/yiyi-arcade/#game=dice)。支持全部 11 个 ID：`memory`、`watermelon`、`uno`、`gomoku`、`ludo`、`2048`、`reversi`、`tap_match`、`snake`、`jigsaw`、`dice`。系统分享不可用时仍可复制；剪贴板权限受限时显示可手动复制的完整链接。好友首次打开仍需联网加载资源。

### UNO 圆桌与扇形手牌

中央使用圆形绒面牌桌，抽牌堆和弃牌位于桌面中央。手牌每层最多 7 张，带旋转与弧度；8–14 张分两层、15–21 张分三层，超过 21 张分页。高度不足 700 的短视口最多显示两层、每组 14 张，保留抽牌与选色操作空间。牌角显示数字/动作标记，重叠命中按实际旋转后的牌面和绘制层级判断；拖动、取消触摸和旋转不出牌。

`tests/test_uno_fan.gd` 检查三层中每张牌的实际可触达区域、翻页不改变手牌和短屏底部按钮；`tools/capture_uno_fan.gd` 输出不同牌数的渲染截图。
