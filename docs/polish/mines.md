# 扫雷专项打磨

本轮落地数字解释与失败复盘。未宣称达到记忆大挑战完整质量标准。

## 具体差距与改进

原实现数字点按在旗数不匹配时无反馈，通用结果没有失败原因，错误旗与正确旗无法区分。与记忆游戏明确目标、局后反馈相比，扫雷缺少学习闭环。

- 首击前提示九格安全，开局后解释数字和长按旗帜。
- 点击已开数字显示所需与现有旗数；明确旗帜未经验证，匹配数量不保证位置正确。
- 区分普通触雷与错误插旗导致连开触雷。
- 结果显示已翻安全格进度，允许关闭结果查看原雷局；保留缩放平移和重新开始。
- 原局红框显示踩中雷，叉号显示错误旗帜。未改变雷位、随机分布或胜负规则；辅助仍计零分。

## 负责文件

scripts/games/mines_arcade_game.gd、scripts/rules/classic_mines_rules.gd、scripts/ui/mines_arcade_board.gd、tools/mines_polish_capture.gd，以及本目录截图。未修改公共接入文件，未提交、推送、构建 Web。

## 验证

引擎 /Applications/Godot.app/Contents/MacOS/Godot 4.7.2。

- 原生非 headless：`--path . --script res://tools/mines_polish_capture.gd --log-file /tmp/mines-review.log`。
- 修改前后渲染驱动均报告 MINES RENDER INPUT: PASS。覆盖 440×956、440×780、320×568、320×472、834×1194、507×1024，注入点按、取消、拖动，尺寸改变不重开，暂停计时、重开、展开动画、中级密集盘及胜利。
- 专项 gdUnit：`--headless --path . --log-file /tmp/mines-tests.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_mines_redesign.gd --continue -rd /tmp/mines-polish-report`，3/3 通过；启动日志出现其他并行修改 classic_breakout_rules 的解析错误，不代表全仓通过。
- 独立 ArcadeProgress 存档 mines_polish_capture.cfg / test_mines_redesign.cfg，结束清理，不写玩家记录。
- 截图 docs/polish/mines/，包含各尺寸、medium、win、loss、review 和动画序列。人工查看 320×568 画面，棋格48点且底部按钮未溢出。

## 尚未完成 / 接入需求

补充实现：专属 mines_session_store.gd 保存原雷位、翻开格、旗帜、时间、辅助与旗帜模式及首次点击状态。进入自动恢复并非模态冻结，主按钮显示“继续”，需主动点按才启动计时与棋盘输入。存档类型/范围/重复/冲突校验、临时文件替换和 .bak 损坏回退；旧版本无专项存档时正常新局。按难度保存非辅助经典胜局最快用时，可在菜单查看。菜单新增固定真实雷局的数字与旗帜练习，长按左上角再点数字连开；练习标记辅助，不计最佳。切换难度、进入练习与重开会放弃当前局。

新增 tests/test_mines_polish.gd 验证损坏备份回退、首击状态、辅助保留及非法布局拒绝。渲染新增实际长按练习插旗、销毁后重建恢复原雷位与冻结断言；/tmp/mines-final.log 报告 PASS。截图 practice.png、restored.png。新增文件 scripts/rules/mines_session_store.gd、tests/test_mines_polish.gd。分难度记录使用 ConfigFile，尚无记录文件备份；对局存档具备备份。退出恢复覆盖节点移除重建，未注入导航返回按钮验证公共列表。

真机 iOS Safari、安全区、传感器、PWA、实际返回列表滚动恢复未验证。桌面 SubViewport 模拟不等于真机。复盘入口使用 GameMenu 已有容器结构，公共菜单结构调整时需同步适配。RTK.md 在项目根目录不存在。

最终专项存档测试：2/2 PASS（/tmp/mines-polish-report/report_3），使用 /tmp/mines_polish_store_test.cfg；首次 user:// 沙箱写入失败的测试已改为独立 /tmp 路径重跑，未隐瞒失败。环境打印 macOS 系统证书读取错误，与测试断言无关。渲染练习追加注入点按数字连开断言。练习不是逻辑求解保证：只教左上角一个可验证例子，余盘仍是真实雷局。

## 统一审阅后的存档修复

修复坏主档恢复后再次保存会污染备份的问题：只读取并验证旧主档自身，验证通过才将其写到 `.bak.tmp` 并替换 `.bak`；不先删除现有备份。旧主档无效时保留好备份，仅替换主档。备份写入或重命名失败会中止该次保存，保留原可恢复文件。清理包含 `.bak.tmp`。

个人纪录读取统一经 `record_seconds` 校验，只接受有限、非负 int/float；字符串、布尔、容器、null、负数与 NaN/Inf 均视为暂无记录，成绩比较不再直接转换坏类型。

实际文件回归覆盖“主档损坏→从备份恢复→保存新主档→主档再次损坏→仍从原好备份恢复”。`tests/test_mines_polish.gd` 4/4 PASS，报告 `/tmp/mines-polish-report/report_4`，日志 `/tmp/mines-store-review-tests.log`；仍有环境 macOS 证书读取提示。游戏脚本 check-only 通过（`/tmp/mines-review-parse.log`）。本次无视觉布局改动，未重复渲染。公共接口不变。

## 实例存档路径隔离修复

MinesArcadeGame 在实例构造时捕获 `captured_session_path`，`_session_path()` 始终返回此固定值；对局与 records 的全部路径均沿用它。之后即使测试清理重置 ArcadeProgress.storage_path，退出树保存也不会转向玩家存档。

新增实际节点退出测试：以独立 /tmp 路径创建游戏并开局，将尚未保存的时间设置为 123 秒，再切换全局路径并 remove_child/free；验证最初路径保存了原雷位与 123 秒，另一独立目标路径没有生成主档、备份、临时文件或 records。测试始终使用两个 /tmp 路径，不触及玩家文件。

专项 5/5 PASS，报告 `/tmp/mines-polish-report/report_5`，日志 `/tmp/mines-path-tests.log`。启动时并行 spot 素材未导入导致 spot/main 解析错误，另有系统证书提示；扫雷五项测试实际执行并通过，不视为全仓验证通过。


## 非模态恢复与导航回归

恢复不再调用 pause_game，不暂停整棵场景树，也不弹出遮挡导航的模态菜单。`awaiting_resume` 冻结计时、play 和辅助入口，field.blocked 冻结棋盘手势；原位主按钮显示“继续”，点击后解除冻结并恢复原插旗模式。重开清除冻结。返回与更多保持可点击，关闭更多菜单不会绕过继续按钮。

实际非 headless 注入检查：恢复时点击棋盘并请求辅助均不改变时间/布局；点击左上 NavigateBack 发出一次 back_requested，无确认；点击更多可打开菜单；关闭后仍冻结；点击继续后计时增加，真实长按格子成功插旗。此处验证导航信号可达，未运行共享 Web 构建或声称完成浏览器列表路由回归。原生截图 restored.png（无模态、底部继续）与 resumed.png 已更新。

专项 gdUnit 5/5 PASS（report_6）；原生日志 `/tmp/mines-nonmodal.log`。首次渲染发现空纪录默认值 null 会让 ConfigFile 打印缺键错误，已改为 -1.0 数值哨兵并重跑。保留独立存档路径，未改公共接口。
