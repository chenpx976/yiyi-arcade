# 连连看专项打磨（2026-12-01）

## 对标与实际差距

先阅读记忆大挑战的 game/levels/result/journey/store，运行旧 `capture_link_redesign.gd` 非 headless 图形与触摸脚本，结果 PASS。检查 320×568 的完整棋盘截图后确认：角色清晰、36 格触控已经成立，无需缩减牌数；主要缺口是退出丢盘、缺少清空进度与可预期评价、三模式开始时没有就地提示，以及90秒重玩继承上一局庭号。记忆大挑战的稳定存档和明确评价值得借鉴，而百关、翻牌记忆机制不适合照搬。

改前截图：`docs/polish/link-captures/before-320x568.png`。旧截图脚本产生的历史截图已恢复为运行前版本，本次交付图仅在本专属目录。

## 已实现

- 自动续接未完成局：模式、庭数、完整36格盘面、图案编号→角色ID映射、分数、用时、连消及剩余窗口、帮助次数、最高连消、已清庭数都恢复。重新排列不抽换角色；新庭/重玩才重新抽取。
- 版本1独立 ConfigFile 存档，角色范围/唯一性、牌数偶性、剩余牌与已消对数守恒、模式范围、有限时钟等校验。临时文件替换，保留最后验证过的 `.bak`，主档损坏时回退；完成空标记不会正常回读旧盘。旧版本没有盘面存档，因此缺失文件从新局开始，原 ArcadeProgress 成绩不迁移、不覆盖。
- 匹配落定之前保存「消除已计分，等待下落」逻辑状态；恢复只执行待完成的下落/救援，不重复计分。退出、暂停、应用挂起、每次匹配/提示/洗牌和每2秒保存；存储失败显示提示。
- 盘内显示庭号、布局和已消/总对数；开始提示分别说明两次转弯、下落重观察、首触开始90秒计时。错误配对区分「角色不同」与「路径受阻」。保留细路径、消除环和连消进度，不覆盖角色。
- 静谧/下落：清空即一星，帮助≤3次二星，零帮助三星；无时间惩罚，自动救援不计帮助。计时模式：1500/3000分两星/三星，清空自动接下一庭。
- 结果展示模式专属徽章、星级条件、最高连消、帮助/救援次数、下一庭布局与角色种数；保存每模式每庭最佳星级。再次进入已完成局接下一庭；90秒重玩从第一庭开始。
- 保留原有三布局及角色种类逐庭提升、三模式、无解救援规则，没有添加机械百关或额外倒计时。章节徽章仅用于已有难度阶段的命名，不宣称做了新的关卡设计。

## 负责文件

- `scripts/games/link_arcade_game.gd`：续局接入、目标/评价/引导、结果、重玩修复。
- `scripts/games/link_session_store.gd`：新增校验与原子替换存档。
- `scripts/ui/link_arcade_board.gd`：进度与目标文本。保留本轮开始时已存在的 MonsterCatalog 肖像渲染。
- `tests/test_link_session.gd`：新增4项存档验证；原 `tests/test_link_redesign.gd` 未改。
- `tools/capture_link_polish.gd`：独立存档的专项渲染与交互验收。
- `docs/polish/link-captures/`：当前截图。

未改公共文件、其他游戏、link cover、规则文件或共享素材。工作区原有大量修改均保留；无提交、推送、部署、Web构建或全仓verify。

## 验证

引擎：`/Applications/Godot.app/Contents/MacOS/Godot`，4.7.2 stable，Compatibility / Apple M2 Pro。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --check-only --script res://scripts/games/link_arcade_game.gd --log-file /tmp/link-parse.log
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_link_session.gd -a res://tests/test_link_redesign.gd --continue -rd /tmp/link-polish-report --log-file /tmp/link-polish-tests.log
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/capture_link_polish.gd --log-file /tmp/link-polish-render.log
```

- 解析通过；gdUnit4两套共8项全部通过，0 errors / failures / skipped / orphans。报告 `/tmp/link-polish-report/report_3/`。测试覆盖所有模式/布局、可通关、路径转弯、稀疏救援、重力、多重集、映射持久化、损坏主档备份回退、完成标记、非法数据拒绝。
- Headless runner有 macOS 系统证书读取环境诊断（`get_system_ca_certificates ret != noErr`），不是脚本解析/运行错误；已如实保留日志。最初单测 user:// 因沙箱不可写失败，改用独立 `/tmp/test_link_polish_session.cfg` 后通过。
- 非headless专项输出 `LINK RENDER/INPUT: PASS`。覆盖440×956、440×780、320×568、320×472、834×1194、400×780；完整棋盘/密集第8庭/中后期/结算/恢复截图；44点网格步距及按钮、点按配对、拖动取消、多指、模拟鼠标过滤、暂停、局中resize、动画中重开、动画中返回后重建续局、完整清空与下一庭、90秒到期与重玩、计时局销毁重建后45.25秒/3连消/2.5秒连消窗口及角色映射精确恢复、47/34点安全区模拟。
- 图形脚本使用 `user://capture_link_polish.cfg` 及派生 `_link.cfg`，清理自己的文件，不触碰玩家进度。单测只写独立 /tmp 路径。

代表截图：`320x568-start.png`、`320x568-dense.png`、`320x568-late.png`、`320x568-result.png`、`440x956-safe-area.png`，均在 `docs/polish/link-captures/`。

## 接入与限制

无需修改公共入口，现有 LinkArcadeGame 自动接入。统一验收应运行全仓检查，并验证真实首页返回滚动位置、分享路由及PWA生命周期；本专项没有修改这些接口。实际返回续局测试通过发出 back_requested 后销毁/重建游戏实现，未运行首页完整导航。

这是 macOS 实际GPU渲染和注入输入、桌面逻辑尺寸/安全区模拟，不是iOS Safari、真机触控或Web持久化验证。浏览器强杀最多可能回退到最近2秒检查点；挂起/返回有即时保存。尚未做人工难度分布校准与独立章节地图；3000分三星是明确的初始目标，后续可依据真实游玩数据调整。RTK.md在项目与常见上级路径未找到。

## 续局待继续复查修复

统一验收发现：原先 `_restore()` 保留 begun，但重建后立即走表，会在用户看清盘面前消耗90秒局时间与连消窗口。现改为已开始存档恢复后显示仅位于棋盘内的非模态「上次花园已恢复 / 继续游戏」提示层。固定左上返回和右上菜单保持可操作；不自动打开全屏暂停菜单，也不暂停整棵场景树。

独立 `resume_waiting` 状态冻结 `_process`、棋盘点按、提示及洗牌，保留 begun、elapsed、combo_clock 和待下落状态。点击继续才解除等待并移除提示层。静谧、下落、90秒三模式一致；未开始新盘不显示继续层，重玩会清理该状态和布局回调。

新增真实渲染断言：从保存、返回、销毁游戏到重建，开启正常 `_process`，等待0.25秒后比较 elapsed、combo_clock 和盘面完全不变，确认场景树未暂停而 resume_waiting 为真；向固定左上返回按钮中心注入鼠标按下/抬起，确认 back_requested 发出一次且等待状态未解除（测试宿主不实际销毁，以继续验证按钮）；随后向「继续游戏」中心注入 InputEventScreenTouch 按下/抬起（不发送鼠标事件、不调用 pressed.emit），立即确认 resume_waiting 从 true 变为 false、棋盘输入已重新启用，等待0.2秒后确认 elapsed 增长且 combo_clock 递减。下落模式在全部六种实际尺寸中验证，90秒局使用45.25秒与2.5秒窗口，静谧局使用12秒与3秒窗口。

命令同上，复查日志为 `/tmp/link-resume-render.log`。新增截图 `440x956-sprint-resume-gate.png`、`440x956-static-resume-gate.png` 和各尺寸 `*-resume-gate.png`。此前全屏暂停面板方案已替换，以免阻挡再次进入后直接返回的Web导航流程。桌面注入点击不等同于真实Web导航、iOS真机触控。

最终非模态版本完整图形回归输出 `LINK RENDER/INPUT: PASS`，包含三模式冻结/继续、六种尺寸和左上直接返回点击断言；日志无脚本 ERROR / FAIL。已实际查看320×472提示层截图，顶部导航完整可见。未重复运行无改动的存档规则单测。


### 恢复按钮触摸拦截修复

审阅确认 BoardCanvas._input 会优先处理棋盘内触摸并标记 handled。因此在显示棋盘内恢复层前，先 cancel_gesture，再 board.set_process_input(false)；继续或重新开局时清理旧手势并 set_process_input(true)。不改共享 BoardCanvas，也不影响棋盘外固定导航。

专项脚本现使用真实注入 InputEventScreenTouch 验证继续按钮，断言等待时棋盘输入停用、触摸后 resume_waiting 为 false 且棋盘输入恢复，并保留继续后注入棋盘配对的完整流程。三模式、六种实际尺寸的非headless脚本最终输出 `LINK RENDER/INPUT: PASS`；日志 `/tmp/link-resume-touch-render.log` 无脚本错误。该验证是Godot桌面触摸事件注入，仍不是iOS真机验证。

### 既有测试命名空间复查

- `test_link_redesign.gd` 仅实例化 ClassicLinkRules，不创建 LinkArcadeGame，也没有 storage_path 或派生存档，因此无需添加清理钩子。
- `test_character_skins.gd` 使用 `user://test_character_progress_<进程ID>.cfg`；本机确实发现其 `_link.cfg` / `.bak` 残留。新进程使用不同路径，且其连连看用例每个模式/庭数循环都显式调用 `new_round()`，会执行 `_dismiss_resume()`，所以即便同进程重复运行恢复了存档，也不会停留在 resume_waiting。
- 共享 character 测试的 after 当前仅清理基础文件，派生文件清理可由统一验收维护该共享测试时补入；本专项未修改共享测试，也未删除任何该测试残留或玩家文件。未给纯规则的 test_link_redesign 添加无关清理。
- 本次收尾仅更新本文档，无游戏/测试代码变更；最终门禁无需因此追加重跑。
