# 找不同 · 画中漫游

独立重做完成，等待集成入口接入。没有修改 main、公共 UI、ClassicGame/ClassicBoard、项目设置或其他游戏；没有提交、推送、构建 Web 或部署。

## 接入

- 入口：`res://scripts/games/spot_arcade_game.gd`，类 `SpotArcadeGame`，继承 `ArcadeGame`，`game_id = "spot"`。
- 棋盘：`SpotArcadeBoard` / `scripts/ui/spot_arcade_board.gd`，继承 `BoardCanvas`。
- 封面：`SpotArcadeCover` / `scripts/ui/spot_arcade_cover.gd`，普通 `Control`。在 `game_cover.gd` 中为 spot 添加此独立封面，并沿用容器的裁切与填充约定。
- `main.gd` 中 spot 分支实例化 `SpotArcadeGame.new()`，继续连接 `back_requested`，继续放进现有 `safe_frame`。现有主入口负责系统安全区、浏览器 CSS 逻辑尺寸、列表滚动、分享路由、PWA 与全局方向提示；不要为 spot 新建存档实例或重开处理 resize。
- 不再使用旧 `ClassicBoard` 的角色网格。旧 `ClassicSpotRules` 保留 `base/changed/differences/found/select/hint` 兼容数据接口，但旧网格仅为兼容测试，不是新入口。

## 内容与规则

四张原生 imagegen 原画构成两组成对场景：海风茶屋、星夜书房。两场景交替，共六轮，分别寻找 3、3、4、4、6、6 处变化。差异是招牌、窗饰、旗帜、花盆、船帆和餐盘内物件，包含出现与消失。没有角色网格、像素级刁难或倒计时失败。

同场景底图完全共享，另一幅生成图只在精确矩形内混合；因此生成模型在其余区域造成的细微改绘不会成为隐藏差异。遮罩与命中使用规则内同一坐标，图片全程等比。素材、四次完整提示词、来源文件名及分发说明见 `assets/redesign/spot/PROVENANCE.md`；机器可读精确热点见 `assets/redesign/spot/hotspots.json`。所有大图启用 mipmaps。

点击任意一幅可找到，两个面板同步动画圈出。重复点击已找到处只给文字提醒。错点柔和扩散反馈、0.65 秒冷却，避免连续误触；不扣分、不结束游戏。提示金色呼吸圈持续 3.5 秒，不代答。观察星级：基础三颗；错点达到三次降一颗、使用提示降一颗，最低一颗。完成后留在画面，主动点下一轮。

双图默认并排上下比较；小屏可使用放大模式（1.6×屏宽），拖动浏览、切换 A/B。放大后提示会把提示处移入视野。圈线无填充，不遮住细节；提示、命中、错点都有时序动画。继承过滤模拟鼠标与多指的输入，拖动和取消不计点按。导航和按钮至少 44×44 逻辑点，图片命中域按屏幕坐标扩到至少 44×44。

更多菜单提供规则、暂停、重开、返回第 1 轮与音效。返回沿用直接导航，不增加确认。横屏隐藏棋盘并暂停局内时钟与反馈，恢复竖屏保留进度；菜单暂停采用现有 `GameMenu`。重开同步清除动画、冷却、提示、找到列表，没有延迟结算回调。

## 存档

`user://arcade_progress_spot_scene_v1.cfg`（跟随 ArcadeProgress 命名空间，测试与玩家隔离） 保存当前轮次、找到列表、错点、提示次数及时间，临时文件替换并保留 `.bak`；读取失败尝试备份。结果沿用 ArcadeProgress。专用捕获脚本在实例化前分别设置：

- `ArcadeProgress.storage_path = "user://spot_capture_profile.cfg"`
- `SpotArcadeGame.save_path = "user://spot_capture_scene.cfg"`

捕获结束删除这些测试文件，不读写玩家对局和玩家进度文件。单元测试只实例化纯规则。

## 已完成验证

引擎 Godot **4.7.2 stable**，Compatibility / Apple M2 Pro 原生 OpenGL 窗口。

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --check-only --script res://scripts/games/spot_arcade_game.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_spot_redesign.gd --continue -rd /tmp/spot-redesign-reports
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/capture_spot_redesign.gd --log-file /tmp/spot-render.log
```

- gdUnit4：3/3 通过，零错误、失败、跳过、孤儿。覆盖关卡差异集合、唯一命中、重开、比例映射、44 点命中、提示不代答、最低星级。
- 原生渲染与注入输入：`SPOT RENDER / TOUCH: PASS`。覆盖 440×956、440×780、320×568、834×1194、375×800；检查按钮尺寸、底栏越界、取消、拖动、多指、模拟鼠标、重复命中、错点冷却、提示、放大平移、A/B 切换及完成。
- 早期三处与后期六处画面均实际渲染；茶屋与书房均检查。窗口旋转到 780×440 再恢复不会丢失找到项；菜单期间计时停止；重新实例化恢复同轮与找到列表；重开不残留效果。
- 导入与解析已检查无项目脚本错误。首次沙箱内导入无法写编辑器设置，后用授权的原生引擎重新导入成功；未将首次日志当作通过。

真实截图位于 `docs/redesign/spot-captures/`：

| 文件 | 内容 |
| --- | --- |
| `440x956-ready.png` | 标准手机早期双图 |
| `440x780-ready.png` | 浏览器工具栏高度场景 |
| `320x568-ready.png` | 小屏六处密集后期 |
| `320x568-zoom.png` | 小屏放大并实际拖动后的 B 图 |
| `834x1194-ready.png` | iPad 尺寸后期 |
| `375x800-ready.png` | 窄分屏尺寸 |
| `tea-late-six-details.png` | 茶屋六处后期 |
| `440x956-hint.png` | 提示只圈范围 |
| `834x1194-complete.png` | 完成后仍显示双图 |
| `landscape-paused.png` | 横屏保留对局并提示 |
| `cover.png` | 独立封面 |
| `found-animation.gif` | 原生逐帧命中圈动画 |

## 边界

本次是桌面原生渲染与注入触摸验证，不等同于 iOS Safari、真机触控、安全区硬件或传感器验证。安全区由已存在的主入口适配，本专用脚本直接实例化游戏，未声称测试真实刘海。集成后仍需按项目流程验证 Web 导出、Safari、PWA/分享与主入口移动端测试。

内容量明确为两个独立场景、六轮组合；熟悉全部十二处细节后重玩难度下降，不宣称无限新关卡。后续增加场景应新增成对原画与精确热点，而不是缩小差异。当前为轻松观察模式，没有额外限时模式。
