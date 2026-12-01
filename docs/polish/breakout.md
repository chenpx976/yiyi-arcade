# 打砖块专项打磨 · 2026-12-01

## 基线与取舍

对照记忆大挑战的分阶段教学、关卡目标、逐关评价和可靠续玩，先运行原生 `capture_breakout_redesign.gd`，实际注入点按、拖动。基线通过，但发现第一关同时包含普通/装甲/爆破；只累计公共最高分，没有逐关目标和跨进程续玩；最后几块砖只能反复等待；道具慢球以 S 表示；长屏球拍下方没有明确的手指操作带。

保持八关、经典单球反弹、装甲两击、爆破邻域、钢墙、三个道具和原有微步碰撞。没有加倒计时、关数或角色素材。学习节奏和容错优先，保留玩家控制反弹角度的技巧空间。

## 实现

- 第一关只用普通砖，第二关引入装甲，第三关引入爆破，第四关引入钢墙；后四关保留组合布局。每关发球前显示该关技巧，顶部明确剩余可清除砖数。
- 基础球速235–305，随击碎数每块增加1.2，上限360。失球后的下一次发球提供5秒慢球，不减少砖数、不改击球角度。慢球道具仍是12秒。
- 剩余不超过3块且8秒未打中可破坏砖时，出现44点高整行「收球瞄准」。每局限一次，无扣球；收回球后玩家可移动球拍，虚线指向最近可破坏砖再发球。不会直接消砖、穿钢墙或修改命中判定。
- 掉落符号改为「宽 / 慢 / 盾」，保留拾取扩散圈、中文时长反馈、效果倒计时和护盾线。球拍下方增加拖动提示带；整个球场仍可拖动，提示带不是独立狭窄点击目标。
- 按通关剩余球数评价1–3星，独立保存每关最高星级和分数；选关显示已获星，所有关仍可自由选。结算增加大号金色星级、个人最佳、下一目标和「再练本关」，保留下一关与直接返回。
- 新增独立 `breakout_campaign_store.gd`。每3秒以及暂停、失焦、退出、重开时保存完整规则快照；完整物理步结束后保存，包含原始砖位对应血量、球位置/速度、球拍、生命、连击、道具及剩余计时、收球资格。续玩冻结球，明确点「继续」才恢复；失焦同样冻结并取消手势和方向键。
- 快照版本1，按关卡原始砖阵校验数量、血量、不可破坏砖、销毁数、类型、数值边界及有限向量；恢复校验失败不部分修改规则。临时文件写入后替换，保留 `.bak`，主档语法或内容损坏会读取备份，坏主档不会覆盖好备份。旧版没有中途存档，继续保留公共最佳分文件，新档独立新增，不重写旧成绩。

## 负责文件

- `scripts/games/breakout_arcade_game.gd`
- `scripts/rules/classic_breakout_rules.gd`
- `scripts/ui/breakout_arcade_board.gd`
- `scripts/core/breakout_campaign_store.gd`（新增）
- `tests/test_breakout_polish.gd`（新增）
- `tools/breakout_polish_capture.gd`（新增）
- 本文与 `docs/polish/breakout/` 截图。

未改公共外壳、其他游戏、共享素材、Web、项目配置。没有提交、推送、部署、共享Web构建或全仓验证。

## 验证证据

Godot 4.7.2 stable / macOS Apple M2 Pro / Compatibility 原生渲染。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/breakout-parse.log --check-only --script res://scripts/games/breakout_arcade_game.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/breakout-tests.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_breakout_redesign.gd -rd /tmp/breakout-polish-report --continue
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/breakout-polish-tests.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_breakout_polish.gd -rd /tmp/breakout-polish-report/new --continue
/Applications/Godot.app/Contents/MacOS/Godot --path . --log-file /tmp/breakout-polish-capture.log --script res://tools/breakout_polish_capture.gd
```

原有9项 + 新增6项，合计15项通过，0 errors / failures / skipped / orphans。新增覆盖教学顺序、失球慢速、残局条件/限次/瞄准、快照往返与拒绝非法数据的原子性、真实文件损坏回退/最佳成绩不回退、30/60/120帧装甲碰撞，以及全部8关通过球拍跟随控制实际规则模拟清空。后者证明该控制策略能通关，不代表真人难度测评。

首次新存档测试在沙箱不可写的 user 目录失败，改用 `/tmp/breakout_polish_store_test.cfg` 并显式断言保存返回 OK 后通过；没有把写入失败当作持久化成功。原生截图运行使用 `user://breakout_polish_capture.cfg` 与派生的专用续玩文件，结束后清理，绝不访问玩家成绩。测试运行器打印系统 CA 证书警告，专项断言无错误。

最终原生输出 `BREAKOUT POLISH RENDER INPUT: PASS`。440×956、440×780、320×568、834×1194、500×700 各有第1关初期、第4关道具局面、第8关密集局面截图；点按发球、拖动和第二指过滤；真实点按暂停、继续、返回；局中resize不重开；暂停不移动球；动画后重开清空旧效果。另检查失焦冻结、销毁并新建游戏后的完整续玩、实际点按收球、小屏44点收球按钮与不溢出、结算布局、44顶部/34底部安全区模拟。取消手势和重复模拟鼠标由原有专项测试覆盖。

截图是实际Godot渲染，非headless。中后期、残局与结算通过设置规则局面/调用命中接口构造，触控由 viewport 注入；不声称手工自然打通八关。

## 截图

- [长屏初期](breakout/440x956-ready.png)
- [短屏中期道具](breakout/440x780-middle.png)
- [小屏密集第8关](breakout/320x568-late.png)
- [iPad中期](breakout/834x1194-middle.png)
- [分屏局中](breakout/500x700-play.png)
- [小屏残局收球](breakout/320x568-cleanup-offer.png)
- [收球瞄准](breakout/cleanup-aim.png)
- [恢复进度](breakout/resume.png)
- [小屏结算](breakout/result.png)
- [长屏结算](breakout/440x956-result.png)
- [安全区模拟](breakout/440x956-safe-area.png)
- `animation-00.png` 至 `animation-23.png`：原生爆破动画帧。

## 接入与限制

现有 `BreakoutArcadeGame` 入口不变，内部自行创建专用存档，统一验收无需注册新全局类或修改共享文件。保留 `back_requested`、`new_round`、`pause_game` 和公共成绩接口。未改分享路由、PWA、列表滚动位置、安全区外壳，统一验收仍需做主入口返回位置、横屏恢复、Web存储/DPR/PWA回归。

这是桌面原生尺寸模拟与注入触控，未做iOS Safari、真机手指遮挡、真机触控延迟或传感器验证。退出/暂停会即时保存，异常进程终止最多回退到约3秒前的快照；磁盘不可写仍可能无法持久化，结算会显示保存失败。存档版本暂只接受v1，今后改变砖阵时应迁移或升版，不能悄悄按新砖阵解释旧快照。UI仍复用公共GameMenu结构，公共菜单结构变更时应同步回归此专项。
