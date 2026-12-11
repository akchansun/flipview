import Foundation
import SwiftUI

enum LanguagePreference: String, CaseIterable, Identifiable {
    case system
    case english
    case chineseSimplified

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .system: return "System / 跟随系统"
        case .english: return "English"
        case .chineseSimplified: return "简体中文"
        }
    }
}

enum ResolvedLanguage {
    case english
    case chineseSimplified
}

@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    private static let defaultsKey = "appLanguagePreference"

    @Published var preference: LanguagePreference {
        didSet {
            UserDefaults.standard.set(preference.rawValue, forKey: Self.defaultsKey)
            objectWillChange.send()
        }
    }

    var resolved: ResolvedLanguage {
        switch preference {
        case .english:
            return .english
        case .chineseSimplified:
            return .chineseSimplified
        case .system:
            let code = Locale.preferredLanguages.first ?? "en"
            if code.hasPrefix("zh") {
                return .chineseSimplified
            }
            return .english
        }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.defaultsKey),
           let pref = LanguagePreference(rawValue: raw) {
            preference = pref
        } else {
            preference = .system
        }
    }

    func t(_ key: L10n.Key) -> String {
        L10n.string(key, language: resolved)
    }

    func format(_ key: L10n.Key, _ args: CVarArg...) -> String {
        String(format: t(key), locale: resolved == .chineseSimplified ? Locale(identifier: "zh_CN") : Locale(identifier: "en_US"), arguments: args)
    }
}

enum L10n {
    enum Key: String {
        case appName
        case openImage
        case openFolder
        case moveToTrashEllipsis
        case moveToTrash
        case moveToTrashQuestion
        case moveToTrashMessageNamed
        case moveToTrashMessage
        case cancel
        case ok
        case viewMenu
        case previousImage
        case nextImage
        case zoomIn
        case zoomOut
        case fitToWindow
        case actualSize
        case startSlideshow
        case stopSlideshow
        case languageMenu
        case allowFolderTitle
        case allowFolderBody
        case allow
        case openImageToStart
        case openImageHint
        case shortcutsHint
        case chooseImageMessage
        case chooseFolderMessage
        case open
        case noSupportedImages
        case couldNotOpenImage
        case couldNotLoadNamed
        case slideshowSuffix
        case allowFolderPanelMessage
        case slideshowHint
        case revealInFinder
        case openWith
        case copyPath
        case copyImage
        case imageMenu
        case rotateLeft
        case rotateRight
        case flipHorizontal
        case flipVertical
        case undoEdit
        case revertEdits
        case save
        case saveAs
        case saveAsEllipsis
        case saveAsMessage
        case convertFormat
        case convertFormatEllipsis
        case convertFormatMessage
        case convertAction
        case printEllipsis
        case editedSuffix
        case unsavedTitle
        case unsavedMessageNamed
        case unsavedMessage
        case dontSave
        case couldNotSaveNamed
        case couldNotSave
        case toolBrowse
        case toolPen
        case toolLine
        case toolArrow
        case toolRect
        case toolRoundRect
        case toolOval
        case toolHighlight
        case toolText
        case toolCrop
        case toolbarMarkup
        case toolbarMore
        case markupFill
        case markupStroke
        case removeBackground
        case newFromClipboard
        case untitledImage
        case clipboardEmpty
        case selectAll
        case adjustPercent
        case crop
        case adjustColor
        case adjustSize
        case adjustWidth
        case adjustHeight
        case adjustKeepAspect
        case adjustExposure
        case adjustContrast
        case adjustBrightness
        case adjustSaturation
        case adjustHighlights
        case adjustShadows
        case adjustTemperature
        case adjustTint
        case adjustSepia
        case adjustSharpness
        case adjustAutoLevels
        case adjustReset
        case inspector
        case inspectorFile
        case inspectorPixels
        case inspectorBytes
        case inspectorFormat
        case inspectorColor
        case inspectorDPI
        case inspectorProfile
        case inspectorCamera
        case inspectorLens
        case inspectorExposure
        case inspectorCaptured
        case markupColor
        case colorRed
        case colorOrange
        case colorYellow
        case colorGreen
        case colorBlue
        case colorWhite
        case colorBlack
        case markupWeight
        case weightThin
        case weightRegular
        case weightThick
        case weightHeavy
        case markupFontSize
        case fontSmall
        case fontRegular
        case fontLarge
        case fontExtra
        case textPlaceholder
        case textBackground
        case noAppsToOpenWith
        case aboutApp
        case aboutCredits
        case visitWebsite
        case setDefaultMenu
        case setDefaultTitle
        case setDefaultMessage
        case setDefaultConfirm
        case setDefaultSuccessTitle
        case setDefaultSuccessMessage
        case setDefaultPartialTitle
        case setDefaultPartialMessage
        case setDefaultFailedTitle
        case setDefaultFailedMessage
        case flipHelp
        case tipsTitle
        case tipsMessage
        case tipsGotIt
        case tipsDontShowAgain
        case updateAvailableTitle
        case updateAvailableMessage
        case updateNow
        case updateLater
        case updateDontAsk
        case launchCombinedTitle
        case updateDownloadingTitle
        case updateDownloadingMessage
        case updateFailedTitle
        case updateFailedMessage
        case updateNotWritableTitle
        case updateNotWritableMessage
        case updateOpenDownload
    }

    static func string(_ key: Key, language: ResolvedLanguage) -> String {
        switch language {
        case .english:
            return en[key] ?? key.rawValue
        case .chineseSimplified:
            return zh[key] ?? en[key] ?? key.rawValue
        }
    }

    private static let en: [Key: String] = [
        .appName: "Flip",
        .openImage: "Open Image…",
        .openFolder: "Open Folder…",
        .moveToTrashEllipsis: "Move to Trash…",
        .moveToTrash: "Move to Trash",
        .moveToTrashQuestion: "Move to Trash?",
        .moveToTrashMessageNamed: "“%@” will be moved to the Trash.",
        .moveToTrashMessage: "This image will be moved to the Trash.",
        .cancel: "Cancel",
        .ok: "OK",
        .viewMenu: "View",
        .previousImage: "Previous Image",
        .nextImage: "Next Image",
        .zoomIn: "Zoom In",
        .zoomOut: "Zoom Out",
        .fitToWindow: "Fit (No Upscale)",
        .actualSize: "Actual Size",
        .startSlideshow: "Start Slideshow",
        .stopSlideshow: "Stop Slideshow",
        .languageMenu: "Language",
        .allowFolderTitle: "To browse other images in this folder, allow folder access.",
        .allowFolderBody: "Allow…",
        .allow: "Allow",
        .openImageToStart: "Open an image to start",
        .openImageHint: "File → Open Image…, drop a file on this window, or use Finder’s Open With.",
        .shortcutsHint: "← → / swipe / click sides    ·    ⌘O  open    ·    ⌘K  crop    ·    ⌘N  clipboard    ·    ⌘L/R  rotate    ·    ⌘P  print",
        .chooseImageMessage: "Choose an image to view",
        .chooseFolderMessage: "Choose a folder of images",
        .open: "Open",
        .noSupportedImages: "No supported images in this folder.",
        .couldNotOpenImage: "Could not open image",
        .couldNotLoadNamed: "Could not load “%@”.",
        .slideshowSuffix: "(Slideshow)",
        .allowFolderPanelMessage: "Allow Flip to look at other images in this folder.",
        .slideshowHint: "Slideshow · Esc or ⌘⇧S to stop",
        .revealInFinder: "Reveal in Finder",
        .openWith: "Open With",
        .copyPath: "Copy Path",
        .copyImage: "Copy Image",
        .imageMenu: "Image",
        .rotateLeft: "Rotate Left",
        .rotateRight: "Rotate Right",
        .flipHorizontal: "Flip Horizontal",
        .flipVertical: "Flip Vertical",
        .undoEdit: "Undo",
        .revertEdits: "Revert to Saved",
        .save: "Save",
        .saveAs: "Save As",
        .saveAsEllipsis: "Save As…",
        .saveAsMessage: "PNG, TIFF, BMP, and WebP keep every pixel. JPEG and HEIC are saved at maximum quality.",
        .convertFormat: "Convert Format",
        .convertFormatEllipsis: "Convert Format…",
        .convertFormatMessage: "PNG, TIFF, BMP, and WebP are written losslessly at the original pixel size. JPEG and HEIC use maximum quality (1.0). An unedited picture saved as its current format is copied and not recompressed.",
        .convertAction: "Convert",
        .printEllipsis: "Print…",
        .editedSuffix: "(Edited)",
        .unsavedTitle: "Save changes to this image?",
        .unsavedMessageNamed: "“%@” has unsaved edits.",
        .unsavedMessage: "This image has unsaved edits.",
        .toolBrowse: "Browse",
        .toolPen: "Draw",
        .toolLine: "Line",
        .toolArrow: "Arrow",
        .toolRect: "Rectangle",
        .toolRoundRect: "Rounded Rectangle",
        .toolOval: "Ellipse",
        .toolHighlight: "Highlight",
        .toolText: "Text",
        .toolCrop: "Crop selection",
        .toolbarMarkup: "Markup",
        .toolbarMore: "More",
        .markupFill: "Fill",
        .markupStroke: "Stroke",
        .removeBackground: "Remove Background",
        .newFromClipboard: "New from Clipboard",
        .untitledImage: "Untitled",
        .clipboardEmpty: "Clipboard has no image.",
        .selectAll: "Select All",
        .adjustPercent: "Percent",
        .crop: "Crop",
        .adjustColor: "Adjust Color",
        .adjustSize: "Adjust Size",
        .adjustWidth: "Width",
        .adjustHeight: "Height",
        .adjustKeepAspect: "Scale proportionally",
        .adjustExposure: "Exposure",
        .adjustContrast: "Contrast",
        .adjustBrightness: "Brightness",
        .adjustSaturation: "Saturation",
        .adjustHighlights: "Highlights",
        .adjustShadows: "Shadows",
        .adjustTemperature: "Temperature",
        .adjustTint: "Tint",
        .adjustSepia: "Sepia",
        .adjustSharpness: "Sharpness",
        .adjustAutoLevels: "Auto Levels",
        .adjustReset: "Reset All",
        .inspector: "Show Inspector",
        .inspectorFile: "File",
        .inspectorPixels: "Pixels",
        .inspectorBytes: "Size",
        .inspectorFormat: "Format",
        .inspectorColor: "Color",
        .inspectorDPI: "DPI",
        .inspectorProfile: "Profile",
        .inspectorCamera: "Camera",
        .inspectorLens: "Lens",
        .inspectorExposure: "Exposure",
        .inspectorCaptured: "Captured",
        .markupColor: "Markup color",
        .colorRed: "Red",
        .colorOrange: "Orange",
        .colorYellow: "Yellow",
        .colorGreen: "Green",
        .colorBlue: "Blue",
        .colorWhite: "White",
        .colorBlack: "Black",
        .markupWeight: "Line width",
        .weightThin: "Thin",
        .weightRegular: "Medium",
        .weightThick: "Thick",
        .weightHeavy: "Extra thick",
        .markupFontSize: "Font size",
        .fontSmall: "Small text",
        .fontRegular: "Medium text",
        .fontLarge: "Large text",
        .fontExtra: "Extra large text",
        .textPlaceholder: "Type here · double-click to edit",
        .textBackground: "Text background",
        .dontSave: "Don’t Save",
        .couldNotSaveNamed: "Could not save “%@”.",
        .couldNotSave: "Could Not Save",
        .noAppsToOpenWith: "No Applications",
        .aboutApp: "About Flip",
        .aboutCredits: "Free & open source (MIT)\nMade by Xixiangfeng Tech · Ankang\nwww.ak129.cn",
        .visitWebsite: "Visit Flip on ak129.cn",
        .setDefaultMenu: "Set as Default Image Viewer…",
        .setDefaultTitle: "Use Flip to open images?",
        .setDefaultMessage: """
        Finder’s Get Info → Change All only changes one file type (for example JPEG, not PNG or HEIC). Preview is also the system’s preferred image app, so that method often does nothing.

        Put Flip.app in the Applications folder and open it once first.

        macOS may ask you to confirm. Choose Allow or Use Flip.
        """,
        .setDefaultConfirm: "Set as Default",
        .setDefaultSuccessTitle: "Flip is the default",
        .setDefaultSuccessMessage: "Double-click a JPEG, PNG, or HEIC in Finder to check. You can still open any image with Preview via Open With.",
        .setDefaultPartialTitle: "Partly updated",
        .setDefaultPartialMessage: "Flip is now the default for %d types. %d types were skipped (you may have declined a system prompt).",
        .setDefaultFailedTitle: "Could not change the default",
        .setDefaultFailedMessage: "Move Flip.app into Applications, open it once, then try again. If macOS shows a confirmation, choose Allow. Debug sandbox builds cannot change the default — use a Release Flip.app.",
        .flipHelp: "Flip Help",
        .tipsTitle: "Tips",
        .tipsMessage: """
        After you open an image, browse others in the same folder:

        • Trackpad swipe
        • Click the left or right window edge
        • Left / right arrow keys

        Default zoom: 100% for small images; large images fit the window.
        """,
        .tipsGotIt: "OK",
        .tipsDontShowAgain: "Don't show again",
        .updateAvailableTitle: "Update Available",
        .updateAvailableMessage: "Flip %@ is available. You have %@.",
        .updateNow: "Update",
        .updateLater: "Later",
        .updateDontAsk: "Don't Update",
        .launchCombinedTitle: "Welcome",
        .updateDownloadingTitle: "Updating Flip…",
        .updateDownloadingMessage: "Downloading and installing the update. Flip will relaunch when finished.",
        .updateFailedTitle: "Update Failed",
        .updateFailedMessage: "Flip could not update itself in place. You can open the download page instead.",
        .updateNotWritableTitle: "Cannot Update Here",
        .updateNotWritableMessage: "This Flip.app is not writable (for example, it may be in a read-only location). Open the download instead and replace the app manually.",
        .updateOpenDownload: "Open Download"
    ]

    private static let zh: [Key: String] = [
        .appName: "Flip",
        .openImage: "打开图片…",
        .openFolder: "打开文件夹…",
        .moveToTrashEllipsis: "移到废纸篓…",
        .moveToTrash: "移到废纸篓",
        .moveToTrashQuestion: "移到废纸篓？",
        .moveToTrashMessageNamed: "“%@” 将移到废纸篓。",
        .moveToTrashMessage: "这张图片将移到废纸篓。",
        .cancel: "取消",
        .ok: "好",
        .viewMenu: "显示",
        .previousImage: "上一张",
        .nextImage: "下一张",
        .zoomIn: "放大",
        .zoomOut: "缩小",
        .fitToWindow: "适应窗口（不放大）",
        .actualSize: "实际大小",
        .startSlideshow: "开始幻灯片",
        .stopSlideshow: "停止幻灯片",
        .languageMenu: "语言",
        .allowFolderTitle: "要浏览此文件夹中的其他图片，请允许访问文件夹。",
        .allowFolderBody: "允许…",
        .allow: "允许",
        .openImageToStart: "打开一张图片开始浏览",
        .openImageHint: "菜单「文件 → 打开图片…」、把文件拖进窗口，或用访达「打开方式」。",
        .shortcutsHint: "← → / 滑动 / 点左右两侧    ·    ⌘O  打开    ·    ⌘K  裁剪    ·    ⌘N  剪贴板    ·    ⌘L/R  旋转    ·    ⌘P  打印",
        .chooseImageMessage: "选择要查看的图片",
        .chooseFolderMessage: "选择包含图片的文件夹",
        .open: "打开",
        .noSupportedImages: "此文件夹中没有支持的图片。",
        .couldNotOpenImage: "无法打开图片",
        .couldNotLoadNamed: "无法加载“%@”。",
        .slideshowSuffix: "（幻灯片）",
        .allowFolderPanelMessage: "允许 Flip 查看此文件夹中的其他图片。",
        .slideshowHint: "幻灯片播放中 · 按 Esc 或 ⌘⇧S 停止",
        .revealInFinder: "在访达中显示",
        .openWith: "打开方式",
        .copyPath: "拷贝路径",
        .copyImage: "拷贝图片",
        .imageMenu: "图像",
        .rotateLeft: "向左旋转",
        .rotateRight: "向右旋转",
        .flipHorizontal: "水平翻转",
        .flipVertical: "垂直翻转",
        .undoEdit: "撤销",
        .revertEdits: "复原到已保存",
        .save: "存储",
        .saveAs: "存储为",
        .saveAsEllipsis: "存储为…",
        .saveAsMessage: "PNG、TIFF、BMP、WebP 按原图像素无损写入。JPEG 与 HEIC 使用最高质量。",
        .convertFormat: "转换格式",
        .convertFormatEllipsis: "转换格式…",
        .convertFormatMessage: "PNG、TIFF、BMP、WebP 按原图像素无损保存。JPEG 与 HEIC 使用最高质量（1.0）。图片没有改过、又存成原来的格式时，直接复制原文件，不再压缩。",
        .convertAction: "转换",
        .printEllipsis: "打印…",
        .editedSuffix: "（已编辑）",
        .unsavedTitle: "存储对此图片的更改？",
        .unsavedMessageNamed: "“%@” 有未存储的更改。",
        .unsavedMessage: "这张图片有未存储的更改。",
        .toolBrowse: "浏览",
        .toolPen: "画笔",
        .toolLine: "直线",
        .toolArrow: "箭头",
        .toolRect: "矩形",
        .toolRoundRect: "圆角矩形",
        .toolOval: "椭圆",
        .toolHighlight: "高亮",
        .toolText: "文字",
        .toolCrop: "框选裁剪",
        .toolbarMarkup: "标注",
        .toolbarMore: "更多",
        .markupFill: "填充",
        .markupStroke: "描边",
        .removeBackground: "移除背景",
        .newFromClipboard: "从剪贴板新建",
        .untitledImage: "未命名",
        .clipboardEmpty: "剪贴板里没有图片。",
        .selectAll: "全选",
        .adjustPercent: "百分比",
        .crop: "裁剪",
        .adjustColor: "调整颜色",
        .adjustSize: "调整大小",
        .adjustWidth: "宽度",
        .adjustHeight: "高度",
        .adjustKeepAspect: "按比例缩放",
        .adjustExposure: "曝光",
        .adjustContrast: "对比度",
        .adjustBrightness: "亮度",
        .adjustSaturation: "饱和度",
        .adjustHighlights: "高光",
        .adjustShadows: "阴影",
        .adjustTemperature: "色温",
        .adjustTint: "色调",
        .adjustSepia: "褐色",
        .adjustSharpness: "锐度",
        .adjustAutoLevels: "自动色阶",
        .adjustReset: "全部还原",
        .inspector: "显示检查器",
        .inspectorFile: "文件",
        .inspectorPixels: "像素",
        .inspectorBytes: "大小",
        .inspectorFormat: "格式",
        .inspectorColor: "颜色",
        .inspectorDPI: "分辨率",
        .inspectorProfile: "描述文件",
        .inspectorCamera: "相机",
        .inspectorLens: "镜头",
        .inspectorExposure: "曝光",
        .inspectorCaptured: "拍摄时间",
        .markupColor: "标注颜色",
        .colorRed: "红色",
        .colorOrange: "橙色",
        .colorYellow: "黄色",
        .colorGreen: "绿色",
        .colorBlue: "蓝色",
        .colorWhite: "白色",
        .colorBlack: "黑色",
        .markupWeight: "线条粗细",
        .weightThin: "细",
        .weightRegular: "中",
        .weightThick: "粗",
        .weightHeavy: "特粗",
        .markupFontSize: "文字大小",
        .fontSmall: "小字",
        .fontRegular: "中字",
        .fontLarge: "大字",
        .fontExtra: "特大字",
        .textPlaceholder: "输入文字 · 再点一次或双击可改",
        .textBackground: "文字背景",
        .dontSave: "不存储",
        .couldNotSaveNamed: "无法存储“%@”。",
        .couldNotSave: "无法存储",
        .noAppsToOpenWith: "没有可用的应用程序",
        .aboutApp: "关于 Flip",
        .aboutCredits: "免费开源（MIT）\n安康喜相逢科技制作\nwww.ak129.cn",
        .visitWebsite: "访问 Flip 产品页",
        .setDefaultMenu: "设为默认看图软件…",
        .setDefaultTitle: "用 Flip 打开图片？",
        .setDefaultMessage: """
        访达「显示简介 → 全部更改」每次只改一种格式（例如只改 jpg，不会改 png / heic）。系统又把「预览」当作图片首选，Flip 以前只能当备选，所以传统方法常常改不了。

        请先把 Flip.app 放到「应用程序」文件夹，并打开一次。

        系统可能会弹出确认，请选「允许」或「使用 Flip」。
        """,
        .setDefaultConfirm: "设为默认",
        .setDefaultSuccessTitle: "已设为默认",
        .setDefaultSuccessMessage: "可在访达里双击一张 JPEG、PNG 或 HEIC 试一下。仍可用「打开方式」选择预览。",
        .setDefaultPartialTitle: "只改了一部分",
        .setDefaultPartialMessage: "已将 %d 种格式设为用 Flip 打开；有 %d 种未成功（可能是系统确认时点了取消）。",
        .setDefaultFailedTitle: "无法改默认应用",
        .setDefaultFailedMessage: "请把 Flip.app 放到「应用程序」并打开一次后再试。若系统弹出确认，请点允许。调试版（沙盒）无法修改默认应用，请用正式版 Flip.app。",
        .flipHelp: "Flip 帮助",
        .tipsTitle: "使用提示",
        .tipsMessage: """
        打开一张图片后，可浏览同一文件夹中的其他图片：

        • 触控板左右滑动
        • 点击窗口左、右边缘
        • 键盘 ← → 方向键

        默认缩放：小图按 100% 显示，大图缩小以适应窗口。
        """,
        .tipsGotIt: "知道了",
        .tipsDontShowAgain: "不再提示",
        .updateAvailableTitle: "发现新版本",
        .updateAvailableMessage: "Flip %@ 已发布（当前 %@）。",
        .updateNow: "前往更新",
        .updateLater: "稍后再说",
        .updateDontAsk: "不更新",
        .launchCombinedTitle: "欢迎使用 Flip",
        .updateDownloadingTitle: "正在更新 Flip…",
        .updateDownloadingMessage: "正在下载并安装更新，完成后将自动重新打开。",
        .updateFailedTitle: "更新失败",
        .updateFailedMessage: "无法在原位置更新 Flip.app。可改为打开下载链接，手动替换应用。",
        .updateNotWritableTitle: "无法就地更新",
        .updateNotWritableMessage: "当前 Flip.app 不可写（例如位于只读位置）。请打开下载链接并手动替换应用。",
        .updateOpenDownload: "打开下载"
    ]
}
