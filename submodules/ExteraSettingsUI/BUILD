load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "ExteraSettingsUI",
    module_name = "ExteraSettingsUI",
    srcs = glob(["Sources/**/*.swift"]),
    deps = [
        "//submodules/AccountContext",
        "//submodules/AsyncDisplayKit",
        "//submodules/AppBundle:AppBundle",
        "//submodules/Display",
        "//submodules/ComponentFlow",
        "//submodules/TelegramCore",
        "//submodules/TelegramUI/Components/ChatListHeaderComponent",
        "//submodules/TelegramUI/Components/ChatListTitleView",
        "//submodules/TelegramUI/Components/NavigationBarComponent",
        "//submodules/TelegramUI/Components/TabBarComponent",
        "//submodules/TelegramUI/Components/ListItemSliderSelectorComponent",
        "//submodules/ExteraSettings",
        "//submodules/ItemListUI",
        "//submodules/PresentationDataUtils",
        "//submodules/SSignalKit/SwiftSignalKit",
        "//submodules/TelegramPresentationData",
        "//submodules/TranslateUI",
        "//submodules/WallpaperBackgroundNode",
    ],
    visibility = ["//visibility:public"],
)
