# spot 专项打磨交付（2026-12-01）

## 基准与实际差距

读过记忆大挑战的 game、levels、result、journey menu、campaign store。可借鉴的是清晰评价、永久成果、可重访目标和可靠续玩，不是复制百关或倒计时。

先运行原版专项真实渲染并注入点按：`/tmp/spot-polish-before.log` 为 PASS。核对茶屋/星夜的 12 处图像与 shader 热点，均存在实际物件变化，未发现空答案。明确不足：仅两场景反复六轮，后期背位置；320×568 双图单幅仅约 228 点宽，原来 44 点触区不能解决图像细节小；单图放大需反复切换 A/B，增加短时记忆负担；结束仅一行星级、六轮成果没有永久保存；主存档能解析但类型错误时没有备份回退。

## 已实现

- 新增独立原画 **雨后花房、雪山邮站**，4 张 1536×1024 PNG，12 处新物件变化。四场景十轮：前六轮的编号、差异子集、场景映射完全不变；7/8 轮各四处初见，9/10 轮各六处完整观察。旧六轮仍能正常续玩。花房有钟针方向、提手、果实种类、花朵种类、园艺工具、幼苗；邮站有灯光、鸟屋入口形状、风向袋、提手、篮中礼物、帽子。不是原图换色或随意装饰叠加。
- 放大模式改为 **同步双图**：两块独立裁剪窗，同一缩放与平移，拖任何一幅都能直接对照；不再必须切换单图。仍可回完整双图。提示定位同步移动两图，命中只发生在可见窗内。缩放、resize、重开都取消旧手势。
- 新增可滚动 **画页收藏** 和完成奖励页，展示原画、找到数量、点错/提示次数、本轮星级、永久最佳星级、总收藏。十轮可直接重访；完成可下一轮、欣赏双图、直接返回列表。三星标准明确：无提示且点错不超过两次，用时不惩罚。没有增加倒计时。
- 新存档模块保持原 `scene` 字段与文件名；`album` 是增量字段。校验关卡、命中索引/重复、计数类型/范围、有限用时与星级；解析错误和语义损坏均回退 `.bak`。临时文件替换；仅健康主文件可覆盖备份。六格收藏自动迁移到十格，低星重玩不覆盖高星。保存失败有可见提示。
- 完成菜单由轮次 serial 校验的 deferred 调用打开，重开关闭旧结果，不存在遗留计时结算或动画 callback。发现光圈与提示沿用原反馈，绘制被裁剪在对应图片窗口内。

## 内容审阅与来源

完整提示词、原始生成路径、许可说明在 `assets/redesign/spot/POLISH_PROVENANCE.md`。原有来源仍在 `PROVENANCE.md`。原生 imagegen 工具未披露模型版本，未使用外部素材或品牌。

坐标见 `assets/redesign/spot/hotspots.json`、`ClassicSpotRules.GREEN_HOTSPOTS/SNOW_HOTSPOTS`。shader 与命中共用规则坐标；非激活区域 A/B 使用相同状态，区域外始终同一 base，避免全幅生成漂移变成未登记答案。所有新增图 mipmaps 已开启。

逐处审阅发现：花房花朵、工具、果实均同时改变轮廓和颜色；邮站提手是最小变化（源图约98×49像素），应使用同步放大比较；320点宽时放大图宽至少640点，提手可见约41×20点，命中至少44×44。此处未虚称所有细节在缩略全图都很大。全部新差异的完整变化轮廓均位于混合区域内部。

## 负责文件

- 修改：`scripts/games/spot_arcade_game.gd`、`scripts/ui/spot_arcade_board.gd`、`scripts/rules/classic_spot_rules.gd`。
- 新增：`scripts/games/spot_journal_store.gd`、`scripts/ui/spot_journal_menu.gd`（及 Godot 自动 UID）。
- 素材：`assets/redesign/spot/greenhouse_{base,edit}.png`、`snow_post_{base,edit}.png` 与各 `.import`、`hotspots.json`、`POLISH_PROVENANCE.md`。
- 验证：`tests/test_spot_polish.gd`、更新 `tests/test_spot_redesign.gd` 覆盖十轮；`tools/spot_polish_capture.gd`；旧 `tools/capture_spot_redesign.gd` 变为兼容入口，继承新回归，截图现在写入 polish 目录。
- 文档/截图：本文件与 `docs/polish/spot-captures/`。

未改公共 UI、主入口、角色池、项目配置或其他游戏；未运行全仓 verify / Web 构建，未提交、推送或部署。

## 验证

引擎 `/Applications/Godot.app/Contents/MacOS/Godot`：`4.7.2.stable.official.ed1daf0bf`，macOS Compatibility / Apple M2 Pro OpenGL。图形运行需宿主允许窗口；截图未使用 headless。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --editor --import --log-file /tmp/spot-polish-import-mips.log
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/GdUnitCmdTool.gd -a res://tests/test_spot_polish.gd -a res://tests/test_spot_redesign.gd --continue -rd /tmp/spot-polish-report --log-file /tmp/spot-polish-final-tests.log
/Applications/Godot.app/Contents/MacOS/Godot --path . --script res://tools/spot_polish_capture.gd --log-file /tmp/spot-polish-final-render.log
```

规则/存档：**8/8 通过，0 错误、0 失败、0 orphan**。报告 `/tmp/spot-polish-report/report_2/`。覆盖十轮全部变化、唯一命中、44点触区、提示不自动解题、星级、旧六轮/六格成绩迁移、最佳成绩保持、语义损坏回退、损坏主文件不能污染好备份。

真实渲染与注入输入：**最终回归 PASS**（含320×568全部12处新差异逐一点击）。结果见 `spot-captures/verification.txt` 和 `/tmp/spot-polish-final-render.log`。驱动覆盖 440×956、440×780、320×568、834×1194（iPad尺寸）、375×800、512×768（分屏尺寸）；检查44点按钮、取消、拖动、多指、重复模拟鼠标、重复命中不罚、错误点击冷却、提示、同步双图平移、全部十轮可完成、奖励/收藏保持、暂停、横屏提示、局中resize、继续原局、发现反馈中重开、返回信号、安全区上下44/34点模拟。独立存档为 `user://spot_polish_profile.cfg`、`user://spot_polish_scene.cfg`，测试结束清理，未写玩家进度。

截图：

- `440x780-ready.png`：花房四差异初见。
- `320x568-ready.png` / `320x568-zoom.png` / `320x568-complete.png`：雪山六差异密集、放大、奖励。
- `round-01.png` … `round-10.png`：全部轮次完整双图。
- `detail-9-*.png`、`detail-10-*.png`：新场景逐热点放大并找到的证据。
- `small-detail-9-*.png`、`small-detail-10-*.png`：320×568 每处新差异找到前的对照。
- `album.png`、`safe-insets.png`、`landscape-paused.png`：收藏、安全区模拟、横屏暂停。

## 接入需求与限制

现有 spot 工厂/分享入口无需修改，专属脚本直接接入；请统一验收执行公共回归与 Web 构建，确认新增 PNG 被导出与 PWA 缓存。README.md 第26行仍写“两组成对场景、六轮观察”，需统一改为“四场景十轮、同步放大与画页收藏”；本专项未抢改公共文件。图像多了约四张高分辨率 PNG 的载荷，Web首载/缓存体积需由统一构建测量。

桌面 SubViewport 尺寸模拟和注入触摸 **不等于 iOS Safari 真机、触屏手感或传感器验证**。没有在这里宣称真机已达标。安全区以游戏控件外部44/34点留白模拟，没有伪造系统 API 返回值。十轮是有限观察旅程，不是无限随机找不同；重访同一场景仍会熟悉物件，但后半程现在有两处不同构图、不同物件的实际新场景。
