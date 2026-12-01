# 泡泡龙专项打磨（2026-12-01）

## 基线与差距

对照记忆大挑战的目标呈现、首次引导、旅程记录、结算与稳定续玩，实际运行原泡泡龙截图/触控驱动：440×956 时泡泡集中顶部，发射器随高度下移到很远的位置，空白发射区过大；屏幕变化还会改变同一瞄准方向的弹道。关卡目标只有剩余数量，教学连接点不突出。星级只存在一次性结果文案，缺少逐关记录、下一关按钮和续局。失败提示没有剩余目标数量。原驱动首轮拖动存在窗口初始化时被取消的问题，增加启动稳定等待后重测。

参考代码：memory_game、memory_levels、memory_result、memory_journey_menu、memory_campaign_store。没有机械增加关数或时间限制。项目及父级未找到引用的 RTK.md；遵循实际 AGENTS.md。

## 已实现

- 棋盘保持 400×480 逻辑坐标，发射器固定 (200,438)，缩放只改变显示，不改弹道。预览和飞行继续共用原 trace。长屏外侧展示航线站点，短屏自动省略；保留警戒线和交换弹药。
- 开局直接显示本关目标。第一关自动展示可达同色连接点的预览；更多菜单可主动观察连接点，寻找当前颜色可消除且能带来掉落的位置，优先少反弹路径，只调整瞄准、不代发射、不改盘面。
- 保留原八个手工布局、金环救援、有限弹药、三种固定伙伴映射（绿水灵/花蘑菇/莓莓兔）与经典主题切换。
- 航线入口显示累计星级，八关分别保存最好星级和最少发射数。全部关卡仍可自由选择，避免破坏原有访问方式。
- 独立结果卡：星级、用弹/最少用弹、总星数、下一站、重试本关、返回游廊。失败区分弹药、警戒线、堵塞并给出剩余目标与交换/切支点的建议。三星保留4发、二星保留2发，重试不降低已有成绩。
- 独立版本化存档，继承 ArcadeProgress.storage_path 的前缀，兼容隔离测试。保存关卡、盘面、目标、两颗弹药、随机数状态、用弹和终局；只在稳定局面保存。飞行/消除中退出恢复上一稳定发射前状态，不保存半段动画；恢复终局不重复计入公共战绩。
- 对存档类型、棋子、弹药总量、信标及终局一致性校验；payload 校验和、临时文件替换、备份回退。恢复损坏主文件后不再用它污染备份。旧版本没有专属续局存档，空缺时从第一关开始，原公共战绩保留。

## 负责文件

- scripts/games/bubble_arcade_game.gd（在已有角色主题改动上增量实现）
- scripts/ui/bubble_arcade_board.gd（只将发射器固定，保留已有角色绘制）
- scripts/core/bubble_campaign_store.gd（新增，泡泡龙专属）
- tests/test_bubble_polish.gd（新增）
- tools/bubble_polish_capture.gd（新增）
- docs/polish/bubble.md、docs/polish/bubble-captures/

没有修改公共 UI、主路由、角色资源、项目配置、其他游戏；没有提交、推送、部署或共享 Web 构建。已有未提交改动保留。

## 验证命令与结果

引擎：`/Applications/Godot.app/Contents/MacOS/Godot`，实际输出 4.7.2 stable，macOS Compatibility / Apple M2 Pro。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --check-only --script res://scripts/games/bubble_arcade_game.gd --log-file /tmp/bubble-final-parse.log
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_bubble_polish.gd --continue -rd /tmp/bubble-polish-report --log-file /tmp/bubble-store-tests.log
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_bubble_redesign.gd --continue -rd /tmp/bubble-polish-report --log-file /tmp/bubble-rules-tests.log
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/solve_bubble_redesign.gd --log-file /tmp/bubble-solve.log
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/bubble_polish_capture.gd --log-file /tmp/bubble-render.log
```

- 新存档测试 4/4 通过：恢复后弹药随机序列一致、飞行中保存不破坏稳定回合、损坏备份及纪录不退步、非法存档拒绝。
- 原泡泡龙专项 6/6 通过：八关多角度预览/飞行一致、消除/掉落、关卡结构、有限弹药/重试、时间步长一致、取消/模拟鼠标/暂停/重开。
- 原关卡求解八关全部获胜，用弹依次 3、2、2、2、4、4、10、12，余弹依次5、7、8、9、8、9、4、4，证明所有关卡三星可达，没有新增关卡。
- 非 headless 原生渲染最终输出 `BUBBLE RENDER/INPUT: PASS`。440×956、440×780、320×568、320×472、834×1194、400×780；触控点按、拖动、取消、多指过滤、局中 resize 保持轮次、暂停不推进、动画中重开、失败重试按钮。对第1/4/8关注入实际发射并通关，下一站按钮推进正确。
- 退出信号与销毁重建后恢复同盘面及 RNG；模拟上62/下34逻辑点安全区，底部操作不越界。
- 单元测试路径 `/tmp/test_bubble_polish_store.cfg`；渲染测试 `user://capture_bubble_polish*.cfg`，原专项 `user://test_bubble_redesign*.cfg`，均不访问玩家存档。
- 最初沙箱阻止 user:// 写入导致一次测试失败，改用 /tmp 后全通过。中途其他对话打砖块依赖短暂解析错误，未改他人文件，后续重测消失。headless 日志有 macOS 系统 CA 查询错误，测试报告为零错误零失败；原生渲染日志无脚本错误。

## 截图

目录 `docs/polish/bubble-captures/`：

- before-440x956.png：修改前长屏
- 440x956.png、440x780.png、320x568.png、320x472.png、834x1194.png、400x780.png
- level-1/4/8-middle.png、level-1/4/8-result.png（实关过程/结果；部分第2发已通关）
- retry.png、resumed.png、safe-area.png、route-320x568.png
- animation-before.png、animation-00/10/20/30/40.png 等：可控消除/掉落演示

## 接入与限制

无需公共接口接入，沿用现有 bubble 工厂与 back_requested 信号。公共返回滚动位置、分享路由、PWA 不改动。统一验收负责全仓验证及 Web 集成。

本次仅 macOS 原生渲染、桌面逻辑尺寸/安全区模拟及注入触控；未验证 iOS Safari、真机触控、系统安全区来源、Web DPR/离线缓存或实际页面刷新。返回验证是专属游戏信号与重新实例化，不宣称已验证公共首页滚动位置。全部八关有规则求解，实际注入通关覆盖1/4/8；非人工难度用户研究。存档不承诺跨未来未知版本恢复。资源写入失败可通过 store.last_error 诊断，尚无专属错误提示 UI。

## 统一验收反馈修复：小屏安全区（最终补验）

统一截图指出 320×568 加顶24/底34安全区后，棋盘右侧出现越界深色区域。已亲自查看原图。根因包含父容器重复绘制棋盘背景并缓存了布局完成前的位置/尺寸；原 `_fit_board` 又调用带220最小高度的通用布局，再缩小，存在尺寸反馈。修复为泡泡龙直接按真实页面边距、标题、目标说明、操作栏计算可用高度，按400:480等比设置最小尺寸，不经过通用220下限；移除父容器重复深色背景，棋盘自身负责绘制。棋盘位置/尺寸变化主动刷新航线装饰。

新增专属 `tools/bubble_polish_integration.gd`，通过真实 main 场景进入 bubble，断言整个 `board.get_global_rect()` 被安全框完整包含，而非只测按钮。沿用主入口的真实返回按钮检查首页滚动恢复，并检查方向阻塞保持手动暂停状态和轮次。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/bubble_polish_integration.gd --log-file /tmp/bubble-integration.log
```

实际输出 `POLISH INTEGRATION RENDER: PASS`。安全框顶24/底34下，440×956、440×780、320×568、834×1194、507×1024均通过。320×568棋盘为 `Rect2((44,187),(231.6667,278))`，右缘275.67、下缘465；无裁切、居中，底部操作保持44点以上。补拍 `docs/polish/bubble-captures/integration-bubble-320x568.png` 与 `integration-bubble-440x956.png`。此补验更新上文限制：真实主路由返回/列表滚动与方向暂停已验证，但仍只是桌面模拟，不代表真机或Web验证。
