# 打地鼠：果园守卫

## 接入

- 独立入口 `scripts/games/mole_arcade_game.gd`，类名 `MoleArcadeGame`，继承 `ArcadeGame`，`game_id = "mole"`。集成者将 main 的 mole 分支实例化为该脚本即可；沿用 `back_requested` 和父类菜单、结算、独立游戏统计。
- 棋盘 `scripts/ui/mole_arcade_board.gd` / `MoleArcadeBoard`，规则 `scripts/rules/classic_mole_rules.gd` / `ClassicMoleRules`。
- 新封面 `scripts/ui/mole_arcade_cover.gd` / `MoleArcadeCover`：在 GameCover._ready 的 mole 分支中按 tetris 相同方式实例化，设置 FULL_RECT 后 add_child 并 return。不要继续使用旧图片封面。
- 保留主入口的方向遮罩与暂停所有权逻辑；独立试玩脚本只验证竖屏窗口，不替代主入口横屏集成回归。
- 旧 `tests/test_classics.gd::test_mole_no_double_hits_and_expiry_ends_round` 的 30 秒与刚生成即可命中假设已失效，应由集成者调整为新规则（18 秒、露头至少 0.12 秒），或迁移到本专项测试。旧 ClassicGame 文案亦不再适用；实际入口需改为本实现。

## 玩法与表现

三轮，每轮18秒，命中目标分别10/12/14只。未达标结束，达标后主动进入下一轮，第三轮达标获胜。第一轮普通与金色地鼠；第二轮18%兔子；第三轮增加头盔地鼠。头盔两次命中，第二次才计目标。普通10分，金色30分，每连续5只加一档倍率，最高4倍；漏掉地鼠、点空和误点兔子断连。兔子扣25分，最低0分。轮间保留连击和分数。

生成间隔0.80/0.67/0.54秒，露头生命周期1.77/1.59/1.41秒。规则独立于渲染。所有动画使用单个本地时钟与效果列表，无异步结算计时器；重开清空效果，树暂停冻结规则与动画。

美术为本次原创代码矢量，无新增位图/第三方素材：深绿果园、暖铜洞口、奶油色面颊、金冠奖励、金属头盔、兔耳与绿围巾。冒头0.18秒、退场0.22秒，命中有扩散线圈、浮动分数、连击音调，第一次击盔立即移除头盔。封面复用同一角色绘制。字体沿用项目已许可字体。

触控继承 BoardCanvas 的单指追踪、模拟鼠标过滤、拖动不算点按、取消事件过滤；重布局取消未完成手势。最小手机每个洞口有效区域大于44逻辑点。父类 ArcadeUI 保留安全区、44点导航及菜单操作；DPR不参与字号计算。没有离屏纹理，不额外分配高分辨率渲染目标。

## 验证（Godot 4.7.2 stable，macOS / Apple M2 Pro）

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --log-file /tmp/mole-tests.log --script res://tools/GdUnitCmdTool.gd -a res://tests/test_mole_redesign.gd -rd /tmp/mole-redesign-reports --continue
/Applications/Godot.app/Contents/MacOS/Godot --path . --log-file /tmp/mole-capture.log --script res://tools/capture_mole_redesign.gd
```

- 专项 gdUnit4：4/4通过，0错误、0失败、0孤儿；测试计分/倍率/重复命中/头盔/兔子/三轮推进/失败/未开始不计时/露头保护/重置。
- 原生 Compatibility 窗口：440×956、440×780、320×568、768×1024、390×700 五尺寸通过。注入真实 InputEventScreenTouch 路径，验证取消不命中、点按命中、破盔、树暂停冻结、窗口变化保持分数、重开清空效果；密集第三轮九洞全部填充后截图。首次测试发现缩小窗口不收缩，已修复并重跑通过。
- 捕获存档路径预先设为 `user://test_mole_capture.cfg`，不触碰玩家存档；报告独立在 `/tmp/mole-redesign-reports`。没有运行共享 Web 构建/全套验证。
- 测试启动期间 macOS 系统CA证书读取提示不影响4项规则用例；正式渲染复测输出 `MOLE CAPTURE PASS`，无脚本错误。
- 原生截图： [440×956](mole/440x956.png)、[440×780](mole/440x780.png)、[320×568](mole/320x568.png)、[iPad尺寸](mole/768x1024.png)、[分屏宽度](mole/390x700.png)。
- [原生冒头与命中动画 GIF](mole/animation.gif)，由24帧真实渲染截图编码；捕获脚本可重新生成 `/tmp/mole-animation-*.png`。

## 限制与集成后检查

未做iOS Safari、真机触控/系统安全区、浏览器DPR/PWA、横屏遮罩联动验证。五种尺寸是桌面窗口模拟，不是设备实测。新封面已解析检查，实际首页排列由集成者接入后验证。当前使用完整三轮单一挑战模式，不保存进行中的限时局，仅沿用 ArcadeProgress 保存结算统计。未改任何公共文件、其他游戏或配置，也未提交、推送或部署。仓库所引用 RTK.md 在本项目根目录不存在，本轮依项目AGENTS执行。
