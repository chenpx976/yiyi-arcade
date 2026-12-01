# 本轮统一品质验收（2026-12-01）

状态：本轮本地实现、原生集成、全部测试与 Web 离线验收完成。本地修改，无提交、推送或部署。以记忆大挑战的学习节奏、明确反馈和可靠进度为参照，不把所有游戏机械改为百关或倒计时。

## 责任与范围

七款专项各自维护游戏/规则/棋盘/专属存档、测试与截图；统一负责人独立改进俄罗斯方块，并审查公共导航、菜单、角色外观和 Web 构建。保留开始时已有角色复用、AGENTS、发布脚本等工作区改动，没有重置或覆盖整树。

## 差距 → 改动 → 证据

| 游戏 | 关键差距与最终改动 | 专项证据 |
|---|---|---|
| 俄罗斯方块 | 退出丢盘、三模式混用纪录、开场无就地指引 → 冻结续局、分模式纪录/竞速最快时间、落点与操作教学 | `tetris.md`；10项测试；真实长按/落下/返回恢复/密集顶出 |
| 泡泡龙 | 目标/技巧与关卡成绩不明确 → 八站目标、星级、最少用弹、稳定弹药续局；统一验收另修小屏背景溢出 | `bubble.md`；10项测试；八关求解，实触1/4/8关 |
| 打砖块 | 起步混杂机制、残局等待、退出丢进度 → 渐进教学、失球慢球、限次残局收球、逐关星级/冻结续局 | `breakout.md`；15项测试；八关规则模拟清空；五尺寸触控 |
| 推箱子 | 提示只有箭头、通关只有一行 → 站位/目标箱提示、三阶段手册、按推数评价、可撤销奖励卡 | `sokoban.md`；10项测试；12关求解，第12关逐步点按完成 |
| 连连看 | 退出丢盘、目标评价不清、计时重玩继承庭数 → 角色映射完整续局、进度与模式星级、下一庭引导、重玩修正 | `link.md`；8项测试；消除中退出恢复、完整清空、6尺寸 |
| 打地鼠 | 随机目标不稳定、重复点按误罚、无成长续玩 → 稳定供给、容错窗口、护甲反应时间、逐轮星级与冻结续局 | `mole.md`；8项测试；30种子三轮可达；恢复半破护甲实触 |
| 扫雷 | 数字无反馈、失败无解释、无续局 → 数字/旗数解释、原局复盘、实操练习、分难度纪录与原雷局恢复 | `mines.md`；3项原有规则 + 5项新增测试；备份防污染、固定存档路径与非模态继续复查通过 |
| 找不同 | 两图反复复用、小细节难辨、缺少成果留存 → 同步双图缩放、收藏/奖励、扩充真实场景 | `spot.md`；8项测试；四场景十轮，320×568逐一点击12个新差异 |

## 公共改动与复查发现

- `scripts/ui/game_menu.gd`：返回文案不再声称结束保存的对局；无回调的只读手册隐藏重开/返回操作，避免无效 Callable 错误；保留所有节点序号，兼容专项菜单。
- `scripts/core/main.gd`：找不同首页介绍随新增画境更新。既有角色主页封面、入口与保存接口保留。
- `tests/test_mines_redesign.gd`：清理仅该测试自己的续局命名空间，防止重复运行被恢复等待拦截。
- `tests/test_classics.gd`：同步新的开场等待时序，未弱化重复计分和到期检查。
- `tools/check_web_redesign.mjs`：在原七款浏览器回归中加入俄罗斯方块。
- `tools/polish_integration_capture.gd`：八款真实主路由/返回点按，完整棋盘与44点操作区域边界、首页滚动、440×956 / 440×780 / 320×568 / 834×1194 / 507×1024、顶24/底34安全区、局中尺寸与方向切换、手动暂停状态恢复。最终加强边界与只读手册版 PASS。
- 扫雷发现坏主档可能覆盖好备份，已修并通过连续损坏恢复文件回归；连连看恢复计时立即运行，已改为棋盘内主动继续，停用底层输入避免按钮吞触摸；泡泡龙重复绘制缓存旧棋盘位置，已修并通过真实主路由小屏安全区。

## 验证结果

- 俄罗斯方块最终专项：10/10，报告 `/tmp/tetris-polish-report/report_2/`，日志 `/tmp/tetris-final-tests.log`。最终真实渲染 `/tmp/tetris-polish-final-render.log` PASS。
- 公共导航与角色偏好：3 套 / 12 项全部通过，`/tmp/polish-common-report/report_1/`。角色替换与主题偏好保存未回退；首页八款仍使用各自独立封面，伙伴主题与新连连看文案一致。
- 八款主路由最终原生回归：`/tmp/polish-integration-final2.log` PASS。
- 首次全仓：197脚本解析通过；38套 / 253项中，旧 `test_classics.gd` 打地鼠用例在0.45秒寻找尚未出现的目标，产生两条失败断言。更新为先确认开场观察窗口、再等待真实露头；保留重复计分和到期断言。修正后该套20/20通过（`/tmp/polish-classics-final.log`），第二次完整门禁发现扫雷旧输入测试复用了自己的上次续局文件，冻结导致一条长按断言失败。已在该测试 before_test 清理专属派生存档，连续两次3/3通过（`/tmp/mines-repeat{1,2}.log`）。游戏代码不变，197脚本导入/解析已通过；最终38套 / 253项完整测试全通过（0 errors / failures / skipped / orphans），`/tmp/polish-all-final-tests.log`，报告 `/tmp/polish-all-final-report/report_1/`。随后120帧无界面启动通过，`/tmp/polish-boot.log`；串行 `bash tools/build_web.sh` 成功，日志 `/tmp/yiyi-polish-build.log`，无脚本/导出错误。
- `node tools/test_web_loading.cjs`、`node tools/test_pwa.cjs`、`node tools/test_pwa_concurrency.cjs`、`node tools/test_share.cjs`、`python3 tools/test_web_packs.py` 全部PASS：真实进度/失败重试、子路径路由、缓存完整性、并发上限3、更新不强制切局、20包资源归属与单游戏变更隔离。
- 实际HTTP Chromium：`node tools/check_web_redesign.mjs http://127.0.0.1:9246 http://127.0.0.1:8776/web/` PASS。八款真实路由、点按/菜单/返回、五组CSS/DPR尺寸（1/2/3）、横屏提示与离线刷新分享路由均通过，无运行时console错误。日志 `/tmp/yiyi-polish-web-browser.log`，截图同时归档 `docs/polish/web-captures/`（原始 `/tmp/yiyi-web-redesign-*.png`）。
- 最终产物39个PWA文件；20包共86,635,172字节，找不同包26,612,948字节；Web目录126,557,487字节（约126.6MB，未按HTTP传输压缩折算）。新增四张PNG已被导入、打包和完整性缓存验证。
- `node tools/check_web_packs.mjs http://127.0.0.1:9246 http://127.0.0.1:8776/web/` PASS：全部19款在断网冷刷新后进入、点按、返回，无运行时错误。日志 `/tmp/yiyi-polish-offline-all.log`，原始截图 `/tmp/yiyi-split-*.png`。
- `git diff --check` 通过。最终代码没有未解决的已知功能阻塞；不把下述真机与真人难度测评限制当作已验证结果。

截图：`docs/polish/integration-captures/` 与各专项目录。俄罗斯方块 `docs/polish/tetris/`；测试报告及日志的具体路径见专项文档。全部使用专属测试存档；不写玩家进度文件。游戏测试使用专属 user:// 文件或 /tmp，浏览器使用独立 Chromium profile `/tmp/yiyi-polish-chromium-20261201`。

## 验证边界

原生 macOS Compatibility GPU 渲染和注入触摸、桌面逻辑尺寸/安全区模拟，不能替代 iOS Safari、手指遮挡、传感器或真机分屏验证。构造密集/终局局面用于覆盖边界，不声称人类手工自然通关；求解器或球拍策略只证明可解性，不等于真人难度校准。正常返回即时保存，强杀恢复受各游戏1–3秒检查点限制。用户引用的 RTK.md 未在项目及常见上级路径找到，遵守已提供 AGENTS 与现存技能。


## 文件索引与本地试玩

- 八款主脚本：`scripts/games/{tetris,bubble,breakout,sokoban,link,spot,mole,mines}_arcade_game.gd`；对应棋盘 `scripts/ui/<id>_arcade_board.gd`。各专项的具体规则/棋盘改动范围见对应交付文档，原有角色外观改动保留。
- 新续玩/记录模块：`scripts/games/tetris_session.gd`、`scripts/core/bubble_campaign_store.gd`、`scripts/core/breakout_campaign_store.gd`、`scripts/games/link_session_store.gd`、`scripts/games/spot_journal_store.gd`、`scripts/rules/mole_progress_store.gd`、`scripts/rules/mines_session_store.gd`；推箱子沿用并强化自身旧存档模块。
- 新找不同画册：`scripts/ui/spot_journal_menu.gd`；新增PNG及导入配置、热点和来源在 `assets/redesign/spot/`，四张图均1536×1024且开启mipmaps。
- 公共代码与回归：`scripts/ui/game_menu.gd`、`scripts/core/main.gd`、`tests/test_classics.gd`、`tests/test_mines_redesign.gd`、`tests/test_tetris_redesign.gd`、`tools/capture_tetris.gd`、`tools/polish_integration_capture.gd`、`tools/check_web_redesign.mjs`。每款新增专项测试、捕获脚本与截图路径见对应 `<id>.md`；没有改共享验证或构建门禁以绕开失败。
- 本地预览：`http://127.0.0.1:8776/web/`；HTTP服务从 `builds/` 提供 `/web/` 子路径。仅本机预览，没有发布到公网。浏览器隔离测试进程完成后关闭，HTTP预览保留供试玩。
- 生成目录 `builds/` 没有提交；工作区没有执行提交、推送、分支切换、worktree或部署。
