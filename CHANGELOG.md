## 0.6.19

- 修复把图片存成 JPEG / HEIC 时失败，并提示「无法存储」而不是「无法打开图片」

## 0.6.18

- 转换格式：PNG、TIFF、BMP、WebP 按原图像素无损写入；JPEG 与 HEIC 使用最高质量 1.0
- 图片没有改过、又存成原来的格式时，直接复制原文件，不再重新压缩
- 存储和存储为也不再把 JPEG / HEIC 写成 0.92

## 0.6.17

- 打印面板与系统「预览」一致，并跟随系统显示中文：自动旋转、缩放以适合、打印整个图像或充满整页、每页份数
- 打印预览会随这些选项和纸张变化

## 0.6.16

- 线宽选择改成「预览」那样：按钮上是当前粗细的横线，点开从上到下由细到粗，带勾选

## 0.6.15

- 窄窗口按「预览」来排：主栏只留翻页 / 缩放 / 旋转 / 标注 / 裁剪，其余进 `>>`；点「标注」才出现第二行画笔和颜色（窄时颜色、线宽、字号收成菜单）

## 0.6.14

- 修好窄窗口工具条：按窗口宽度折成两行或显示「标注 / 更多」，悬浮提示跟在对应图标下面

## 0.6.13

- 窗口变窄时工具条不再左右滑：够宽仍是一行；中等宽度折成两行；再窄则「标注」「更多」弹出，翻页缩放和存储始终在

## 0.6.12

- 顶部工具图标悬停显示名称（翻页、缩放、裁剪、标注、颜色、粗细、字号等），不再只靠系统延迟提示

## 0.6.11

- 文字可加微信式彩色圆角背景：工具条「A」开关，底用当前颜色，字自动用对比色（黄/白底用深色字）
- 输入时就能看到底；已有文字选中后再开/关也会改

## 0.6.10

- 标注手感更接近「预览」：圆形蓝色控点、实心箭头、平滑笔迹、高亮带圆角、文字不再描一圈粗黑边
- 裁剪框改为细白实线加小圆点；选中虚线更细；控点上换成缩放光标
- 输入文字时不再盖一块灰底，字重和画上去的一致

## 0.6.9

- 文字输入结束（回车或点空白）立刻回到「浏览」选择光标，不必再点一次工具；Esc 取消输入同样切回浏览

## 0.6.8

- 裁剪更接近「预览」：八个控制点、拖中间移动、Shift 正方形、实时像素尺寸、⌘A 全选、回车或双击裁切
- 标注补上直线、圆角矩形、高亮；矩形 / 圆角 / 椭圆可填充或描边；Shift 约束正方形、正圆或 45° 直线
- 检查器显示 DPI、描述文件、相机、镜头、曝光、拍摄时间；调整大小可按百分比
- 从剪贴板新建（⌘N）；移除背景（主体抠图）
- 仍不做 PDF、签名、连续互通、iCloud 文稿

## 0.6.7

- 文字点一下就能改，输入框贴着字、字号和画上去的一样，不再弹出一块很大的框也抢不走键盘

## 0.6.6

- 看图里直接做「预览」常用修图：裁剪（⌘K）、调整颜色、调整大小、检查器（⌘I），不用再切到预览再切回来翻页
- 标注增加椭圆；框选后 ⌘C 只拷贝选区

## 0.6.5

- 最细一档是发丝线（约 0.5pt），不再像马克笔
- 点选和选中虚线贴着笔画外边，矩形只点边框，不再用一大圈包围盒

## 0.6.4

- 已有标注可改：点选后改颜色 / 线宽；箭头和矩形可拖端点拉伸；画完自动选中便于接着改
- 文字：点一次选中，再点或双击改内容；工具条单独调节字号（小 / 中 / 大 / 特大）
- 改文字不再因为误提交而丢内容；颜色点也加大了点击区域

## 0.6.3

- 最细那档线宽按钮点得中；画上去的细线也更容易点选

## 0.6.2

- 标注线条可调细 / 中 / 粗 / 特粗；文字大小跟着走
- 选中标注后再点颜色或粗细，改的是当前这项
- 撤销按真实操作回退（移动、改色、改字），不再误删另一笔
- 选中标注时 Delete 只删标注，不会把整张图丢进废纸篓
- 画笔点一下可以打点

## 0.6.1

- 标注画在图片文档里，不再盖住顶部工具条
- 已有文字可再点编辑；标注可选中后拖动，Delete 删除选中项

## 0.6.0

- 窗口顶部工具条：翻页、缩放、旋转翻转、画笔 / 箭头 / 矩形 / 文字标注、颜色、存储、打印
- 标注画在图上，存储时按原图分辨率写入；Esc 退出标注回到浏览

## 0.5.0

- 向左 / 向右旋转 90°（⌘L / ⌘R）、水平 / 垂直翻转
- 拷贝图片、存储 / 存储为（按原图分辨率重放旋转翻转，不会把屏幕预览图写回文件）
- 打印（⌘P）；未保存更改时翻页、打开或退出会询问
- 图像菜单与右键菜单可做上述操作；⌘Z 撤销上一步

## 0.4.9

- 放大以指针/手势位置为焦点，不再锚在画布左下角（适配时左右留白消失会看起来往左跳）

## 0.4.8

- 打开变慢、关掉后又自己打开：去掉每次打开都 `openApplication` 自己（会绕 Launch Services，关闭后延迟回调还会把 Flip 拉起来）
- 单窗口改为 `Window`，避免 WindowGroup 关了再新建一个

## 0.4.7

- 根因：`handlesExternalEvents(matching: [])` 让窗口场景拒绝访达打开事件，系统不把 Flip 切到前台；后台再 `activate` 会被忽略
- 改为现有窗口认领 `*` 外部事件，并用 Launch Services 激活自己；多余窗口会关掉

## 0.4.6

- 访达双击打开后强制把主窗口提到最前（从访达接管激活，并用 `orderFrontRegardless`；0.4.5 的 `activate` 会被新系统忽略）

## 0.4.5

- 从访达双击 /「打开方式」打开图片后，把 Flip 窗口提到最前（不再留在访达下面）

## 0.4.4

- 图片类型 `LSHandlerRank` 改为 Default，便于系统把 Flip 当作首选看图软件
- 应用菜单新增「设为默认看图软件」：一次登记 JPEG / PNG / HEIC 等常见格式（访达「全部更改」每次只改一种）

## 0.4.3

- Help 菜单改为应用内使用提示（文案与启动 `tipsMessage` 相同），不再弹出系统「Help isn’t available for Flip」
- 帮助对话框与帮助菜单均可打开 https://www.ak129.cn/flip/

## 0.4.2

- 「不更新」只关闭本次启动的更新对话框，下次启动仍会检查更新（不再永久跳过）
- 不再写入或读取 `updateCheckDontAskAgain`；以前点过「不更新」的用户也会重新收到提示

## 0.4.1

- 就地更新重启后不再重复弹出「使用提示」（合并窗口里已看过）

# Changelog

## 0.4.0 — 2026-09-15

- Combine launch tips + update into **one** dialog (tips-only / update-only / both)
- 「前往更新」downloads the faster of `giteeAsset` / `githubAsset` and **in-place updates** the existing Flip.app (stage Contents → helper swap → clear quarantine → relaunch)
- If the bundle is not writable, fall back to opening the download URL with a clear alert
- Release builds: App Sandbox **off** (network client kept) so ad-hoc signed Flip.app can rewrite itself; Debug keeps Sandbox
- Preference keys unchanged: `launchTipsDontShowAgain`, `updateCheckDontAskAgain`

## 0.3.0 — 2026-09-15

- Launch tips dialog (OK / Don’t show again); shown every launch until dismissed
- Online update check against `https://www.ak129.cn/flip/version.json` (timeout ~6s, fail silent)
- Update prompt: race `giteeAsset` vs `githubAsset`; fallback other zip → release pages → site
- App Sandbox outgoing network client entitlement for the version feed

## 0.2.0 — 2026-09-15

- Product renamed to **Flip** (repo: `flipview`)
- MIT license; bilingual README; About credits link to www.ak129.cn
- Performance: screen-sized decode, memory cache, delayed serial ±2 prefetch
- ExFAT-friendly folder listing (extension-only, async open)
- Context menu: open folder / Reveal in Finder / Open With
- Trackpad one-flip-per-gesture; side click + arrow cursors

## 0.1.0

- Initial SwiftUI/AppKit viewer (same-folder paging)
