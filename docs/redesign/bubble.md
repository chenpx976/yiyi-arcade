# 泡泡龙重做交付：潮汐实验室

## 集成入口

- `scripts/games/bubble_arcade_game.gd`：`BubbleArcadeGame extends ClassicGame`，`game_id = "bubble"`，继承 `back_requested`、`ArcadeProgress` 结算、返回列表与暂停菜单约定。
- `scripts/ui/bubble_arcade_board.gd`：`BubbleArcadeBoard extends BoardCanvas`。
- `scripts/rules/classic_bubble_rules.gd`：规则和精确弹道；`campaign=true` 为新关卡模式。旧 `ClassicGame` 调用仍保留五次未消除加两排的兼容逻辑。
- `scripts/ui/bubble_arcade_cover.gd`：`BubbleArcadeCover extends Control`。创建实例铺满封面容器，鼠标忽略，不拦截首页卡片。

集成者需在 `main.gd` 的 bubble 路由创建 `preload("res://scripts/games/bubble_arcade_game.gd").new()`，并在 `game_cover.gd` 对 bubble 挂载专属封面。继续使用主程序的 safe_frame、方向提示/暂停、网页路由与返回列表滚动恢复；本次没有修改任何公共文件。首次编辑器扫描会生成新脚本 UID。原生截图工具直接实例化入口，不依赖主入口改动。

## 玩法与手感

经典六邻接蜂窝网格，三颗同色相连消除，失去顶部连通性的泡泡掉落。三种颜色附圆/菱形/三角符号。交换当前/下一颗免费；弹药耗尽或泡泡进入第十行失败，可以原样重试。

八个确定性手工布局：同色桥、双翼、信标救援、侧廊拱门、三座桥、错层阶梯、分散悬岛核心、层叠核心。清空和救援目标交替，后期核心颜色分散，需要先形成同色组再解开上方连接；难度不是增加颜色。救援信标可被消除或掉落。初始弹药分别 8/9/10/11/12/13/14/16；剩余 0–1、2–3、4+ 发为一/二/三星。关卡菜单全部开放，完成后可下一关，也可重玩本关。

瞄准使用解析射线与半径 40 的扩张圆相交，先取最近碰撞，再计算侧墙反射和相邻空格。预览与飞行共用同一路径，不使用不同步的离散模拟。点按或拖动松手发射；发射器下方松手取消。吸附 0.14 秒、同色爆破 0.28 秒、悬空重力掉落 0.56 秒，分别播放；动画期间禁止再发射和交换。重开直接清空阶段状态，无悬挂 Tween 或延迟计时器。结果沿用轮次 serial 防止旧结果弹窗。

长屏扩展发射距离，网格和圆形比例不变；局中 resize 不重开，已发射路径不被改写。继承 BoardCanvas 的触摸取消、第二指忽略、模拟鼠标过滤，普通控件至少 44 点。布局复用 ArcadeUI；主程序 DeviceLayout 安全区容器必须保留。纯 Canvas 原创美术来源见 `assets/redesign/bubble/ART.md`。

## 验证

引擎：Godot 4.7.2 stable，macOS Apple M2 Pro，原生 OpenGL Compatibility。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --log-file /tmp/bubble-tests.log --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_bubble_redesign.gd --continue -rd /tmp/bubble-gdunit
/Applications/Godot.app/Contents/MacOS/Godot --headless --log-file /tmp/bubble-solver.log --path . --script res://tools/solve_bubble_redesign.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --log-file /tmp/bubble-solver-tall.log --path . --script res://tools/solve_bubble_redesign.gd -- 680
/Applications/Godot.app/Contents/MacOS/Godot --log-file /tmp/bubble-render.log --path . --script res://tools/capture_bubble_redesign.gd
```

- 专项 gdUnit：6/6 通过，0 errors / failures / orphans。包括 8 关 × 31 个角度预览与真实落点一致、帧步独立性、爆破与掉落事件、目标连通性、弹药失败/确定性重试、模拟鼠标/暂停/重开。
- 自动可解性检查：标准发射位置八关分别 3/2/2/2/4/4/10/12 发完成；长屏位置分别 3/2/2/2/4/4/10/7 发完成。是可解证明与回归策略，非最优解或真人难度评估。
- 原生渲染/输入脚本：`BUBBLE RENDER/INPUT: PASS`；440×956、440×780、320×568、320×472、834×1194、390×844；覆盖首关、第八关密集布局和第三关动画。真实注入点按、拖动、取消、多指；确认发射一次、暂停冻结、局中 resize 不重开、失败结果的重试按钮、44 点按钮和底栏无溢出。
- 独立进度文件 `user://test_bubble_redesign.cfg` / `user://capture_bubble_redesign.cfg`，不触及玩家存档；报告 `/tmp/bubble-gdunit/`。无共享 Web 构建或全套验证。
- 沙盒无界面运行会打印 macOS CA certificate 系统警告；专项测试自身无脚本错误，原生渲染日志无此警告。

## 实际渲染证据

![长屏](bubble/440x956.png)
![小屏后期](bubble/320x568.png)
![平板后期](bubble/834x1194.png)

其他截图在 `docs/redesign/bubble/`。`animation.mp4` 为真实原生渲染逐帧合成，覆盖发射、吸附、消除与悬空掉落；截图工具可以重新生成全部序列帧。

## 已知边界

未做 iOS Safari、真机触控、传感器、PWA 和 Web DPR 验证；这些由集成回归执行。截图是桌面 SubViewport 尺寸模拟，不能当作真机证据。方向暂停和安全区沿用主程序，不在独立入口重复实现。进度只记录既有 ArcadeProgress 的成绩/局数；没有新增跨关闭恢复单局或单关星级存档。八个精选关卡是本次完整内容，非无限随机关卡。
