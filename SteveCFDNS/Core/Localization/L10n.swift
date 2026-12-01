import Foundation

nonisolated enum L10n {
    static var error: String {
        String(localized: "common.error", defaultValue: "错误")
    }

    static var ok: String {
        String(localized: "common.ok", defaultValue: "确定")
    }

    static var cancel: String {
        String(localized: "common.cancel", defaultValue: "取消")
    }

    static var all: String {
        String(localized: "common.all", defaultValue: "全部")
    }

    static var permissionCheck: String {
        String(localized: "settings.permissionCheck", defaultValue: "权限检查")
    }

    static var permissionCheckSubtitle: String {
        String(localized: "settings.permissionCheck.subtitle", defaultValue: "检测 Token 缺失的能力权限")
    }

    static var permissionCheckPageTitle: String {
        String(localized: "permission.page.title", defaultValue: "权限检查")
    }

    static var permissionCheckRun: String {
        String(localized: "permission.check.run", defaultValue: "开始检测")
    }

    static var permissionCheckRunning: String {
        String(localized: "permission.check.running", defaultValue: "检测中...")
    }

    static var permissionCheckResults: String {
        String(localized: "permission.check.results", defaultValue: "检测结果")
    }

    static var permissionFixAdvice: String {
        String(localized: "permission.fix.advice", defaultValue: "修复建议")
    }

    static var permissionCopyAdvice: String {
        String(localized: "permission.copy.advice", defaultValue: "复制建议文案")
    }

    static var copied: String {
        String(localized: "common.copied", defaultValue: "已复制")
    }

    static var confirm: String {
        String(localized: "common.confirm", defaultValue: "确定")
    }

    static var copiedPermissionAdviceMessage: String {
        String(localized: "permission.copy.message", defaultValue: "权限建议文案已复制")
    }

    static var mainZoneManagement: String {
        String(localized: "main.zoneManagement", defaultValue: "域名管理")
    }

    static var mainTabZones: String {
        String(localized: "main.tab.zones", defaultValue: "域名")
    }

    static var mainTabAssistant: String {
        String(localized: "main.tab.assistant", defaultValue: "AI 助手")
    }

    static var mainTabSettings: String {
        String(localized: "main.tab.settings", defaultValue: "设置")
    }

    static var settingsTitle: String {
        String(localized: "settings.title", defaultValue: "设置")
    }

    static var settingsNoProfile: String { String(localized: "settings.noProfile", defaultValue: "暂无账户信息") }

    static var settingsLogoutConfirmTitle: String {
        String(localized: "settings.logout.confirm.title", defaultValue: "确认退出登录？")
    }

    static var settingsLogoutConfirmMessage: String {
        String(localized: "settings.logout.confirm.message", defaultValue: "退出后需要重新输入 API Token")
    }

    static var settingsLogout: String {
        String(localized: "settings.logout", defaultValue: "退出登录")
    }

    static var settingsAccountInfo: String {
        String(localized: "settings.accountInfo", defaultValue: "账户信息")
    }

    static var settingsProfilePermissionDenied: String {
        String(localized: "settings.profile.permissionDenied", defaultValue: "当前 Token 无 User 读取权限，无法加载用户信息")
    }

    static var settingsUsername: String {
        String(localized: "settings.username", defaultValue: "用户名")
    }

    static var settingsEmail: String {
        String(localized: "settings.email", defaultValue: "邮箱")
    }

    static var settingsTwoFactor: String {
        String(localized: "settings.twoFactor", defaultValue: "双因素认证")
    }

    static var settingsStatusEnabled: String {
        String(localized: "settings.status.enabled", defaultValue: "已启用")
    }

    static var settingsStatusDisabled: String {
        String(localized: "settings.status.disabled", defaultValue: "未启用")
    }

    static var settingsTokenInfo: String {
        String(localized: "settings.section.tokenInfo", defaultValue: "Token 信息")
    }

    static var settingsDisplayPreferences: String {
        String(localized: "settings.section.displayPreferences", defaultValue: "显示与偏好")
    }

    static var settingsAccountManagement: String {
        String(localized: "settings.accountManagement", defaultValue: "账户管理")
    }

    static func settingsAccountCount(_ count: Int) -> String {
        let format = String(localized: "settings.accountCount", defaultValue: "%lld 个账户")
        return String(format: format, locale: .current, count)
    }

    static var settingsCurrentAccount: String {
        String(localized: "settings.currentAccount", defaultValue: "当前账户")
    }

    static var settingsToken: String {
        String(localized: "settings.token", defaultValue: "Token")
    }

    static var settingsAbout: String {
        String(localized: "settings.section.about", defaultValue: "关于")
    }

    static var settingsVersion: String {
        String(localized: "settings.version", defaultValue: "版本")
    }

    static var settingsBuild: String {
        String(localized: "settings.build", defaultValue: "Build")
    }

    static var settingsPrivacyPolicy: String {
        String(localized: "settings.privacyPolicy", defaultValue: "隐私政策")
    }

    static var settingsDebug: String {
        String(localized: "settings.section.debug", defaultValue: "调试")
    }

    static var settingsLogs: String {
        String(localized: "settings.logs", defaultValue: "错误与日志")
    }

    static var accountDelete: String {
        String(localized: "account.delete", defaultValue: "删除")
    }

    static var accountDeleteConfirmMessage: String {
        String(localized: "account.delete.confirm.message", defaultValue: "删除后会移除本机保存的 Token 和该账户的缓存数据。")
    }

    static var accountSwitchHint: String {
        String(localized: "account.switchHint", defaultValue: "点击切换当前活动账户，左滑删除")
    }

    static var accountAddTitle: String {
        String(localized: "account.add.title", defaultValue: "添加账户")
    }

    static var accountTokenPlaceholder: String {
        String(localized: "account.apiToken.placeholder", defaultValue: "API Token")
    }

    static var accountNotePlaceholder: String {
        String(localized: "account.note.placeholder", defaultValue: "备注（可选）")
    }

    static var accountAdd: String {
        String(localized: "account.add", defaultValue: "添加")
    }

    static var accountTokenVerifyFailed: String {
        String(localized: "account.tokenVerifyFailed", defaultValue: "Token 验证失败，请检查后重试")
    }

    static var logsTitle: String {
        String(localized: "logs.title", defaultValue: "日志")
    }

    static var logsLevel: String {
        String(localized: "logs.level", defaultValue: "级别")
    }

    static var logsInfo: String {
        String(localized: "logs.level.info", defaultValue: "Info")
    }

    static var logsWarning: String {
        String(localized: "logs.level.warning", defaultValue: "Warning")
    }

    static var logsError: String {
        String(localized: "logs.level.error", defaultValue: "Error")
    }

    static var logsEmpty: String {
        String(localized: "logs.empty", defaultValue: "暂无日志")
    }

    static var logsExportText: String {
        String(localized: "logs.export.text", defaultValue: "导出文本")
    }

    static var logsExportJSON: String {
        String(localized: "logs.export.json", defaultValue: "导出 JSON")
    }

    static var logsCopyLatestError: String {
        String(localized: "logs.copyLatestError", defaultValue: "复制最近错误")
    }

    static var logsClear: String {
        String(localized: "logs.clear", defaultValue: "清空日志")
    }

    static var logsLatestCopied: String {
        String(localized: "logs.latestCopied", defaultValue: "最近错误已复制")
    }

    static var privacyTitle: String {
        String(localized: "privacy.title", defaultValue: "隐私政策")
    }

    static var privacyP1: String {
        String(localized: "privacy.p1", defaultValue: "SteveCFDNS 仅使用你提供的 Cloudflare API Token 与 Cloudflare 官方 API 通信。Token 保存在系统 Keychain 中，不会上传到本应用开发者服务器。")
    }

    static var privacyP2: String {
        String(localized: "privacy.p2", defaultValue: "应用会请求并显示你的 Zone、DNS、SSL、防火墙、Workers、Analytics 等 Cloudflare 数据。所有请求均直接发送至 Cloudflare。")
    }

    static var privacyP3: String {
        String(localized: "privacy.p3", defaultValue: "为提升体验，应用会在本地缓存部分数据，并通过 App Group 向 Widget 提供必要摘要信息。你可以退出登录或删除应用来清除本地数据。")
    }

    static var privacyP4: String {
        String(localized: "privacy.p4", defaultValue: "如需删除 Token 与本地账户数据，可在设置中执行“退出登录”。")
    }

    static var privacyP5: String {
        String(localized: "privacy.p5", defaultValue: "为显示域名注册与到期信息，应用会将你主动查看的域名发送到域名查询服务（stevecfdns.8437351.xyz）进行 WHOIS 查询。该请求不包含 API Token，也不用于广告或跨应用追踪。")
    }

    static var permissionCheckDescription: String {
        String(localized: "permission.check.description", defaultValue: "自动检测当前 Token 的关键能力权限")
    }

    static func permissionCheckLastRun(_ dateText: String) -> String {
        let format = String(localized: "permission.check.lastRun", defaultValue: "上次检测: %@")
        return String(format: format, locale: .current, dateText)
    }

    static var permissionCheckFooter: String {
        String(localized: "permission.check.footer", defaultValue: "将检测 Zone、Account、DNS、SSL、防火墙、Rulesets、Workers、Analytics 等能力")
    }

    static func permissionSuggested(_ permission: String) -> String {
        let format = String(localized: "permission.suggested", defaultValue: "建议权限: %@")
        return String(format: format, locale: .current, permission)
    }

    static var permissionGuidanceAllGood: String {
        String(localized: "permission.guidance.allGood", defaultValue: "当前 Token 在已检测能力下权限正常。")
    }

    static func permissionGuidanceNeedsUpdate(_ lines: String) -> String {
        let format = String(localized: "permission.guidance.needsUpdate", defaultValue: "请在 Cloudflare API Token 中补充以下权限：\n\n%@\n\n修改后请回到 App 重新检测。")
        return String(format: format, locale: .current, lines)
    }

    static func permissionTokenTemplate(_ lines: String) -> String {
        let format = String(
            localized: "permission.guidance.tokenTemplate",
            defaultValue: "最小 Token 模板（可复制到 Cloudflare Token 配置备注）：\n\nPermissions:\n%@\n\nAccount Resources:\n- Include: 你的账号（如需 Workers/Snippets）\n\nZone Resources:\n- Include: 目标 Zone\n\nClient IP Address Filtering:\n- Optional"
        )
        return String(format: format, locale: .current, lines)
    }

    static func permissionHumanReadableHeader(_ lines: String) -> String {
        let format = String(
            localized: "permission.guidance.humanReadable",
            defaultValue: "人类可读清单:\n\n%@"
        )
        return String(format: format, locale: .current, lines)
    }

    static func permissionMachineTemplate(_ json: String) -> String {
        let format = String(
            localized: "permission.guidance.machineTemplate",
            defaultValue: "机器可读 JSON:\n\n%@"
        )
        return String(format: format, locale: .current, json)
    }

    static func permissionTemplateLink(_ encoded: String, accountId: String, zoneId: String) -> String {
        let format = String(
            localized: "permission.guidance.templateLink",
            defaultValue: "模板链接:\nhttps://dash.cloudflare.com/profile/api-tokens?permissionGroupKeys=%@&accountId=%@&zoneId=%@"
        )
        return String(format: format, locale: .current, encoded, accountId, zoneId)
    }

    static var permissionCopyHumanReadable: String {
        String(localized: "permission.copy.humanReadable", defaultValue: "复制人类可读")
    }

    static var permissionCopyMachineReadable: String {
        String(localized: "permission.copy.machineReadable", defaultValue: "复制机器 JSON")
    }

    static var permissionGroupPhase: String {
        String(localized: "permission.group.phase", defaultValue: "Phase 能力")
    }

    static var permissionGroupRulesets: String {
        String(localized: "permission.group.rulesets", defaultValue: "Rulesets 能力")
    }

    static var permissionGroupZone: String {
        String(localized: "permission.group.zone", defaultValue: "Zone 能力")
    }

    static var permissionGroupAccount: String {
        String(localized: "permission.group.account", defaultValue: "Account 能力")
    }

    static var permissionStatusDenied: String {
        String(localized: "permission.status.denied", defaultValue: "缺失")
    }
    static var permissionStatusSkipped: String {
        String(localized: "permission.status.skipped", defaultValue: "跳过")
    }
    static var permissionStatusFailed: String {
        String(localized: "permission.status.failed", defaultValue: "失败")
    }
    static var permissionStatusUnverified: String {
        String(localized: "permission.status.unverified", defaultValue: "未校验")
    }

    static func permissionGuidanceNeedsVerification(_ count: Int) -> String {
        let format = String(
            localized: "permission.guidance.needsVerification",
            defaultValue: "有 %d 项权限未完成强校验。建议在 Token 中补充「User - API Tokens - Read」权限以解锁完整校验，修改后重新检测即可。"
        )
        return String(format: format, locale: .current, count)
    }


    static func permissionSectionUnverifiedHint(_ count: Int) -> String {
        let format = String(
            localized: "permission.section.unverifiedHint",
            defaultValue: "有 %d 项未完成强校验"
        )
        return String(format: format, locale: .current, count)
    }

    static var permissionSnapshotNoChange: String {
        String(localized: "permission.snapshot.noChange", defaultValue: "与上次检测相比无变化")
    }

    static func permissionSnapshotNewIssues(_ count: Int) -> String {
        let format = String(localized: "permission.snapshot.newIssues", defaultValue: "新增问题 %d")
        return String(format: format, locale: .current, count)
    }

    static func permissionSnapshotResolvedIssues(_ count: Int) -> String {
        let format = String(localized: "permission.snapshot.resolvedIssues", defaultValue: "已解决 %d")
        return String(format: format, locale: .current, count)
    }

    static func permissionGroupMinimal(_ lines: String) -> String {
        let format = String(localized: "permission.group.minimal", defaultValue: "该组最小权限:\n%@")
        return String(format: format, locale: .current, lines)
    }

    static var settingsTokenHoldToReveal: String {
        String(localized: "settings.token.holdToReveal", defaultValue: "长按 0.8 秒显示完整 Token（3 秒后自动隐藏）")
    }

    static var settingsZoneFilterToggleTitle: String {
        String(localized: "settings.zoneFilter.toggle.title", defaultValue: "按 DNS 可管理性过滤 Zone")
    }

    static var settingsZoneFilterToggleSubtitle: String {
        String(localized: "settings.zoneFilter.toggle.subtitle", defaultValue: "开启后仅显示可通过 DNS 探测的 Zone（权限更严格）")
    }

    static var settingsDNSSuggestionsToggleTitle: String {
        String(localized: "settings.dnsSuggestions.toggle.title", defaultValue: "DNS 记录建议")
    }

    static var settingsDNSSuggestionsToggleSubtitle: String {
        String(localized: "settings.dnsSuggestions.toggle.subtitle", defaultValue: "新建记录时，根据已有记录给出快捷填写建议")
    }

    static var settingsZoneListExpirationToggleTitle: String {
        String(localized: "settings.zoneList.expiration.toggle.title", defaultValue: "Zone 列表显示到期时间")
    }

    static var settingsZoneListExpirationToggleSubtitle: String {
        String(localized: "settings.zoneList.expiration.toggle.subtitle", defaultValue: "在域名列表中显示到期日期和进度条")
    }

    static var zoneCalendarActionErrorTitle: String {
        String(localized: "zone.calendar.error.title", defaultValue: "日历操作失败")
    }

    static var zoneCalendarOpenSystemSettingsAction: String {
        String(localized: "zone.calendar.openSettings", defaultValue: "去设置")
    }

    static var zoneCalendarFallbackErrorMessage: String {
        String(localized: "zone.calendar.error.fallback", defaultValue: "请稍后重试。")
    }

    static var zoneCalendarAddReminder30Days: String {
        String(localized: "zone.calendar.addReminder.30days", defaultValue: "添加到日历（提前30天提醒）")
    }

    static var zoneCalendarAddReminder7Days: String {
        String(localized: "zone.calendar.addReminder.7days", defaultValue: "添加到日历（提前7天提醒）")
    }

    static var zoneRefreshExpirationInfo: String {
        String(localized: "zone.expiration.refresh", defaultValue: "刷新到期信息")
    }

    static var zoneExpirationProgress: String {
        String(localized: "zone.expiration.progress", defaultValue: "到期进度")
    }

    static func zoneDaysRemainingCompact(_ days: Int) -> String {
        let format = String(localized: "zone.expiration.daysRemaining.compact", defaultValue: "%lld 天")
        return String(format: format, locale: .current, days)
    }

    static var zoneCalendarPermissionDeniedMessage: String {
        String(localized: "zone.calendar.permissionDenied", defaultValue: "未获得日历权限，请在系统设置中允许访问日历。")
    }

    static var zoneCalendarUnsupportedPlatformMessage: String {
        String(localized: "zone.calendar.unsupportedPlatform", defaultValue: "当前平台不支持系统日历编辑。")
    }

    static var zoneCalendarUnsupportedSystemMessage: String {
        String(localized: "zone.calendar.unsupportedSystem", defaultValue: "当前系统版本不支持此日历提醒功能。")
    }

    static var zoneCalendarDefaultUnavailableMessage: String {
        String(localized: "zone.calendar.defaultUnavailable", defaultValue: "未找到可用的默认日历，请先在系统日历中配置默认日历。")
    }

    static func zoneCalendarEventTitle(_ zoneName: String) -> String {
        let format = String(localized: "zone.calendar.event.title", defaultValue: "%@ 域名到期提醒")
        return String(format: format, locale: .current, zoneName)
    }

    static var zoneCalendarEventNotes: String {
        String(localized: "zone.calendar.event.notes", defaultValue: "由 SteveCFDNS 创建")
    }

    static func zoneCalendarEventActualExpirationDate(_ dateText: String) -> String {
        let format = String(localized: "zone.calendar.event.actualExpirationDate", defaultValue: "实际到期日：%@")
        return String(format: format, locale: .current, dateText)
    }

    static func zoneListExpiresAt(_ dateText: String) -> String {
        let format = String(localized: "zone.list.expiresAt", defaultValue: "到期：%@")
        return String(format: format, locale: .current, dateText)
    }

    static func zoneListDaysRemaining(_ days: Int) -> String {
        let format = String(localized: "zone.list.daysRemaining", defaultValue: "剩余 %lld 天")
        return String(format: format, locale: .current, days)
    }

    static var retry: String { String(localized: "common.retry", defaultValue: "重试") }
    static var add: String { String(localized: "common.add", defaultValue: "添加") }
    static var delete: String { String(localized: "common.delete", defaultValue: "删除") }
    static var edit: String { String(localized: "common.edit", defaultValue: "编辑") }
    static var save: String { String(localized: "common.save", defaultValue: "保存") }
    static var more: String { String(localized: "common.more", defaultValue: "更多") }
    static var loadFailed: String { String(localized: "common.loadFailed", defaultValue: "加载失败") }
    static var loading: String { String(localized: "common.loading", defaultValue: "加载中…") }
    static var loadMore: String { String(localized: "common.loadMore", defaultValue: "加载更多") }
    static var staleCacheNotice: String { String(localized: "common.staleCache", defaultValue: "无法连接，当前显示缓存数据") }

    static var loginTitle: String { String(localized: "login.title", defaultValue: "登录") }
    static var loginSubtitle: String { String(localized: "login.subtitle", defaultValue: "使用 Cloudflare API Token 登录") }
    static var loginTokenLabel: String { String(localized: "login.tokenLabel", defaultValue: "API Token") }
    static var loginTokenPlaceholder: String { String(localized: "login.token.placeholder", defaultValue: "输入 Cloudflare API Token") }
    static var loginNoteLabel: String { String(localized: "login.note.label", defaultValue: "备注 (可选)") }
    static var loginNotePlaceholder: String { String(localized: "login.note.placeholder", defaultValue: "例如: 主账号 DNS 管理") }
    static var loginSubmit: String { String(localized: "login.submit", defaultValue: "验证并登录") }
    static var loginSubmitHint: String { String(localized: "login.submit.hint", defaultValue: "验证当前 Cloudflare API Token 并进入主界面") }
    static var loginHelpTitle: String { String(localized: "login.help.title", defaultValue: "如何获取 API Token？") }
    static var loginHelpStep: String { String(localized: "login.help.step", defaultValue: "登录 Cloudflare Dashboard → My Profile → API Tokens → Create Token") }
    static var loginRecommendedPermission: String { String(localized: "login.help.permission", defaultValue: "建议权限: Zone:Read, DNS:Edit") }
    static var loginPermissionSectionTitle: String { String(localized: "login.permission.section.title", defaultValue: "最小必需权限") }
    static var loginPermissionSectionFooter: String { String(localized: "login.permission.section.footer", defaultValue: "在 Cloudflare 创建 API Token 时，请至少授予以上权限以确保 App 核心功能正常工作。") }
    static var loginPermissionOptionalTitle: String { String(localized: "login.permission.optional.title", defaultValue: "推荐权限（可选）") }
    static var loginPermissionOptionalFooter: String { String(localized: "login.permission.optional.footer", defaultValue: "授予以上权限可解锁更多功能，但非必需。") }
    static var loginPermissionCore: String { String(localized: "login.permission.core", defaultValue: "核心") }
    static var loginPermissionOptional: String { String(localized: "login.permission.optional", defaultValue: "可选") }
    static var loginCreateTokenButton: String { String(localized: "login.createToken.button", defaultValue: "前往创建 Token") }
    static var loginStepSectionTitle: String { String(localized: "login.step.section.title", defaultValue: "获取 Token 步骤") }
    static var loginStep1: String { String(localized: "login.step.1", defaultValue: "登录 Cloudflare Dashboard") }
    static var loginStep2: String { String(localized: "login.step.2", defaultValue: "进入 My Profile → API Tokens") }
    static var loginStep3: String { String(localized: "login.step.3", defaultValue: "点击 Create Token") }
    static var loginStep4: String { String(localized: "login.step.4", defaultValue: "选择 Custom Token 模板") }
    static var loginStep5: String { String(localized: "login.step.5", defaultValue: "按下方建议配置权限") }

    static var zoneSearchPrompt: String { String(localized: "zone.search.prompt", defaultValue: "搜索域名") }
    static var zoneEmpty: String { String(localized: "zone.empty", defaultValue: "暂无域名") }
    static var zoneNoMatch: String { String(localized: "zone.noMatch", defaultValue: "未找到匹配域名") }
    static var zoneEmptyHintAdd: String { String(localized: "zone.empty.hint.add", defaultValue: "点击右上角 + 添加域名") }
    static var zoneEmptyHintSearch: String { String(localized: "zone.empty.hint.search", defaultValue: "尝试不同的搜索关键词") }
    static var zoneSortButton: String { String(localized: "zone.sort.button", defaultValue: "排序") }
    static var zoneSortNameAscending: String { String(localized: "zone.sort.nameAscending", defaultValue: "名称 A-Z") }
    static var zoneSortNameDescending: String { String(localized: "zone.sort.nameDescending", defaultValue: "名称 Z-A") }
    static var zoneSortExpirationSoonest: String { String(localized: "zone.sort.expirationSoonest", defaultValue: "到期时间最早") }
    static var zoneSortExpirationLatest: String { String(localized: "zone.sort.expirationLatest", defaultValue: "到期时间最晚") }
    static var zoneSectionDomain: String { String(localized: "zone.section.domain", defaultValue: "域名") }
    static var zoneSectionAccount: String { String(localized: "zone.section.account", defaultValue: "账户") }
    static var zonePickAccount: String { String(localized: "zone.pickAccount", defaultValue: "选择账户") }
    static var zoneAddTitle: String { String(localized: "zone.add.title", defaultValue: "添加域名") }
    static var zoneAddFailed: String { String(localized: "zone.add.failed", defaultValue: "添加失败") }
    static var zoneAddButton: String { String(localized: "zone.add.button", defaultValue: "添加域名") }
    static var zoneAddDomainHint: String { String(localized: "zone.add.domain.hint", defaultValue: "请输入您要添加到 Cloudflare 的根域名") }
    static var zoneAddDomainExample: String { String(localized: "zone.add.domain.example", defaultValue: "例如 example.com") }
    static var zoneAddAccountHint: String { String(localized: "zone.add.account.hint", defaultValue: "域名将添加到所选账户下") }
    static var zonePaused: String { String(localized: "zone.paused", defaultValue: "已暂停") }
    static var zoneRowPausedSuffix: String { String(localized: "zone.row.pausedSuffix", defaultValue: ", 已暂停") }
    static func zoneRowA11y(_ name: String, _ status: String, _ pausedSuffix: String) -> String {
        let format = String(localized: "zone.row.a11y", defaultValue: "%@, %@%@")
        return String(format: format, locale: .current, name, status, pausedSuffix)
    }

    static var zoneManagementSection: String { String(localized: "zone.detail.section.management", defaultValue: "管理") }
    static var zoneDetailsSection: String { String(localized: "zone.detail.section.details", defaultValue: "详情") }
    static var zoneType: String { String(localized: "zone.detail.type", defaultValue: "类型") }
    static var zoneAccount: String { String(localized: "zone.detail.account", defaultValue: "账户") }
    static var zoneRegisteredAt: String { String(localized: "zone.detail.registeredAt", defaultValue: "注册时间") }
    static var zoneCreatedAt: String { String(localized: "zone.detail.createdAt", defaultValue: "创建时间") }
    static var zoneUpdatedAt: String { String(localized: "zone.detail.updatedAt", defaultValue: "修改时间") }
    static var zoneExpiresAt: String { String(localized: "zone.detail.expiresAt", defaultValue: "域名到期") }
    static var zoneExpiresInDays: String { String(localized: "zone.detail.expiresInDays", defaultValue: "剩余天数") }
    static var zoneExpired: String { String(localized: "zone.detail.expired", defaultValue: "已到期") }
    static var zoneExpirationUnavailable: String { String(localized: "zone.detail.expirationUnavailable", defaultValue: "暂无到期信息") }
    static var zoneExpirationLookupFailedTitle: String { String(localized: "zone.detail.expirationLookupFailed.title", defaultValue: "到期信息查询失败") }
    static var zoneDomainLifecycleStaleHint: String { String(localized: "zone.detail.lifecycle.staleHint", defaultValue: "数据可能不是最新，后台更新中") }
    static var zoneNameServersTitle: String { String(localized: "zone.ns.title", defaultValue: "NS 服务器") }
    static var zoneNameServersFooter: String { String(localized: "zone.ns.footer", defaultValue: "Cloudflare 分配的权威名称服务器") }
    static var zoneOriginalNS: String { String(localized: "zone.ns.original", defaultValue: "原始 NS") }
    static var zoneCacheClearedTitle: String { String(localized: "zone.cache.cleared.title", defaultValue: "缓存已清除") }
    static func zoneCacheClearedMessage(_ zone: String) -> String {
        let format = String(localized: "zone.cache.cleared.message", defaultValue: "已成功清除 %@ 的所有缓存")
        return String(format: format, locale: .current, zone)
    }
    static var zonePurgeConfirmTitle: String { String(localized: "zone.cache.purge.confirm.title", defaultValue: "清除所有缓存？") }
    static var zonePurgeAllAction: String { String(localized: "zone.cache.purge.all", defaultValue: "清除所有缓存") }
    static func zonePurgeConfirmMessage(_ zone: String) -> String {
        let format = String(localized: "zone.cache.purge.confirm.message", defaultValue: "此操作将清除 %@ 的所有缓存文件，可能会暂时影响网站性能。")
        return String(format: format, locale: .current, zone)
    }
    static var zoneURLPurgeSuccessTitle: String { String(localized: "zone.cache.url.success.title", defaultValue: "清除成功") }
    static var zoneURLPurgeSuccessMessage: String { String(localized: "zone.cache.url.success.message", defaultValue: "已成功按 URL 清除缓存") }
    static var zoneCacheFooter: String { String(localized: "zone.cache.footer", defaultValue: "清除缓存后，Cloudflare 将回源拉取最新内容") }
    static var zonePurgeByURL: String { String(localized: "zone.cache.byURL", defaultValue: "按 URL 清除") }
    static var zoneURLInputTitle: String { String(localized: "zone.cache.url.input.title", defaultValue: "输入 URL") }
    static var zoneURLInputFooter: String { String(localized: "zone.cache.url.input.footer", defaultValue: "每行一个 URL，最多 30 个。例如：\nhttps://example.com/style.css") }
    static var zoneURLPurgeTitle: String { String(localized: "zone.cache.url.purge.title", defaultValue: "按 URL 清除缓存") }

    static var zoneSSLTitle: String { String(localized: "zone.management.ssl", defaultValue: "SSL/TLS") }
    static var zoneSSLDesc: String { String(localized: "zone.management.ssl.desc", defaultValue: "配置加密模式") }
    static var zoneAnalyticsTitle: String { String(localized: "zone.management.analytics", defaultValue: "流量统计") }
    static var zoneAnalyticsDesc: String { String(localized: "zone.management.analytics.desc", defaultValue: "查看请求与带宽趋势") }
    static var zoneWorkersDesc: String { String(localized: "zone.management.workers.desc", defaultValue: "查看账户下的 Worker 脚本") }

    static var dnsTitle: String { String(localized: "dns.title", defaultValue: "DNS 记录") }
    static var dnsSubtitle: String { String(localized: "dns.subtitle", defaultValue: "管理域名解析记录") }
    static var dnsSearchPrompt: String { String(localized: "dns.search.prompt", defaultValue: "搜索记录") }
    static var dnsEmpty: String { String(localized: "dns.empty", defaultValue: "暂无 DNS 记录") }
    static var dnsNoMatch: String { String(localized: "dns.noMatch", defaultValue: "未找到匹配记录") }
    static var dnsEmptyHintAdd: String { String(localized: "dns.empty.hint.add", defaultValue: "点击右上角 + 添加记录，或通过菜单导入") }
    static var dnsExportRecords: String { String(localized: "dns.export", defaultValue: "导出 DNS 记录") }
    static var dnsImportRecords: String { String(localized: "dns.import", defaultValue: "导入 DNS 记录") }
    static var dnsImportSuccessTitle: String { String(localized: "dns.import.success.title", defaultValue: "导入成功") }
    static var dnsImportSuccessMessage: String { String(localized: "dns.import.success.message", defaultValue: "DNS 记录已成功导入") }
    static var dnsImportAccessDenied: String { String(localized: "dns.import.accessDenied", defaultValue: "无法访问所选文件") }
    static var dnsProxyOn: String { String(localized: "dns.proxy.on", defaultValue: "代理已开启") }
    static var dnsProxyOff: String { String(localized: "dns.proxy.off", defaultValue: "代理已关闭") }
    static var dnsProxyHint: String { String(localized: "dns.proxy.hint", defaultValue: "双击切换代理状态") }
    static func dnsProxyConfirmTitle(_ isProxied: Bool) -> String {
        isProxied
            ? String(localized: "dns.proxy.confirm.disable.title", defaultValue: "关闭代理？")
            : String(localized: "dns.proxy.confirm.enable.title", defaultValue: "开启代理？")
    }
    static func dnsProxyConfirmMessage(_ name: String, _ isProxied: Bool) -> String {
        let format = isProxied
            ? String(localized: "dns.proxy.confirm.disable.message", defaultValue: "将关闭 %@ 的 Cloudflare 代理，流量将直接访问源站")
            : String(localized: "dns.proxy.confirm.enable.message", defaultValue: "将开启 %@ 的 Cloudflare 代理，流量将通过 Cloudflare 网络")
        return String(format: format, locale: .current, name)
    }
    static var dnsEditRecord: String { String(localized: "dns.editRecord", defaultValue: "编辑记录") }
    static func dnsDeleteConfirmTitle(_ name: String) -> String {
        let format = String(localized: "dns.delete.confirm.title", defaultValue: "删除 DNS 记录 %@？")
        return String(format: format, locale: .current, name)
    }
    static var dnsDeleteConfirmMessage: String {
        String(localized: "dns.delete.confirm.message", defaultValue: "删除后无法恢复，相关域名可能立即无法解析。")
    }
    static func dnsTTL(_ ttl: String) -> String {
        let format = String(localized: "dns.ttl", defaultValue: "TTL: %@")
        return String(format: format, locale: .current, ttl)
    }
    static func dnsA11yRecord(_ type: String, _ shortName: String, _ content: String, _ suffix: String) -> String {
        let format = String(localized: "dns.row.a11y", defaultValue: "%@ 记录, %@, %@%@")
        return String(format: format, locale: .current, type, shortName, content, suffix)
    }
    static var dnsA11yProxySuffix: String { String(localized: "dns.row.proxySuffix", defaultValue: ", 代理开启") }

    static var dnsEditTitle: String { String(localized: "dns.edit.title", defaultValue: "编辑记录") }
    static var dnsAddTitle: String { String(localized: "dns.add.title", defaultValue: "添加记录") }
    static var dnsRecordTypeSection: String { String(localized: "dns.section.recordType", defaultValue: "记录类型") }
    static var dnsType: String { String(localized: "dns.type", defaultValue: "类型") }
    static var dnsRecordInfoSection: String { String(localized: "dns.section.recordInfo", defaultValue: "记录信息") }
    static var dnsNamePlaceholder: String { String(localized: "dns.name.placeholder", defaultValue: "名称 (例如: @ 或 www)") }
    static var dnsNameInputHint: String { String(localized: "dns.name.inputHint", defaultValue: "可填写前缀 (如 www) 或完整域名 (如 www.example.com)") }
    static func dnsNamePreview(_ fullDomain: String) -> String {
        let format = String(localized: "dns.name.preview", defaultValue: "将保存为: %@")
        return String(format: format, locale: .current, fullDomain)
    }
    static var dnsNameFullDomainMode: String { String(localized: "dns.name.fullDomainMode", defaultValue: "已识别为完整域名，不再补全后缀") }
    static var dnsPriorityPlaceholder: String { String(localized: "dns.priority.placeholder", defaultValue: "优先级") }
    static var dnsNotePlaceholder: String { String(localized: "dns.note.placeholder", defaultValue: "备注 (可选)") }
    static var dnsOptionsSection: String { String(localized: "dns.section.options", defaultValue: "选项") }
    static var dnsCloudflareProxy: String { String(localized: "dns.cloudflareProxy", defaultValue: "Cloudflare 代理") }
    static var dnsContentPlaceholderA: String { String(localized: "dns.content.a", defaultValue: "IPv4 地址 (例如: 192.168.1.1)") }
    static var dnsContentPlaceholderAAAA: String { String(localized: "dns.content.aaaa", defaultValue: "IPv6 地址") }
    static var dnsContentPlaceholderCNAME: String { String(localized: "dns.content.cname", defaultValue: "目标域名 (例如: example.com)") }
    static var dnsContentPlaceholderMX: String { String(localized: "dns.content.mx", defaultValue: "邮件服务器 (例如: mail.example.com)") }
    static var dnsContentPlaceholderTXT: String { String(localized: "dns.content.txt", defaultValue: "文本内容") }
    static var dnsContentPlaceholderNS: String { String(localized: "dns.content.ns", defaultValue: "NS 服务器") }
    static var dnsContentPlaceholderDefault: String { String(localized: "dns.content.default", defaultValue: "记录内容") }
    static var dnsSuggestionsSection: String { String(localized: "dns.section.suggestions", defaultValue: "从已有记录填写") }
    static var dnsSuggestionApplied: String { String(localized: "dns.suggestion.applied", defaultValue: "已填写") }
    static func dnsSuggestionDomains(_ domains: String) -> String {
        let format = String(localized: "dns.suggestion.domains", defaultValue: "域名: %@")
        return String(format: format, locale: .current, domains)
    }
    static func dnsSuggestionUsagePercent(_ percent: Int) -> String {
        let format = String(localized: "dns.suggestion.usagePercent", defaultValue: "使用占比: %d%%")
        return String(format: format, locale: .current, percent)
    }
    static func dnsSuggestionRecordCount(_ count: Int) -> String {
        let format = String(localized: "dns.suggestion.recordCount", defaultValue: "%d 条记录")
        return String(format: format, locale: .current, count)
    }
    static var dnsSuggestionApplyHint: String { String(localized: "dns.suggestion.apply.hint", defaultValue: "填入此建议的记录内容") }
    static var dnsTagsPlaceholder: String { String(localized: "dns.tags.placeholder", defaultValue: "标签（逗号分隔，可选）") }
    static var dnsTagsFooter: String { String(localized: "dns.tags.footer", defaultValue: "多个标签用逗号分隔，例如：production, web") }
    static var dnsTypeChangeNotice: String { String(localized: "dns.type.change.notice", defaultValue: "Cloudflare 现在要求先删除旧记录，再以新类型创建记录。记录 ID 会发生变化，并可能出现短暂的 DNS 传播窗口。") }
    static var dnsTypeChangeConfirmTitle: String { String(localized: "dns.type.change.confirm.title", defaultValue: "删除并重新创建这条记录？") }
    static var dnsTypeChangeConfirmMessage: String { String(localized: "dns.type.change.confirm.message", defaultValue: "旧记录会被删除，新记录将获得新的记录 ID。请确认在传播窗口期间可以接受短暂解析不一致。") }
    static var dnsSaveReplacement: String { String(localized: "dns.save.replacement", defaultValue: "删除并创建") }
    static var dnsLoading: String { String(localized: "dns.loading", defaultValue: "正在加载 DNS 记录…") }
    static var dnsFilteredEmpty: String { String(localized: "dns.filtered.empty", defaultValue: "没有符合条件的记录") }
    static var dnsFilteredEmptyHint: String { String(localized: "dns.filtered.empty.hint", defaultValue: "调整搜索关键词或类型筛选后重试。") }
    static var dnsClearFilters: String { String(localized: "dns.clearFilters", defaultValue: "清除筛选") }
    static var dnsFileActions: String { String(localized: "dns.fileActions", defaultValue: "文件操作") }
    static var dnsContentPlaceholderURL: String { String(localized: "dns.content.url", defaultValue: "完整 URL（例如: https://example.com）") }
    static var dnsValidationInvalidName: String { String(localized: "dns.validation.name", defaultValue: "名称无效，请使用 @、*、主机名或完整域名。") }
    static var dnsValidationIPv4: String { String(localized: "dns.validation.ipv4", defaultValue: "请输入有效的 IPv4 地址，例如 192.0.2.1。") }
    static var dnsValidationIPv6: String { String(localized: "dns.validation.ipv6", defaultValue: "请输入有效的 IPv6 地址。") }
    static var dnsValidationHostname: String { String(localized: "dns.validation.hostname", defaultValue: "请输入有效的目标域名。") }
    static var dnsValidationMailHostname: String { String(localized: "dns.validation.mailHostname", defaultValue: "MX 记录内容应为有效的邮件服务器域名。") }
    static var dnsValidationSRV: String { String(localized: "dns.validation.srv", defaultValue: "SRV 记录内容格式为：优先级 权重 端口 目标域名。") }
    static var dnsValidationCAA: String { String(localized: "dns.validation.caa", defaultValue: "CAA 记录内容格式为：标志 issue/issuewild/iodef 值。") }
    static var dnsValidationTXTTooLong: String { String(localized: "dns.validation.txtTooLong", defaultValue: "TXT 文本不能超过 255 个字符。") }
    static var dnsValidationURL: String { String(localized: "dns.validation.url", defaultValue: "请输入包含 http:// 或 https:// 的有效 URL。") }
    static var dnsValidationURI: String { String(localized: "dns.validation.uri", defaultValue: "URI 记录内容需要包含协议和目标，例如 https://example.com。") }
    static var dnsValidationPriorityRequired: String { String(localized: "dns.validation.priority.required", defaultValue: "该记录类型需要填写优先级。") }
    static var dnsValidationPriorityInvalid: String { String(localized: "dns.validation.priority.invalid", defaultValue: "优先级必须是 0 到 65535 之间的数字。") }

    static var analyticsTitle: String { String(localized: "analytics.title", defaultValue: "Analytics") }
    static var analyticsSectionRange: String { String(localized: "analytics.section.range", defaultValue: "时间范围") }
    static var analyticsEmpty: String { String(localized: "analytics.empty", defaultValue: "暂无统计数据") }
    static var analyticsTryAnotherRange: String { String(localized: "analytics.empty.hint", defaultValue: "切换时间范围后重试") }
    static var analyticsRange1d: String { String(localized: "analytics.range.1d", defaultValue: "1 天") }
    static var analyticsRange7d: String { String(localized: "analytics.range.7d", defaultValue: "7 天") }
    static var analyticsRange30d: String { String(localized: "analytics.range.30d", defaultValue: "30 天") }
    static var analyticsMetricRequests: String { String(localized: "analytics.metric.requests", defaultValue: "请求") }
    static var analyticsMetricPageViews: String { String(localized: "analytics.metric.pageviews", defaultValue: "浏览") }
    static var analyticsMetricVisitors: String { String(localized: "analytics.metric.visitors", defaultValue: "日访客峰值") }
    static var analyticsMetricBandwidth: String { String(localized: "analytics.metric.bandwidth", defaultValue: "流量") }
    static var analyticsAxisTime: String { String(localized: "analytics.axis.time", defaultValue: "时间") }

    static var sslTitle: String { String(localized: "ssl.title", defaultValue: "SSL 设置") }
    static var sslCurrentMode: String { String(localized: "ssl.section.currentMode", defaultValue: "当前模式") }
    static var sslSwitchMode: String { String(localized: "ssl.section.switchMode", defaultValue: "切换 SSL 模式") }
    static var sslUpdateSuccessTitle: String { String(localized: "ssl.update.success.title", defaultValue: "更新成功") }
    static func sslUpdateSuccessMessage(_ mode: String) -> String {
        let format = String(localized: "ssl.update.success.message", defaultValue: "SSL 模式已更新为 %@")
        return String(format: format, locale: .current, mode)
    }
    static var sslNoCertificatePacks: String { String(localized: "ssl.empty.certificatePacks", defaultValue: "暂无证书包") }
    static var sslPermissionDeniedHint: String {
        String(
            localized: "ssl.permission.denied.hint",
            defaultValue: "当前 API Token 无法读取 SSL 设置，请在 Cloudflare 中为该 Zone 添加 \"Zone - Zone Settings - Read\" 权限。若证书包列表为空，还需补充 \"Zone - SSL and Certificates - Read\"。"
        )
    }
    static func sslCA(_ ca: String) -> String {
        let format = String(localized: "ssl.ca", defaultValue: "CA: %@")
        return String(format: format, locale: .current, ca)
    }
    static func sslValidityDays(_ days: Int) -> String {
        let format = String(localized: "ssl.validityDays", defaultValue: "有效期: %lld 天")
        return String(format: format, locale: .current, days)
    }
    static var sslCertificatePacks: String { String(localized: "ssl.certificatePacks", defaultValue: "证书包") }
    static var sslCertificatePacksFooter: String { String(localized: "ssl.certificatePacks.footer", defaultValue: "Cloudflare 管理的 SSL 证书") }
    static var sslCertificateStatusActive: String { String(localized: "ssl.certificate.status.active", defaultValue: "已启用") }
    static var sslCertificateStatusPendingValidation: String { String(localized: "ssl.certificate.status.pendingValidation", defaultValue: "等待验证") }
    static var sslCertificateStatusPendingIssuance: String { String(localized: "ssl.certificate.status.pendingIssuance", defaultValue: "签发中") }
    static var sslCertificateStatusPendingDeployment: String { String(localized: "ssl.certificate.status.pendingDeployment", defaultValue: "部署中") }
    static var sslCertificateStatusExpired: String { String(localized: "ssl.certificate.status.expired", defaultValue: "已过期") }
    static var sslCertificateStatusUnknown: String { String(localized: "ssl.certificate.status.unknown", defaultValue: "状态未知") }

    static var workersTitle: String { String(localized: "workers.title", defaultValue: "Workers") }
    static func workersCreated(_ text: String) -> String {
        let format = String(localized: "workers.created", defaultValue: "创建: %@")
        return String(format: format, locale: .current, text)
    }
    static func workersUpdated(_ text: String) -> String {
        let format = String(localized: "workers.updated", defaultValue: "更新: %@")
        return String(format: format, locale: .current, text)
    }
    static func workersETag(_ etag: String) -> String {
        let format = String(localized: "workers.etag", defaultValue: "ETag: %@")
        return String(format: format, locale: .current, etag)
    }
    static var workersEmpty: String { String(localized: "workers.empty", defaultValue: "暂无 Worker 脚本") }
    static var workersEmptyHint: String { String(localized: "workers.empty.hint", defaultValue: "当前账户未配置 Workers 脚本") }
    static func workersA11y(_ name: String, _ time: String) -> String {
        let format = String(localized: "workers.a11y", defaultValue: "%@，创建于 %@")
        return String(format: format, locale: .current, name, time)
    }

    static var pageRulesTitle: String { String(localized: "pagerules.title", defaultValue: "Page Rules") }
    static var pageRulesPermissionDeniedTitle: String {
        String(localized: "pagerules.permission.denied.title", defaultValue: "权限不足")
    }
    static var pageRulesPermissionDeniedMessage: String {
        String(localized: "pagerules.permission.denied.message", defaultValue: "当前 API Token 无 Page Rules 权限，请在 Cloudflare 中为 Token 添加相应权限。")
    }
    static var pageRulesEmpty: String { String(localized: "pagerules.empty", defaultValue: "暂无 Page Rules") }
    static var pageRulesEmptyHint: String { String(localized: "pagerules.empty.hint", defaultValue: "点击右上角添加规则") }
    static var pageRuleDeleteConfirmMessage: String {
        String(localized: "pagerules.delete.confirm.message", defaultValue: "删除后该规则立即失效，此操作无法撤销。")
    }
    static var pageRulesEnabled: String { String(localized: "pagerules.enabled", defaultValue: "启用") }
    static var pageRulesDisabled: String { String(localized: "pagerules.disabled", defaultValue: "禁用") }
    static func pageRulesPriority(_ value: Int) -> String {
        let format = String(localized: "pagerules.priority", defaultValue: "优先级: %lld")
        return String(format: format, locale: .current, value)
    }
    static func pageRulesA11y(_ target: String, _ action: String, _ status: String) -> String {
        let format = String(localized: "pagerules.a11y", defaultValue: "%@, %@, %@")
        return String(format: format, locale: .current, target, action, status)
    }

    static var pageRulesMatchURL: String { String(localized: "pagerules.matchURL", defaultValue: "匹配 URL") }
    static var pageRulesWildcardHint: String { String(localized: "pagerules.wildcard.hint", defaultValue: "支持通配符，例如: *example.com/path/*") }
    static var pageRulesActions: String { String(localized: "pagerules.actions", defaultValue: "动作") }
    static var pageRulesType: String { String(localized: "pagerules.type", defaultValue: "类型") }
    static var pageRulesTargetURL: String { String(localized: "pagerules.targetURL", defaultValue: "目标 URL") }
    static var pageRulesStatusCode: String { String(localized: "pagerules.statusCode", defaultValue: "状态码") }
    static var pageRulesCacheLevel: String { String(localized: "pagerules.cacheLevel", defaultValue: "缓存级别") }
    static var pageRulesSSLMode: String { String(localized: "pagerules.sslMode", defaultValue: "SSL 模式") }
    static var pageRulesSecurityLevel: String { String(localized: "pagerules.securityLevel", defaultValue: "安全级别") }
    static var pageRulesSettings: String { String(localized: "pagerules.settings", defaultValue: "设置") }
    static var pageRulesStatus: String { String(localized: "pagerules.status", defaultValue: "状态") }
    static var pageRulesAddTitle: String { String(localized: "pagerules.add.title", defaultValue: "添加 Page Rule") }
    static func pageRulesPriorityStepper(_ value: Int) -> String {
        let format = String(localized: "pagerules.priority.stepper", defaultValue: "优先级: %lld")
        return String(format: format, locale: .current, value)
    }

    static var actionForwardURL: String { String(localized: "pagerules.action.forwardURL", defaultValue: "转发 URL") }
    static var actionAlwaysHTTPS: String { String(localized: "pagerules.action.alwaysHTTPS", defaultValue: "强制 HTTPS") }
    static var actionCacheLevel: String { String(localized: "pagerules.action.cacheLevel", defaultValue: "缓存级别") }
    static var actionSSLMode: String { String(localized: "pagerules.action.sslMode", defaultValue: "SSL 模式") }
    static var actionBrowserTTL: String { String(localized: "pagerules.action.browserTTL", defaultValue: "浏览器缓存 TTL") }
    static var actionSecurityLevel: String { String(localized: "pagerules.action.securityLevel", defaultValue: "安全级别") }
    static var pageRulesRedirect301: String { String(localized: "pagerules.redirect.301", defaultValue: "301 永久重定向") }
    static var pageRulesRedirect302: String { String(localized: "pagerules.redirect.302", defaultValue: "302 临时重定向") }
    static var pageRulesCacheBypass: String { String(localized: "pagerules.cache.bypass", defaultValue: "Bypass") }
    static var pageRulesCacheBasic: String { String(localized: "pagerules.cache.basic", defaultValue: "Basic") }
    static var pageRulesCacheSimplified: String { String(localized: "pagerules.cache.simplified", defaultValue: "Simplified") }
    static var pageRulesCacheAggressive: String { String(localized: "pagerules.cache.aggressive", defaultValue: "Aggressive") }
    static var pageRulesCacheEverything: String { String(localized: "pagerules.cache.everything", defaultValue: "Cache Everything") }
    static var pageRulesModeOff: String { String(localized: "pagerules.mode.off", defaultValue: "Off") }
    static var pageRulesModeFlexible: String { String(localized: "pagerules.mode.flexible", defaultValue: "Flexible") }
    static var pageRulesModeFull: String { String(localized: "pagerules.mode.full", defaultValue: "Full") }
    static var pageRulesModeStrict: String { String(localized: "pagerules.mode.strict", defaultValue: "Strict") }
    static var pageRulesSecurityLow: String { String(localized: "pagerules.security.low", defaultValue: "Low") }
    static var pageRulesSecurityMedium: String { String(localized: "pagerules.security.medium", defaultValue: "Medium") }
    static var pageRulesSecurityHigh: String { String(localized: "pagerules.security.high", defaultValue: "High") }
    static var pageRulesSecurityUnderAttack: String { String(localized: "pagerules.security.underAttack", defaultValue: "Under Attack") }

    static var rulesetsTitle: String { String(localized: "rulesets.title", defaultValue: "规则集") }
    static var rulesetsOverviewTitle: String { String(localized: "rulesets.overview.title", defaultValue: "规则集执行流") }
    static var rulesetsOverviewHint: String { String(localized: "rulesets.overview.hint", defaultValue: "规则集按请求阶段执行。按阶段分组可以让策略更清晰、可维护。") }
    static var rulesetsExecutionOrderTitle: String { String(localized: "rulesets.executionOrder.title", defaultValue: "执行顺序") }
    static var rulesetsExecutionOrderHint: String { String(localized: "rulesets.executionOrder.hint", defaultValue: "Cloudflare Rules 按固定顺序执行。选择阶段与动作时，请结合该顺序理解生效时机。") }
    static func rulesetsExecutionOrderNumber(_ number: Int) -> String {
        let format = String(localized: "rulesets.executionOrder.number", defaultValue: "顺序 %lld")
        return String(format: format, locale: .current, number)
    }
    static var rulesetsExecutionOrderSingleRedirects: String { String(localized: "rulesets.executionOrder.singleRedirects", defaultValue: "单项重定向") }
    static var rulesetsExecutionOrderSingleRedirectsHint: String { String(localized: "rulesets.executionOrder.singleRedirects.hint", defaultValue: "用于简单请求重定向，最先执行。") }
    static var rulesetsExecutionOrderURLRewriteRules: String { String(localized: "rulesets.executionOrder.urlRewriteRules", defaultValue: "URL 改写规则") }
    static var rulesetsExecutionOrderURLRewriteRulesHint: String { String(localized: "rulesets.executionOrder.urlRewriteRules.hint", defaultValue: "在后续策略阶段前重写 URL 组件。") }
    static var rulesetsExecutionOrderConfigurationRules: String { String(localized: "rulesets.executionOrder.configurationRules", defaultValue: "配置规则") }
    static var rulesetsExecutionOrderConfigurationRulesHint: String { String(localized: "rulesets.executionOrder.configurationRules.hint", defaultValue: "在源站路由前应用 Zone 配置决策。") }
    static var rulesetsExecutionOrderOriginRules: String { String(localized: "rulesets.executionOrder.originRules", defaultValue: "源站规则") }
    static var rulesetsExecutionOrderOriginRulesHint: String { String(localized: "rulesets.executionOrder.originRules.hint", defaultValue: "将命中流量路由到指定源站主机、端口或 SNI 设置。") }
    static var rulesetsExecutionOrderBulkRedirects: String { String(localized: "rulesets.executionOrder.bulkRedirects", defaultValue: "批量重定向") }
    static var rulesetsExecutionOrderBulkRedirectsHint: String { String(localized: "rulesets.executionOrder.bulkRedirects.hint", defaultValue: "在源站路由决策后评估批量重定向列表。") }
    static var rulesetsExecutionOrderManagedTransforms: String { String(localized: "rulesets.executionOrder.managedTransforms", defaultValue: "托管转换") }
    static var rulesetsExecutionOrderManagedTransformsHint: String { String(localized: "rulesets.executionOrder.managedTransforms.hint", defaultValue: "应用 Cloudflare 托管的请求转换。") }
    static var rulesetsExecutionOrderRequestHeaderTransformRules: String { String(localized: "rulesets.executionOrder.requestHeaderTransformRules", defaultValue: "请求头转换规则") }
    static var rulesetsExecutionOrderRequestHeaderTransformRulesHint: String { String(localized: "rulesets.executionOrder.requestHeaderTransformRules.hint", defaultValue: "在缓存与 Snippets 处理前调整请求头。") }
    static var rulesetsExecutionOrderCacheRules: String { String(localized: "rulesets.executionOrder.cacheRules", defaultValue: "缓存规则") }
    static var rulesetsExecutionOrderCacheRulesHint: String { String(localized: "rulesets.executionOrder.cacheRules.hint", defaultValue: "在请求改写后确定缓存行为。") }
    static var rulesetsExecutionOrderSnippets: String { String(localized: "rulesets.executionOrder.snippets", defaultValue: "代码片段") }
    static var rulesetsExecutionOrderSnippetsHint: String { String(localized: "rulesets.executionOrder.snippets.hint", defaultValue: "在请求流程后段执行 Snippet 逻辑。") }
    static var rulesetsExecutionOrderCloudConnector: String { String(localized: "rulesets.executionOrder.cloudConnector", defaultValue: "云连接器") }
    static var rulesetsExecutionOrderCloudConnectorHint: String { String(localized: "rulesets.executionOrder.cloudConnector.hint", defaultValue: "在后段阶段将请求连接到云服务提供方。") }

    static var rulesetsExecutionOrderLateTransformHint: String { String(localized: "rulesets.executionOrder.lateTransform.hint", defaultValue: "后置转换阶段在更早的请求改写阶段之后执行。") }
    static func rulesetsOverviewCount(_ count: Int) -> String {
        let format = String(localized: "rulesets.overview.count", defaultValue: "%lld 个规则集")
        return String(format: format, locale: .current, count)
    }
    static var rulesetsEmpty: String { String(localized: "rulesets.empty", defaultValue: "暂无规则集") }
    static var rulesetsEmptyHint: String { String(localized: "rulesets.empty.hint", defaultValue: "点击右上角添加规则集") }
    static func rulesetsRuleCount(_ count: Int) -> String {
        let format = String(localized: "rulesets.ruleCount", defaultValue: "规则数: %lld")
        return String(format: format, locale: .current, count)
    }
    static func rulesetsPhaseCount(_ count: Int) -> String {
        let format = String(localized: "rulesets.phase.count", defaultValue: "%lld 条规则")
        return String(format: format, locale: .current, count)
    }
    static var rulesetsCreateTitle: String { String(localized: "rulesets.create.title", defaultValue: "创建规则集") }
    static var rulesetsCreateMenuCustom: String { String(localized: "rulesets.create.menu.custom", defaultValue: "创建自定义规则集") }
    static var rulesetsCreateMenuOrigin: String { String(localized: "rulesets.create.menu.origin", defaultValue: "创建源站规则") }
    static var rulesetsCreateMenuTransform: String { String(localized: "rulesets.create.menu.transform", defaultValue: "创建转换规则") }

    static var rulesetsCreateSectionTemplate: String { String(localized: "rulesets.create.section.template", defaultValue: "模板") }
    static var rulesetsCreateTemplate: String { String(localized: "rulesets.create.template", defaultValue: "规则模板") }
    static var rulesetsCreateTemplateCustomHint: String { String(localized: "rulesets.create.template.custom.hint", defaultValue: "从空白模板创建，手动选择阶段与规则语义。") }
    static var rulesetsCreateTemplateOriginHint: String { String(localized: "rulesets.create.template.origin.hint", defaultValue: "用于源站路由规则，快速进入源站规则工作流。") }
    static var rulesetsCreateTemplateTransformHint: String { String(localized: "rulesets.create.template.transform.hint", defaultValue: "用于请求改写与头部处理规则。") }

    static var rulesetsPresetNameOrigin: String { String(localized: "rulesets.create.presetName.origin", defaultValue: "源站规则 - 默认") }
    static var rulesetsPresetNameTransform: String { String(localized: "rulesets.create.presetName.transform", defaultValue: "转换规则 - 默认") }

    static var rulesetsCreateSectionBasic: String { String(localized: "rulesets.create.section.basic", defaultValue: "基本信息") }
    static var rulesetsName: String { String(localized: "rulesets.name", defaultValue: "名称") }
    static var rulesetsDescription: String { String(localized: "rulesets.description", defaultValue: "描述") }
    static var rulesetsDescriptionPlaceholder: String { String(localized: "rulesets.description.placeholder", defaultValue: "可选描述") }
    static var rulesetsKind: String { String(localized: "rulesets.kind", defaultValue: "类型") }
    static var rulesetsPhase: String { String(localized: "rulesets.phase", defaultValue: "阶段") }
    static var rulesetsPhaseFirewallCustom: String { String(localized: "rulesets.phase.firewallCustom", defaultValue: "自定义防火墙") }
    static var rulesetsPhaseOrigin: String { String(localized: "rulesets.phase.origin", defaultValue: "源站规则") }
    static var rulesetsPhaseTransform: String { String(localized: "rulesets.phase.transform", defaultValue: "转换") }
    static var rulesetsPhaseLateTransform: String { String(localized: "rulesets.phase.lateTransform", defaultValue: "后置转换") }
    static var rulesetsPhaseFirewallCustomHint: String { String(localized: "rulesets.phase.firewallCustom.hint", defaultValue: "检查请求并应用拦截、质询、记录等动作。") }
    static var rulesetsPhaseOriginHint: String { String(localized: "rulesets.phase.origin.hint", defaultValue: "覆盖源站路由细节，例如主机头、SNI 或目标端口。") }
    static var rulesetsPhaseTransformHint: String { String(localized: "rulesets.phase.transform.hint", defaultValue: "在源站处理前改写请求组成部分。") }
    static var rulesetsPhaseLateTransformHint: String { String(localized: "rulesets.phase.lateTransform.hint", defaultValue: "在请求链路更后阶段应用最终改写。") }
    static var rulesetsPhaseGenericHint: String { String(localized: "rulesets.phase.generic.hint", defaultValue: "在特定请求阶段生效。") }
    static var rulesetsContextTitle: String { String(localized: "rulesets.context.title", defaultValue: "执行上下文") }
    static var rulesetsInfoSection: String { String(localized: "rulesets.section.info", defaultValue: "规则集信息") }
    static var rulesetsRulesSection: String { String(localized: "rulesets.section.rules", defaultValue: "规则") }
    static var rulesetsRulesEmpty: String { String(localized: "rulesets.rules.empty", defaultValue: "暂无规则") }
    static var rulesetsRulesEmptyHint: String { String(localized: "rulesets.rules.empty.hint", defaultValue: "点击右上角添加规则") }
    static var rulesetsPhaseUnavailable: String { String(localized: "rulesets.phase.unavailable", defaultValue: "当前阶段不可用") }
    static var rulesetsPhaseUnavailableHint: String { String(localized: "rulesets.phase.unavailable.hint", defaultValue: "当前账户或套餐暂不支持该规则阶段。") }
    static var rulesetsRuleCreateTitle: String { String(localized: "rulesets.rule.create.title", defaultValue: "添加规则") }
    static var rulesetsRuleEditTitle: String { String(localized: "rulesets.rule.edit.title", defaultValue: "编辑规则") }
    static var rulesetsRuleDeleteConfirmMessage: String {
        String(localized: "rulesets.rule.delete.confirm.message", defaultValue: "删除后该规则立即失效，此操作无法撤销。")
    }
    static var rulesetsRuleSection: String { String(localized: "rulesets.rule.section", defaultValue: "规则配置") }
    static var rulesetsAction: String { String(localized: "rulesets.rule.action", defaultValue: "动作") }
    static var rulesetsActionBlock: String { String(localized: "rulesets.action.block", defaultValue: "拦截") }
    static var rulesetsActionChallenge: String { String(localized: "rulesets.action.challenge", defaultValue: "质询") }
    static var rulesetsActionJSChallenge: String { String(localized: "rulesets.action.jsChallenge", defaultValue: "JS 质询") }
    static var rulesetsActionManagedChallenge: String { String(localized: "rulesets.action.managedChallenge", defaultValue: "托管质询") }
    static var rulesetsActionLog: String { String(localized: "rulesets.action.log", defaultValue: "记录") }
    static var rulesetsActionSkip: String { String(localized: "rulesets.action.skip", defaultValue: "跳过") }
    static var rulesetsActionRoute: String { String(localized: "rulesets.action.route", defaultValue: "路由") }
    static var rulesetsActionRewrite: String { String(localized: "rulesets.action.rewrite", defaultValue: "改写") }
    static var rulesetsActionRedirect: String { String(localized: "rulesets.action.redirect", defaultValue: "重定向") }
    static var rulesetsActionSetConfig: String { String(localized: "rulesets.action.setConfig", defaultValue: "设置配置项") }
    static var rulesetsActionSetCacheSettings: String { String(localized: "rulesets.action.setCacheSettings", defaultValue: "设置缓存参数") }
    static var rulesetsActionCompressResponse: String { String(localized: "rulesets.action.compressResponse", defaultValue: "压缩响应") }
    static var rulesetsActionServeError: String { String(localized: "rulesets.action.serveError", defaultValue: "返回错误页") }
    static var rulesetsActionExecute: String { String(localized: "rulesets.action.execute", defaultValue: "执行") }
    static var rulesetsActionBlockHint: String { String(localized: "rulesets.action.block.hint", defaultValue: "立即拦截命中请求。") }
    static var rulesetsActionChallengeHint: String { String(localized: "rulesets.action.challenge.hint", defaultValue: "对命中请求要求访客完成质询验证。") }
    static var rulesetsActionLogHint: String { String(localized: "rulesets.action.log.hint", defaultValue: "仅记录命中请求，不阻断流量。") }
    static var rulesetsActionSkipHint: String { String(localized: "rulesets.action.skip.hint", defaultValue: "对命中请求跳过指定产品。") }
    static var rulesetsActionRouteHint: String { String(localized: "rulesets.action.route.hint", defaultValue: "将命中请求路由到指定源站。") }
    static var rulesetsActionRewriteHint: String { String(localized: "rulesets.action.rewrite.hint", defaultValue: "改写命中流量的请求地址或请求头。") }
    static var rulesetsActionRedirectHint: String { String(localized: "rulesets.action.redirect.hint", defaultValue: "将命中请求重定向到其他链接。") }
    static var rulesetsActionConfigHint: String { String(localized: "rulesets.action.config.hint", defaultValue: "覆盖命中请求的 Cloudflare 设置。") }
    static var rulesetsActionCacheHint: String { String(localized: "rulesets.action.cache.hint", defaultValue: "自定义命中请求的缓存行为。") }
    static var rulesetsActionCompressHint: String { String(localized: "rulesets.action.compress.hint", defaultValue: "定义命中响应的压缩算法。") }
    static var rulesetsActionServeErrorHint: String { String(localized: "rulesets.action.serveError.hint", defaultValue: "为命中请求返回自定义错误页。") }
    static var rulesetsActionGenericHint: String { String(localized: "rulesets.action.generic.hint", defaultValue: "当表达式命中时执行对应动作。") }
    static var rulesetsActionRedirectTitle: String { String(localized: "rulesets.action.redirect.title", defaultValue: "链接重定向") }
    static var rulesetsActionRedirectPlaceholder: String { String(localized: "rulesets.action.redirect.placeholder", defaultValue: "配置重定向目标链接、状态码与查询字符串行为。") }
    static var rulesetsActionServeErrorTitle: String { String(localized: "rulesets.action.serveError.title", defaultValue: "自定义错误响应") }
    static var rulesetsActionServeErrorPlaceholder: String { String(localized: "rulesets.action.serveError.placeholder", defaultValue: "配置错误页内容、内容类型与状态码。") }
    static var rulesetsActionCompressTitle: String { String(localized: "rulesets.action.compress.title", defaultValue: "压缩") }
    static var rulesetsActionCompressPlaceholder: String { String(localized: "rulesets.action.compress.placeholder", defaultValue: "为命中响应选择压缩算法。") }
    static var rulesetsActionConfigTitle: String { String(localized: "rulesets.action.config.title", defaultValue: "配置覆盖") }
    static var rulesetsActionConfigPlaceholder: String { String(localized: "rulesets.action.config.placeholder", defaultValue: "覆盖 SSL、安全级别等 Cloudflare 设置。") }
    static var rulesetsActionCacheTitle: String { String(localized: "rulesets.action.cache.title", defaultValue: "缓存设置") }
    static var rulesetsActionCachePlaceholder: String { String(localized: "rulesets.action.cache.placeholder", defaultValue: "配置边缘 TTL、浏览器缓存 TTL 与缓存资格。") }
    static var rulesetsActionParameters: String { String(localized: "rulesets.actionParameters", defaultValue: "动作参数") }
    static var rulesetsActionParametersHint: String { String(localized: "rulesets.actionParameters.hint", defaultValue: "用于高级动作参数的可选 JSON 对象。") }
    static var rulesetsActionParametersInvalid: String { String(localized: "rulesets.actionParameters.invalid", defaultValue: "动作参数 JSON 必须是合法的 JSON 对象。") }
    static var rulesetsActionParametersJSONPlaceholder: String { String(localized: "rulesets.actionParameters.json.placeholder", defaultValue: "{\n  \"products\": [\"waf\"]\n}") }
    static var rulesetsRedirectUseExpression: String { String(localized: "rulesets.redirect.useExpression", defaultValue: "使用表达式") }
    static var rulesetsRedirectExpressionPlaceholder: String { String(localized: "rulesets.redirect.expression.placeholder", defaultValue: "concat(\"https://\", http.host, \"/new-path\")") }
    static var rulesetsRedirectURLPlaceholder: String { String(localized: "rulesets.redirect.url.placeholder", defaultValue: "https://example.com/new-path") }
    static var rulesetsRedirectTargetURL: String { String(localized: "rulesets.redirect.targetURL", defaultValue: "目标链接") }
    static var rulesetsRedirectExpressionHint: String { String(localized: "rulesets.redirect.expression.hint", defaultValue: "使用 Cloudflare 表达式动态构建重定向链接。") }
    static var rulesetsRedirectURLHint: String { String(localized: "rulesets.redirect.url.hint", defaultValue: "输入完整链接，将命中请求重定向到该地址。") }
    static var rulesetsRedirectStatusCode: String { String(localized: "rulesets.redirect.statusCode", defaultValue: "状态码") }
    static var rulesetsRedirectPermanent: String { String(localized: "rulesets.redirect.permanent", defaultValue: "永久重定向") }
    static var rulesetsRedirectTemporary: String { String(localized: "rulesets.redirect.temporary", defaultValue: "临时重定向") }
    static var rulesetsRedirectTemporaryStrict: String { String(localized: "rulesets.redirect.temporaryStrict", defaultValue: "临时重定向（严格）") }
    static var rulesetsRedirectPermanentStrict: String { String(localized: "rulesets.redirect.permanentStrict", defaultValue: "永久重定向（严格）") }
    static var rulesetsRedirectPreserveQuery: String { String(localized: "rulesets.redirect.preserveQuery", defaultValue: "保留查询字符串") }
    static var rulesetsRedirectOptions: String { String(localized: "rulesets.redirect.options", defaultValue: "重定向选项") }
    static var serveErrorContent: String { String(localized: "serveError.content", defaultValue: "错误页内容") }
    static var serveErrorContentPlaceholder: String { String(localized: "serveError.content.placeholder", defaultValue: "<html><body><h1>Error</h1></body></html>") }
    static var serveErrorContentHint: String { String(localized: "serveError.content.hint", defaultValue: "错误页内容支持 HTML、纯文本、JSON 或 XML（最大 10 KB）。") }
    static var serveErrorContentType: String { String(localized: "serveError.contentType", defaultValue: "内容类型") }
    static var serveErrorStatusCode: String { String(localized: "serveError.statusCode", defaultValue: "状态码") }
    static var serveErrorStatusCodeHint: String { String(localized: "serveError.statusCode.hint", defaultValue: "返回给客户端的 HTTP 状态码（400-999）。") }
    static var compressAlgorithms: String { String(localized: "compress.algorithms", defaultValue: "压缩算法") }
    static var compressAlgorithmsHint: String { String(localized: "compress.algorithms.hint", defaultValue: "请选择响应压缩算法。若使用 'none'、'auto'、'default'，请放在末尾。") }
    static var configBooleanSettings: String { String(localized: "config.booleanSettings", defaultValue: "功能开关") }
    static var configBooleanSettingsHint: String { String(localized: "config.booleanSettings.hint", defaultValue: "覆盖命中请求的功能设置；选择“–”表示保持不变。") }
    static var configAutomaticHTTPSRewrites: String { String(localized: "config.automaticHTTPSRewrites", defaultValue: "自动 HTTPS 重写") }
    static var configBIC: String { String(localized: "config.bic", defaultValue: "浏览器完整性检查") }
    static var configEmailObfuscation: String { String(localized: "config.emailObfuscation", defaultValue: "邮箱混淆") }
    static var configHotlinkProtection: String { String(localized: "config.hotlinkProtection", defaultValue: "防盗链保护") }
    static var configRocketLoader: String { String(localized: "config.rocketLoader", defaultValue: "Rocket Loader") }
    static var configOpportunisticEncryption: String { String(localized: "config.opportunisticEncryption", defaultValue: "机会性加密") }
    static var configFonts: String { String(localized: "config.fonts", defaultValue: "Cloudflare 字体") }
    static var configDisableRUM: String { String(localized: "config.disableRUM", defaultValue: "禁用 RUM") }
    static var configDisableZaraz: String { String(localized: "config.disableZaraz", defaultValue: "禁用 Zaraz") }
    static var configAdvancedSettings: String { String(localized: "config.advancedSettings", defaultValue: "高级设置") }
    static var configSecurityLevel: String { String(localized: "config.securityLevel", defaultValue: "安全级别") }
    static var configSSL: String { String(localized: "config.ssl", defaultValue: "SSL 模式") }
    static var configPolish: String { String(localized: "config.polish", defaultValue: "Polish 图像优化") }
    static var configMinTLSVersion: String { String(localized: "config.minTLSVersion", defaultValue: "最低 TLS 版本") }
    static var cacheCacheControl: String { String(localized: "cache.cacheControl", defaultValue: "缓存控制") }
    static var cacheEligibility: String { String(localized: "cache.eligibility", defaultValue: "缓存资格") }
    static var cacheEdgeTTL: String { String(localized: "cache.edgeTTL", defaultValue: "边缘 TTL") }
    static var cacheEdgeTTLMode: String { String(localized: "cache.edgeTTL.mode", defaultValue: "边缘 TTL 模式") }
    static var cacheBrowserTTL: String { String(localized: "cache.browserTTL", defaultValue: "浏览器缓存 TTL") }
    static var cacheBrowserTTLMode: String { String(localized: "cache.browserTTL.mode", defaultValue: "浏览器缓存 TTL 模式") }
    static var cacheTTLSeconds: String { String(localized: "cache.ttl.seconds", defaultValue: "TTL（秒）") }
    static var cacheModeRespectOrigin: String { String(localized: "cache.mode.respectOrigin", defaultValue: "遵循源站") }
    static var cacheModeOverrideOrigin: String { String(localized: "cache.mode.overrideOrigin", defaultValue: "覆盖源站") }
    static var cacheModeBypassByDefault: String { String(localized: "cache.mode.bypassByDefault", defaultValue: "默认绕过") }
    static var cacheModeBypas: String { String(localized: "cache.mode.bypass", defaultValue: "绕过") }
    static var cacheRespectStrongEtags: String { String(localized: "cache.respectStrongEtags", defaultValue: "遵循强 ETag") }
    static var cacheOriginErrorPagePassthru: String { String(localized: "cache.originErrorPagePassthru", defaultValue: "源站错误页透传") }
    static var cacheReserveEligible: String { String(localized: "cache.reserveEligible", defaultValue: "缓存预留资格") }
    static var cacheAdvancedOptions: String { String(localized: "cache.advancedOptions", defaultValue: "高级选项") }
    static var rulesetsOriginDestinationHost: String { String(localized: "rulesets.origin.destinationHost", defaultValue: "目标主机") }
    static var rulesetsOriginDestinationPort: String { String(localized: "rulesets.origin.destinationPort", defaultValue: "目标端口") }
    static var rulesetsOriginHostHeader: String { String(localized: "rulesets.origin.hostHeader", defaultValue: "主机头") }
    static var rulesetsOriginSNI: String { String(localized: "rulesets.origin.sni", defaultValue: "SNI") }
    static var rulesetsOriginTemplate: String { String(localized: "rulesets.origin.template", defaultValue: "源站模板") }
    static var rulesetsOriginBuilderTitle: String { String(localized: "rulesets.origin.builder.title", defaultValue: "源站规则构建器") }
    static var rulesetsOriginBuilderConditionTitle: String { String(localized: "rulesets.origin.builder.condition", defaultValue: "条件") }
    static var rulesetsOriginBuilderActionTitle: String { String(localized: "rulesets.origin.builder.action", defaultValue: "路由目标") }
    static var rulesetsOriginBuilderPreviewTitle: String { String(localized: "rulesets.origin.builder.preview", defaultValue: "参数预览") }
    static var rulesetsOriginTemplateChangePort: String { String(localized: "rulesets.origin.template.changePort", defaultValue: "修改端口") }
    static var rulesetsOriginTemplateChangeHost: String { String(localized: "rulesets.origin.template.changeHost", defaultValue: "修改源站主机") }
    static var rulesetsOriginTemplateHostHeader: String { String(localized: "rulesets.origin.template.hostHeader", defaultValue: "覆盖主机头") }
    static var rulesetsOriginTemplateSNI: String { String(localized: "rulesets.origin.template.sni", defaultValue: "覆盖 SNI") }
    static var rulesetsOriginTemplateCustom: String { String(localized: "rulesets.origin.template.custom", defaultValue: "自定义路由") }
    static var rulesetsOriginTemplateChangePortHint: String { String(localized: "rulesets.origin.template.changePort.hint", defaultValue: "与控制台模板一致：保留源站主机，仅修改目标端口。") }
    static var rulesetsOriginTemplateChangeHostHint: String { String(localized: "rulesets.origin.template.changeHost.hint", defaultValue: "将命中流量路由到其他源站主机（可选自定义端口）。") }
    static var rulesetsOriginTemplateHostHeaderHint: String { String(localized: "rulesets.origin.template.hostHeader.hint", defaultValue: "保持目标不变，覆盖主机头用于源站侧路由。") }
    static var rulesetsOriginTemplateSNIHint: String { String(localized: "rulesets.origin.template.sni.hint", defaultValue: "为命中请求覆盖 TLS SNI。") }
    static var rulesetsOriginTemplateCustomHint: String { String(localized: "rulesets.origin.template.custom.hint", defaultValue: "在一条规则中配置多个源站路由参数。") }
    static var rulesetsOriginMatchModeTitle: String { String(localized: "rulesets.origin.matchMode.title", defaultValue: "请求匹配模式") }
    static var rulesetsOriginMatchModeCustom: String { String(localized: "rulesets.origin.matchMode.custom", defaultValue: "自定义匹配") }
    static var rulesetsOriginMatchModeAllRequests: String { String(localized: "rulesets.origin.matchMode.allRequests", defaultValue: "所有请求") }
    static var rulesetsOriginMatchModeAllRequestsHint: String { String(localized: "rulesets.origin.matchMode.allRequests.hint", defaultValue: "将对所有进入请求应用本规则。") }
    static var rulesetsOriginConditionLead: String { String(localized: "rulesets.origin.condition.lead", defaultValue: "若传入请求满足以下条件…") }
    static var rulesetsConditionPhaseHintWAF: String { String(localized: "rulesets.condition.phaseHint.waf", defaultValue: "当前仅显示自定义 WAF 规则常用字段，并按推荐顺序排序。") }
    static var rulesetsConditionPhaseHintRateLimit: String { String(localized: "rulesets.condition.phaseHint.rateLimit", defaultValue: "当前仅显示速率限制规则可用字段，并按推荐顺序排序。") }
    static var rulesetsConditionFieldGroupRecommended: String { String(localized: "rulesets.condition.fieldGroup.recommended", defaultValue: "推荐字段") }
    static var rulesetsConditionFieldGroupRequest: String { String(localized: "rulesets.condition.fieldGroup.request", defaultValue: "请求属性") }
    static var rulesetsConditionFieldGroupClient: String { String(localized: "rulesets.condition.fieldGroup.client", defaultValue: "客户端属性") }
    static var rulesetsConditionFieldGroupGeography: String { String(localized: "rulesets.condition.fieldGroup.geography", defaultValue: "地理属性") }
    static var rulesetsOriginActionLead: String { String(localized: "rulesets.origin.action.lead", defaultValue: "则路由到…") }
    static var rulesetsOriginConditionHost: String { String(localized: "rulesets.origin.condition.host", defaultValue: "条件主机（可选）") }
    static var rulesetsOriginConditionPathPrefix: String { String(localized: "rulesets.origin.condition.pathPrefix", defaultValue: "条件路径前缀（可选）") }
    static var rulesetsOriginConditionMethod: String { String(localized: "rulesets.origin.condition.method", defaultValue: "条件方法") }
    static var rulesetsOriginConditionMethodAny: String { String(localized: "rulesets.origin.condition.method.any", defaultValue: "任意方法") }
    static var rulesetsOriginConditionJoin: String { String(localized: "rulesets.origin.condition.join", defaultValue: "连接方式") }
    static var rulesetsOriginConditionField: String { String(localized: "rulesets.origin.condition.field", defaultValue: "字段") }
    static var rulesetsOriginConditionOperator: String { String(localized: "rulesets.origin.condition.operator", defaultValue: "运算符") }
    static var rulesetsOriginConditionValue: String { String(localized: "rulesets.origin.condition.value", defaultValue: "值") }
    static var rulesetsOriginConditionValueAny: String { String(localized: "rulesets.origin.condition.value.any", defaultValue: "任意") }
    static var rulesetsOriginConditionPlaceholderHost: String { String(localized: "rulesets.origin.condition.placeholder.host", defaultValue: "example.com") }
    static var rulesetsOriginConditionPlaceholderURI: String { String(localized: "rulesets.origin.condition.placeholder.uri", defaultValue: "/store/cart?step=1") }
    static var rulesetsOriginConditionPlaceholderPath: String { String(localized: "rulesets.origin.condition.placeholder.path", defaultValue: "/api/v1/") }
    static var rulesetsOriginConditionPlaceholderMethod: String { String(localized: "rulesets.origin.condition.placeholder.method", defaultValue: "GET") }
    static var rulesetsOriginConditionPlaceholderQuery: String { String(localized: "rulesets.origin.condition.placeholder.query", defaultValue: "lang=en") }
    static var rulesetsOriginConditionPlaceholderCountry: String { String(localized: "rulesets.origin.condition.placeholder.country", defaultValue: "US") }
    static var rulesetsOriginConditionPlaceholderSourceIP: String { String(localized: "rulesets.origin.condition.placeholder.sourceIp", defaultValue: "192.0.2.1 or 2001:db8::1") }
    static var rulesetsOriginConditionPlaceholderSourceIPList: String { String(localized: "rulesets.origin.condition.placeholder.sourceIpList", defaultValue: "192.0.2.1, 198.51.100.0/24") }
    static var rulesetsOriginConditionPlaceholderUserAgent: String { String(localized: "rulesets.origin.condition.placeholder.userAgent", defaultValue: "Mozilla") }
    static var rulesetsOriginConditionPlaceholderRegex: String { String(localized: "rulesets.origin.condition.placeholder.regex", defaultValue: "^/api/(v1|v2)/.*$") }
    static var rulesetsOriginConditionGuidanceRegex: String { String(localized: "rulesets.origin.condition.guidance.regex", defaultValue: "正则遵循 NSRegularExpression 语法，默认区分大小写。") }
    static var rulesetsOriginConditionGuidanceSourceIPList: String { String(localized: "rulesets.origin.condition.guidance.sourceIpList", defaultValue: "使用逗号或空格分隔多个 IP/CIDR。例如：192.0.2.1, 198.51.100.0/24") }
    static var rulesetsOriginRegexTestTitle: String { String(localized: "rulesets.origin.condition.regexTest.title", defaultValue: "正则测试") }
    static var rulesetsOriginRegexTestPlaceholder: String { String(localized: "rulesets.origin.condition.regexTest.placeholder", defaultValue: "输入用于测试正则的样本文本") }
    static var rulesetsOriginRegexTestMatched: String { String(localized: "rulesets.origin.condition.regexTest.matched", defaultValue: "样本文本匹配") }
    static var rulesetsOriginRegexTestNotMatched: String { String(localized: "rulesets.origin.condition.regexTest.notMatched", defaultValue: "样本文本不匹配") }
    static var rulesetsOriginRegexTestInvalidPattern: String { String(localized: "rulesets.origin.condition.regexTest.invalidPattern", defaultValue: "请先修复正则表达式后再测试") }
    static var rulesetsOriginConditionValidationHost: String { String(localized: "rulesets.origin.condition.validation.host", defaultValue: "主机名不能包含空格") }
    static var rulesetsOriginConditionValidationPath: String { String(localized: "rulesets.origin.condition.validation.path", defaultValue: "路径应以 '/' 开头") }
    static var rulesetsOriginConditionValidationURI: String { String(localized: "rulesets.origin.condition.validation.uri", defaultValue: "请求地址应以 '/'、'http://' 或 'https://' 开头") }
    static var rulesetsOriginConditionValidationRegex: String { String(localized: "rulesets.origin.condition.validation.regex", defaultValue: "正则表达式无效") }
    static var rulesetsOriginConditionValidationSourceIP: String { String(localized: "rulesets.origin.condition.validation.sourceIp", defaultValue: "请输入有效的 IP 或 CIDR") }
    static var rulesetsOriginConditionValidationSourceIPList: String { String(localized: "rulesets.origin.condition.validation.sourceIpList", defaultValue: "一个或多个 IP/CIDR 值无效") }
    static var rulesetsCountrySelectorTitle: String { String(localized: "rulesets.origin.countrySelector.title", defaultValue: "选择国家/地区") }
    static var rulesetsCountrySelectorSearchPrompt: String { String(localized: "rulesets.origin.countrySelector.search", defaultValue: "按代码或国家名称搜索") }
    static var rulesetsCountrySelectorCommon: String { String(localized: "rulesets.origin.countrySelector.common", defaultValue: "常用国家/地区") }
    static var rulesetsCountrySelectorAll: String { String(localized: "rulesets.origin.countrySelector.all", defaultValue: "全部国家/地区") }
    static var rulesetsOriginConditionAdd: String { String(localized: "rulesets.origin.condition.add", defaultValue: "添加条件") }
    static var rulesetsOriginConditionActionsHint: String { String(localized: "rulesets.origin.condition.actions.hint", defaultValue: "可继续添加条件，或打开更多操作。") }
    static var rulesetsOriginConditionDelete: String { String(localized: "rulesets.origin.condition.delete", defaultValue: "删除条件") }
    static var rulesetsOriginConditionDuplicate: String { String(localized: "rulesets.origin.condition.duplicate", defaultValue: "复制条件") }
    static var rulesetsOriginConditionClearAll: String { String(localized: "rulesets.origin.condition.clearAll", defaultValue: "清空全部") }
    static var rulesetsOriginConditionClearAllConfirmTitle: String { String(localized: "rulesets.origin.condition.clearAll.confirm.title", defaultValue: "确认清空全部条件？") }
    static var rulesetsOriginConditionClearAllConfirmMessage: String { String(localized: "rulesets.origin.condition.clearAll.confirm.message", defaultValue: "此操作会移除所有条件行，并重置为一行空条件。") }
    static func rulesetsOriginConditionCardTitle(_ index: Int) -> String {
        let format = String(localized: "rulesets.origin.condition.cardTitle", defaultValue: "条件 %lld")
        return String(format: format, locale: .current, index)
    }
    static var rulesetsOriginConditionCollapse: String { String(localized: "rulesets.origin.condition.collapse", defaultValue: "收起") }
    static var rulesetsOriginConditionExpand: String { String(localized: "rulesets.origin.condition.expand", defaultValue: "展开") }
    static var rulesetsOriginConditionCollapsedEmpty: String { String(localized: "rulesets.origin.condition.collapsed.empty", defaultValue: "未配置值") }
    static func rulesetsOriginConditionSummary(_ field: String, _ op: String, _ value: String) -> String {
        let format = String(localized: "rulesets.origin.condition.summary", defaultValue: "%1$@ %2$@ %3$@")
        return String(format: format, locale: .current, field, op, value)
    }
    static var rulesetsOriginUseCustomExpression: String { String(localized: "rulesets.origin.useCustomExpression", defaultValue: "使用自定义表达式") }
    static var rulesetsOriginExpressionInputMode: String { String(localized: "rulesets.origin.expressionInputMode", defaultValue: "表达式输入模式") }
    static var rulesetsOriginExpressionInputModeVisual: String { String(localized: "rulesets.origin.expressionInputMode.visual", defaultValue: "可视化构建") }
    static var rulesetsOriginExpressionInputModeRaw: String { String(localized: "rulesets.origin.expressionInputMode.raw", defaultValue: "原始表达式") }
    static var rulesetsLogicalAnd: String { String(localized: "rulesets.logical.and", defaultValue: "and") }
    static var rulesetsLogicalOr: String { String(localized: "rulesets.logical.or", defaultValue: "or") }
    static func rulesetsCountryDisplay(_ code: String, _ name: String) -> String {
        let format = String(localized: "rulesets.country.display", defaultValue: "%1$@ - %2$@")
        return String(format: format, locale: .current, code, name)
    }
    static var rulesetsOriginKeep: String { String(localized: "rulesets.origin.keep", defaultValue: "保留") }
    static var rulesetsOriginOverride: String { String(localized: "rulesets.origin.override", defaultValue: "重写") }
    static var rulesetsOriginDNSRecord: String { String(localized: "rulesets.origin.dnsRecord", defaultValue: "DNS 记录") }
    static var rulesetsOriginActionParametersHint: String { String(localized: "rulesets.origin.actionParameters.hint", defaultValue: "与控制台行为一致：设置源站主机/端口、主机头，以及可选的 SNI 覆盖。") }
    static var rulesetsTransformURIRewrite: String { String(localized: "rulesets.transform.uriRewrite", defaultValue: "请求地址改写") }
    static var rulesetsTransformURIPathValue: String { String(localized: "rulesets.transform.uri.path", defaultValue: "路径值") }
    static var rulesetsTransformURIQueryValue: String { String(localized: "rulesets.transform.uri.query", defaultValue: "查询值") }
    static var rulesetsTransformURIRewriteHint: String { String(localized: "rulesets.transform.uriRewrite.hint", defaultValue: "留空则保持原始路径或查询参数。") }
    static var rulesetsTransformHeaderRewrite: String { String(localized: "rulesets.transform.headerRewrite", defaultValue: "请求头改写") }
    static var rulesetsTransformHeaderName: String { String(localized: "rulesets.transform.header.name", defaultValue: "请求头名称") }
    static var rulesetsTransformHeaderOperation: String { String(localized: "rulesets.transform.header.operation", defaultValue: "操作") }
    static var rulesetsTransformHeaderOperationSet: String { String(localized: "rulesets.transform.header.operation.set", defaultValue: "设置") }
    static var rulesetsTransformHeaderOperationRemove: String { String(localized: "rulesets.transform.header.operation.remove", defaultValue: "移除") }
    static var rulesetsTransformHeaderValue: String { String(localized: "rulesets.transform.header.value", defaultValue: "请求头值") }
    static var rulesetsTransformHeaderAdd: String { String(localized: "rulesets.transform.header.add", defaultValue: "添加请求头规则") }
    static var rulesetsTransformHeaderEmpty: String { String(localized: "rulesets.transform.header.empty", defaultValue: "尚未添加请求头改写规则。") }
    static var rulesetsTransformHeaderRewriteHint: String { String(localized: "rulesets.transform.headerRewrite.hint", defaultValue: "通过结构化表单设置或移除请求头。") }
    static var rulesetsExpression: String { String(localized: "rulesets.rule.expression", defaultValue: "表达式") }
    static var rulesetsExpressionPlaceholder: String { String(localized: "rulesets.rule.expression.placeholder", defaultValue: "例如: (http.request.uri.path contains \"/admin\")") }
    static var rulesetsExpressionEditorHint: String { String(localized: "rulesets.rule.expression.editor.hint", defaultValue: "参考 Cloudflare 控制台表达式编辑器：使用字段、运算符和值组成表达式。") }
    static var rulesetsExpressionQuickSnippets: String { String(localized: "rulesets.rule.expression.quickSnippets", defaultValue: "快捷片段") }
    static var rulesetsExprSnippetPathAdmin: String { String(localized: "rulesets.rule.expression.snippet.pathAdmin", defaultValue: "路径以 /admin 开头") }
    static var rulesetsExprSnippetHostEquals: String { String(localized: "rulesets.rule.expression.snippet.hostEquals", defaultValue: "主机等于") }
    static var rulesetsExprSnippetMethodGet: String { String(localized: "rulesets.rule.expression.snippet.methodGet", defaultValue: "方法为 GET") }
    static var rulesetsExprSnippetPathAPI: String { String(localized: "rulesets.rule.expression.snippet.pathApi", defaultValue: "路径以 /api 开头") }
    static var rulesetsExprSnippetQueryLang: String { String(localized: "rulesets.rule.expression.snippet.queryLang", defaultValue: "查询参数包含 lang") }
    static var rulesetsExprSnippetHeaderUA: String { String(localized: "rulesets.rule.expression.snippet.headerUA", defaultValue: "用户代理包含") }
    static var rulesetsExprSnippetCountry: String { String(localized: "rulesets.rule.expression.snippet.country", defaultValue: "国家代码等于") }
    static var rulesetsExprSnippetPathLogin: String { String(localized: "rulesets.rule.expression.snippet.pathLogin", defaultValue: "路径为 /login") }
    static var rulesetsExprSnippetMethodPost: String { String(localized: "rulesets.rule.expression.snippet.methodPost", defaultValue: "方法为 POST") }
    static var rulesetsExpressionInsertField: String { String(localized: "rulesets.rule.expression.insert.field", defaultValue: "插入字段") }
    static var rulesetsExpressionInsertOperator: String { String(localized: "rulesets.rule.expression.insert.operator", defaultValue: "插入运算符") }
    static var rulesetsExpressionInsertValue: String { String(localized: "rulesets.rule.expression.insert.value", defaultValue: "插入值") }
    static var rulesetsExpressionRecent: String { String(localized: "rulesets.rule.expression.recent", defaultValue: "最近使用") }
    static var rulesetsExpressionClear: String { String(localized: "rulesets.rule.expression.clear", defaultValue: "清空表达式") }
    static var rulesetsOriginOperatorEquals: String { String(localized: "rulesets.origin.condition.operator.eq", defaultValue: "等于") }
    static var rulesetsOriginOperatorNotEquals: String { String(localized: "rulesets.origin.condition.operator.ne", defaultValue: "不等于") }
    static var rulesetsOriginOperatorInSet: String { String(localized: "rulesets.origin.condition.operator.in", defaultValue: "属于集合") }
    static var rulesetsOriginOperatorContains: String { String(localized: "rulesets.origin.condition.operator.contains", defaultValue: "包含") }
    static var rulesetsOriginOperatorStartsWith: String { String(localized: "rulesets.origin.condition.operator.startsWith", defaultValue: "开头是") }
    static var rulesetsOriginOperatorEndsWith: String { String(localized: "rulesets.origin.condition.operator.endsWith", defaultValue: "结尾是") }
    static var rulesetsOriginOperatorMatches: String { String(localized: "rulesets.origin.condition.operator.matches", defaultValue: "匹配正则") }
    static var rulesetsExpressionValidationOK: String { String(localized: "rulesets.rule.expression.validation.ok", defaultValue: "表达式语法看起来有效") }
    static var rulesetsExpressionValidationUnexpectedClosingParen: String { String(localized: "rulesets.rule.expression.validation.unexpectedClosingParen", defaultValue: "发现意外的右括号 ')'。") }
    static var rulesetsExpressionValidationUnclosedParen: String { String(localized: "rulesets.rule.expression.validation.unclosedParen", defaultValue: "检测到未闭合括号") }
    static var rulesetsExpressionValidationUnclosedQuote: String { String(localized: "rulesets.rule.expression.validation.unclosedQuote", defaultValue: "检测到未闭合引号") }
    static func rulesetsExpressionValidationTypo(_ wrong: String, _ correct: String) -> String {
        let format = String(localized: "rulesets.rule.expression.validation.typo", defaultValue: "可能存在拼写错误：'%1$@'，建议改为 '%2$@'")
        return String(format: format, locale: .current, wrong, correct)
    }
    static var rulesetsExprFieldHost: String { String(localized: "rulesets.rule.expression.field.host", defaultValue: "主机") }
    static var rulesetsExprFieldURI: String { String(localized: "rulesets.rule.expression.field.uri", defaultValue: "请求地址") }
    static var rulesetsExprFieldPath: String { String(localized: "rulesets.rule.expression.field.path", defaultValue: "路径") }
    static var rulesetsExprFieldMethod: String { String(localized: "rulesets.rule.expression.field.method", defaultValue: "方法") }
    static var rulesetsExprFieldCountry: String { String(localized: "rulesets.rule.expression.field.country", defaultValue: "国家/地区") }
    static var rulesetsExprFieldSourceIP: String { String(localized: "rulesets.rule.expression.field.sourceIp", defaultValue: "来源 IP") }
    static var rulesetsExprFieldQuery: String { String(localized: "rulesets.rule.expression.field.query", defaultValue: "查询参数") }
    static var rulesetsExprFieldUserAgent: String { String(localized: "rulesets.rule.expression.field.userAgent", defaultValue: "用户代理") }
    static var rulesetsExprValueExampleHost: String { String(localized: "rulesets.rule.expression.value.exampleHost", defaultValue: "\"example.com\"") }
    static var rulesetsExprValueAPIPath: String { String(localized: "rulesets.rule.expression.value.apiPath", defaultValue: "\"/api/\"") }
    static var rulesetsExprOperatorParentheses: String { String(localized: "rulesets.rule.expression.operator.parentheses", defaultValue: "( )") }
    static var rulesetsExprValueGET: String { String(localized: "rulesets.rule.expression.value.get", defaultValue: "GET") }
    static var rulesetsExprValuePOST: String { String(localized: "rulesets.rule.expression.value.post", defaultValue: "POST") }
    static var rulesetsExprValueUS: String { String(localized: "rulesets.rule.expression.value.us", defaultValue: "US") }
    static var rulesetsExprValueCN: String { String(localized: "rulesets.rule.expression.value.cn", defaultValue: "CN") }
    static var rulesetsExprValueIP: String { String(localized: "rulesets.rule.expression.value.ip", defaultValue: "IP地址") }
    static var rulesetsExprValueSet: String { String(localized: "rulesets.rule.expression.value.set", defaultValue: "集合值") }
    static var rulesetsExpressionRequired: String { String(localized: "rulesets.rule.expression.required", defaultValue: "表达式不能为空") }
    static var rulesetsExpressionHint: String { String(localized: "rulesets.rule.expression.hint", defaultValue: "请输入有效的 Cloudflare 规则表达式") }
    static var rulesetsEnabled: String { String(localized: "rulesets.rule.enabled", defaultValue: "启用") }
    static var rulesetsDisabled: String { String(localized: "rulesets.rule.disabled", defaultValue: "禁用") }
    static var rulesetsToggleHint: String { String(localized: "rulesets.rule.toggle.hint", defaultValue: "点击切换规则启用状态") }
    static var rulesetsSearchPrompt: String { String(localized: "rulesets.search.prompt", defaultValue: "搜索规则") }
    static var rulesetsCreateNameHint: String { String(localized: "rulesets.create.name.hint", defaultValue: "请使用清晰、易识别的规则集名称") }

    // MARK: Context-aware operator labels (dashboard-style)
    static var rulesetsOperatorContextIsEqualTo: String { String(localized: "rulesets.operator.context.isEqualTo", defaultValue: "等于") }
    static var rulesetsOperatorContextDoesNotEqual: String { String(localized: "rulesets.operator.context.doesNotEqual", defaultValue: "不等于") }
    static var rulesetsOperatorContextIsIn: String { String(localized: "rulesets.operator.context.isIn", defaultValue: "属于") }
    static var rulesetsOperatorContextContains: String { String(localized: "rulesets.operator.context.contains", defaultValue: "包含") }
    static var rulesetsOperatorContextStartsWith: String { String(localized: "rulesets.operator.context.startsWith", defaultValue: "开头是") }
    static var rulesetsOperatorContextEndsWith: String { String(localized: "rulesets.operator.context.endsWith", defaultValue: "结尾是") }
    static var rulesetsOperatorContextMatchesRegex: String { String(localized: "rulesets.operator.context.matchesRegex", defaultValue: "匹配正则") }

    // MARK: Regex syntax tips popover
    static var rulesetsRegexTipsTitle: String { String(localized: "rulesets.regexTips.title", defaultValue: "正则语法") }
    static var rulesetsRegexTipsDot: String { String(localized: "rulesets.regexTips.dot", defaultValue: ". - 任意字符") }
    static var rulesetsRegexTipsStar: String { String(localized: "rulesets.regexTips.star", defaultValue: "* - 零个或多个") }
    static var rulesetsRegexTipsPlus: String { String(localized: "rulesets.regexTips.plus", defaultValue: "+ - 一个或多个") }
    static var rulesetsRegexTipsQuestion: String { String(localized: "rulesets.regexTips.question", defaultValue: "? - 零个或一个") }
    static var rulesetsRegexTipsCaret: String { String(localized: "rulesets.regexTips.caret", defaultValue: "^ - 字符串开头") }
    static var rulesetsRegexTipsDollar: String { String(localized: "rulesets.regexTips.dollar", defaultValue: "$ - 字符串结尾") }
    static var rulesetsRegexTipsCharClass: String { String(localized: "rulesets.regexTips.charClass", defaultValue: "[abc] - 字符组") }
    static var rulesetsRegexTipsAlternation: String { String(localized: "rulesets.regexTips.alternation", defaultValue: "(a|b) - 或选") }
    static var rulesetsRegexTipsShorthand: String { String(localized: "rulesets.regexTips.shorthand", defaultValue: "\\d - 数字, \\w - 单词字符") }
    static var rulesetsOriginPhaseLimitMessage: String { String(localized: "rulesets.origin.phase.limit.message", defaultValue: "当前阶段已存在一个源站规则规则集。请在现有源站规则规则集内添加规则。") }

    static var shortcutMissingToken: String {
        String(localized: "shortcuts.missingToken", defaultValue: "未找到可用的 API Token，请先在 App 内登录账户")
    }

    static func shortcutPurgeSuccess(_ zoneId: String) -> String {
        let format = String(localized: "shortcuts.purge.success", defaultValue: "缓存清除成功：%@")
        return String(format: format, locale: .current, zoneId)
    }

    static var shortcutNoZones: String {
        String(localized: "shortcuts.zone.none", defaultValue: "当前账户没有 Zone")
    }

    static func shortcutZoneList(_ preview: String, _ count: Int) -> String {
        let format = String(localized: "shortcuts.zone.list", defaultValue: "Zone 列表：%@（共 %lld 个）")
        return String(format: format, locale: .current, preview, count)
    }

    static func shortcutCreateDNSRecordSuccess(_ name: String) -> String {
        let format = String(localized: "shortcuts.dns.create.success", defaultValue: "DNS 记录创建成功：%@")
        return String(format: format, locale: .current, name)
    }

    // MARK: - Rules Phase Titles
    static var rulesPhaseConfigSettings: String { String(localized: "rules.phase.configSettings", defaultValue: "配置规则") }
    static var rulesPhaseRequestTransform: String { String(localized: "rules.phase.requestTransform", defaultValue: "URL 改写规则") }
    static var rulesPhaseLateTransform: String { String(localized: "rules.phase.lateTransform", defaultValue: "请求头转换") }
    static var rulesPhaseResponseCompression: String { String(localized: "rules.phase.responseCompression", defaultValue: "压缩规则") }
    static var rulesPhaseOrigin: String { String(localized: "rules.phase.origin", defaultValue: "源站规则") }
    static var rulesPhaseRedirect: String { String(localized: "rules.phase.redirect", defaultValue: "重定向规则") }
    static var rulesPhaseFirewallCustom: String { String(localized: "rules.phase.firewallCustom", defaultValue: "自定义 WAF 规则") }
    static var rulesPhaseRateLimit: String { String(localized: "rules.phase.rateLimit", defaultValue: "速率限制规则") }
    static var rulesPhaseCacheSettings: String { String(localized: "rules.phase.cacheSettings", defaultValue: "缓存规则") }
    static var rulesPhaseCustomErrors: String { String(localized: "rules.phase.customErrors", defaultValue: "自定义错误响应") }
    static var rulesPhaseSnippets: String { String(localized: "rules.phase.snippets", defaultValue: "代码片段") }

    // MARK: - Rules Phase Hints
    static var rulesPhaseConfigSettingsHint: String { String(localized: "rules.phase.configSettings.hint", defaultValue: "调整 Zone 级别的请求配置") }
    static var rulesPhaseRequestTransformHint: String { String(localized: "rules.phase.requestTransform.hint", defaultValue: "重写请求 URL 路径和查询参数") }
    static var rulesPhaseLateTransformHint: String { String(localized: "rules.phase.lateTransform.hint", defaultValue: "修改发送到源站的请求头") }
    static var rulesPhaseResponseCompressionHint: String { String(localized: "rules.phase.responseCompression.hint", defaultValue: "配置响应压缩算法") }
    static var rulesPhaseOriginHint: String { String(localized: "rules.phase.origin.hint", defaultValue: "将流量路由到指定的源站主机和端口") }
    static var rulesPhaseRedirectHint: String { String(localized: "rules.phase.redirect.hint", defaultValue: "根据条件重定向请求") }
    static var rulesPhaseFirewallCustomHint: String { String(localized: "rules.phase.firewallCustom.hint", defaultValue: "自定义 WAF 规则，拦截或挑战请求") }
    static var rulesPhaseRateLimitHint: String { String(localized: "rules.phase.rateLimit.hint", defaultValue: "限制匹配请求的速率") }
    static var rulesPhaseCacheSettingsHint: String { String(localized: "rules.phase.cacheSettings.hint", defaultValue: "配置缓存行为和 TTL") }
    static var rulesPhaseCustomErrorsHint: String { String(localized: "rules.phase.customErrors.hint", defaultValue: "自定义错误页面响应") }
    static var rulesPhaseSnippetsHint: String { String(localized: "rules.phase.snippets.hint", defaultValue: "在请求流程中执行代码片段") }

    // MARK: - Rules Category Titles
    static var rulesCategorySecurity: String { String(localized: "rules.category.security", defaultValue: "安全") }
    static var rulesCategoryTraffic: String { String(localized: "rules.category.traffic", defaultValue: "流量") }
    static var rulesCategoryTransform: String { String(localized: "rules.category.transform", defaultValue: "转换") }
    static var rulesCategorySettings: String { String(localized: "rules.category.settings", defaultValue: "设置") }
    static var rulesCategoryCache: String { String(localized: "rules.category.cache", defaultValue: "缓存") }
    static var rulesCategoryAdvanced: String { String(localized: "rules.category.advanced", defaultValue: "高级") }

    // MARK: - Firewall / WAF

    static var zoneFirewallTitle: String { String(localized: "zone.management.firewall", defaultValue: "防火墙") }
    static var zoneFirewallDesc: String { String(localized: "zone.management.firewall.desc", defaultValue: "自定义 WAF 规则管理") }

    // MARK: - Rules Center

    static var zoneRulesTitle: String { String(localized: "zone.management.rules", defaultValue: "规则中心") }
    static var zoneRulesDesc: String { String(localized: "zone.management.rules.desc", defaultValue: "WAF、流量、转换、缓存等所有规则") }
    static var rulesLegacySection: String { String(localized: "rules.legacy.section", defaultValue: "旧版") }
    static var rulesLegacyPageRulesHint: String { String(localized: "rules.legacy.pagerules.hint", defaultValue: "Page Rules 即将停用，建议迁移至新规则") }

    static var close: String { String(localized: "common.close", defaultValue: "关闭") }
    static var done: String { String(localized: "common.done", defaultValue: "完成") }
    
    // MARK: - Localization Fixes
    static var zoneExampleDomain: String { String(localized: "zone.exampleDomain", defaultValue: "请输入域名") }
    static var aboutRowTitle: String { String(localized: "about.row.title", defaultValue: "关于 SteveCFDNS") }
    static var aboutRowSubtitle: String { String(localized: "about.row.subtitle", defaultValue: "功能说明与隐私信息") }
    static var separatorDot: String { String(localized: "common.separator.dot", defaultValue: "·") }
    static var nonePlaceholder: String { String(localized: "common.none.placeholder", defaultValue: "–") }
    static var commonOn: String { String(localized: "common.on", defaultValue: "开") }
    static var commonOff: String { String(localized: "common.off", defaultValue: "关") }
    static var zonePlanFree: String { String(localized: "zone.plan.free", defaultValue: "免费版") }

    static var zoneStatusActive: String { String(localized: "zone.status.active", defaultValue: "已启用") }
    static var zoneStatusPending: String { String(localized: "zone.status.pending", defaultValue: "待处理") }
    static var zoneStatusInitializing: String { String(localized: "zone.status.initializing", defaultValue: "初始化中") }
    static var zoneStatusMoved: String { String(localized: "zone.status.moved", defaultValue: "已迁移") }
    static var zoneStatusDeleted: String { String(localized: "zone.status.deleted", defaultValue: "已删除") }
    static var zoneStatusDeactivated: String { String(localized: "zone.status.deactivated", defaultValue: "已停用") }

    // MARK: - Content Type Labels
    static var contentTypeTextHTML: String { String(localized: "contentType.textHtml", defaultValue: "HTML") }
    static var contentTypeTextPlain: String { String(localized: "contentType.textPlain", defaultValue: "纯文本") }
    static var contentTypeApplicationJSON: String { String(localized: "contentType.applicationJson", defaultValue: "JSON") }
    static var contentTypeTextXML: String { String(localized: "contentType.textXml", defaultValue: "XML") }

    // MARK: - Security Level Labels
    static var securityLevelOff: String { String(localized: "securityLevel.off", defaultValue: "Off") }
    static var securityLevelEssentiallyOff: String { String(localized: "securityLevel.essentiallyOff", defaultValue: "Essentially Off") }
    static var securityLevelUnderAttack: String { String(localized: "securityLevel.underAttack", defaultValue: "I'm Under Attack") }

    // MARK: - SSL Mode Labels
    static var sslModeOff: String { String(localized: "sslMode.off", defaultValue: "Off") }
    static var sslModeFlexible: String { String(localized: "sslMode.flexible", defaultValue: "Flexible") }
    static var sslModeFull: String { String(localized: "sslMode.full", defaultValue: "Full") }
    static var sslModeStrict: String { String(localized: "sslMode.strict", defaultValue: "Strict") }
    static var sslModeOriginPull: String { String(localized: "sslMode.originPull", defaultValue: "Origin Pull") }

    // MARK: - Polish Mode Labels
    static var polishModeOff: String { String(localized: "polishMode.off", defaultValue: "Off") }
    static var polishModeLossless: String { String(localized: "polishMode.lossless", defaultValue: "Lossless") }
    static var polishModeLossy: String { String(localized: "polishMode.lossy", defaultValue: "Lossy") }
    static var polishModeWebP: String { String(localized: "polishMode.webp", defaultValue: "WebP") }

    // MARK: - TLS Version Labels
    static var tlsVersion10: String { String(localized: "tlsVersion.1.0", defaultValue: "TLS 1.0") }
    static var tlsVersion11: String { String(localized: "tlsVersion.1.1", defaultValue: "TLS 1.1") }
    static var tlsVersion12: String { String(localized: "tlsVersion.1.2", defaultValue: "TLS 1.2") }
    static var tlsVersion13: String { String(localized: "tlsVersion.1.3", defaultValue: "TLS 1.3") }

    // MARK: - Auth & Keychain
    static var authDefaultAccountLabel: String { String(localized: "auth.account.defaultLabel", defaultValue: "默认账户") }
    static var authDebugDefaultLabel: String { String(localized: "auth.debug.defaultLabel", defaultValue: "测试 API") }
    static func keychainSaveFailed(_ status: Int32) -> String {
        let format = String(localized: "keychain.error.saveFailed", defaultValue: "Keychain 保存失败 (status: %lld)")
        return String(format: format, locale: .current, Int64(status))
    }
    static func keychainDeleteFailed(_ status: Int32) -> String {
        let format = String(localized: "keychain.error.deleteFailed", defaultValue: "Keychain 删除失败 (status: %lld)")
        return String(format: format, locale: .current, Int64(status))
    }

    // MARK: - API Errors
    static var apiErrorUnauthorized: String { String(localized: "api.error.unauthorized", defaultValue: "API Token 无效或已过期，请重新登录") }
    static func apiErrorForbiddenDetail(_ detail: String) -> String {
        let format = String(localized: "api.error.forbidden.detail", defaultValue: "访问被拒绝: %@")
        return String(format: format, locale: .current, detail)
    }
    static var apiErrorForbidden: String { String(localized: "api.error.forbidden", defaultValue: "权限不足，请检查 API Token 的权限设置") }
    static var apiErrorNotFound: String { String(localized: "api.error.notFound", defaultValue: "请求的资源不存在") }
    static func apiErrorRateLimited(_ seconds: Int) -> String {
        let format = String(localized: "api.error.rateLimited", defaultValue: "请求过于频繁，请在 %lld 秒后重试")
        return String(format: format, locale: .current, Int64(seconds))
    }
    static func apiErrorServer(_ code: Int) -> String {
        let format = String(localized: "api.error.server", defaultValue: "服务器错误 (%lld)")
        return String(format: format, locale: .current, Int64(code))
    }
    static var apiErrorInvalidResponse: String { String(localized: "api.error.invalidResponse", defaultValue: "服务器返回了无效的响应") }
    static func apiErrorDecodingFailed(_ detail: String) -> String {
        let format = String(localized: "api.error.decodingFailed", defaultValue: "数据解析失败: %@")
        return String(format: format, locale: .current, detail)
    }
    static func apiErrorNetwork(_ detail: String) -> String {
        let format = String(localized: "api.error.network", defaultValue: "网络连接失败: %@")
        return String(format: format, locale: .current, detail)
    }
    static var apiErrorInvalidURL: String { String(localized: "api.error.invalidURL", defaultValue: "无效的请求 URL") }
    static var apiErrorNoToken: String { String(localized: "api.error.noToken", defaultValue: "未设置 API Token，请先登录") }
    static func apiErrorMissingConfiguration(_ key: String) -> String {
        let format = String(localized: "api.error.missingConfiguration", defaultValue: "缺少配置项: %@")
        return String(format: format, locale: .current, key)
    }

    // MARK: - Additional Page Rule Actions & SSL Descriptions
    static var actionDisableSecurity: String { String(localized: "pagerules.action.disableSecurity", defaultValue: "禁用安全") }
    static var actionAlwaysOnline: String { String(localized: "pagerules.action.alwaysOnline", defaultValue: "始终在线") }
    static var actionMinify: String { String(localized: "pagerules.action.minify", defaultValue: "代码压缩") }

    static var sslModeOffDescription: String { String(localized: "sslMode.off.description", defaultValue: "不加密回源，不推荐用于生产。") }
    static var sslModeFlexibleDescription: String { String(localized: "sslMode.flexible.description", defaultValue: "客户端到 Cloudflare 加密，Cloudflare 到源站不加密。") }
    static var sslModeFullDescription: String { String(localized: "sslMode.full.description", defaultValue: "全链路加密，但不验证源站证书有效性。") }
    static var sslModeStrictDescription: String { String(localized: "sslMode.strict.description", defaultValue: "全链路加密并验证源站证书。推荐。") }

    // MARK: - Repository & Subdomain Messages
    static var phaseRulesPreGatedPermissionDenied: String {
        String(localized: "rules.phase.permission.pregated", defaultValue: "权限检查显示该 phase 当前无访问权限，请先更新 Token 权限后重试。")
    }
    static func phaseRulesReadPermissionDenied(_ phase: String) -> String {
        let format = String(localized: "rules.phase.permission.denied", defaultValue: "权限不足：当前 Token 无法读取 %@ phase，请在权限检查中补充对应 Rules 权限。")
        return String(format: format, locale: .current, phase)
    }
    static var workersPermissionDeniedError: String {
        String(localized: "workers.permission.denied", defaultValue: "当前 Token 无权限查看 Workers，请在 Cloudflare API Token 中开启 Workers Scripts 读取权限")
    }
    static var zoneLifecycleUnavailableError: String {
        String(localized: "zone.lifecycle.unavailable", defaultValue: "无法获取域名到期信息")
    }

    static var rulesSubdomainLoading: String { String(localized: "rules.subdomain.loading", defaultValue: "加载子域名中") }
    static var rulesSubdomainEmpty: String { String(localized: "rules.subdomain.empty", defaultValue: "暂无可选子域名") }
    static var rulesSubdomainPlaceholder: String { String(localized: "rules.subdomain.placeholder", defaultValue: "请选择") }
    static var rulesSubdomainPrompt: String { String(localized: "rules.subdomain.prompt", defaultValue: "请选择子域名") }
    static var rulesSubdomainAccessibilityLabel: String { String(localized: "rules.subdomain.a11y", defaultValue: "子域名") }
    static var rulesSubdomainMissingContext: String { String(localized: "rules.subdomain.missingContext", defaultValue: "缺少 Zone 上下文，无法加载子域名") }

    // MARK: - Token Permission Probe Details
    static var permissionVerifyActive: String { String(localized: "permission.detail.verify.active", defaultValue: "Token 状态为 active。") }
    static func permissionVerifyStatus(_ status: String) -> String {
        let format = String(localized: "permission.detail.verify.status", defaultValue: "Token 状态为 %@。")
        return String(format: format, locale: .current, status)
    }
    static var permissionVerifyFailed: String { String(localized: "permission.detail.verify.failed", defaultValue: "无法验证 Token。") }
    static var permissionTokenDetailsMissingID: String {
        String(localized: "permission.detail.tokenDetails.missingID", defaultValue: "未获取到 Token ID，写权限项将标记为未校验。")
    }
    static var permissionTokenDetailsLoaded: String {
        String(localized: "permission.detail.tokenDetails.loaded", defaultValue: "已读取 Token 明细，可对写权限执行静态强校验。")
    }
    static var permissionTokenDetailsMissingGroups: String {
        String(localized: "permission.detail.tokenDetails.missingGroups", defaultValue: "Token 明细未返回可用的 permission groups（通常需补充 API Tokens Write），写权限将标记为未校验。")
    }
    static var permissionTokenDetailsFailed: String {
        String(localized: "permission.detail.tokenDetails.failed", defaultValue: "无法读取 Token 明细。")
    }
    static var permissionTokenDetailsUnreadable: String {
        String(localized: "permission.detail.tokenDetails.unreadable", defaultValue: "当前 Token 无法读取明细（通常需补充 API Tokens Read/Write），写权限将标记为未校验。")
    }
    static func permissionZonesReadCount(_ count: Int) -> String {
        let format = String(localized: "permission.detail.zones.count", defaultValue: "可读取 Zone 列表（共 %lld 个）。")
        return String(format: format, locale: .current, Int64(count))
    }
    static var permissionZonesReadFailed: String {
        String(localized: "permission.detail.zones.failed", defaultValue: "无法读取 Zone 列表。")
    }
    static func permissionAccountsReadCount(_ count: Int) -> String {
        let format = String(localized: "permission.detail.accounts.count", defaultValue: "可读取 Account 列表（共 %lld 个）。")
        return String(format: format, locale: .current, Int64(count))
    }
    static var permissionAccountsReadFailed: String {
        String(localized: "permission.detail.accounts.failed", defaultValue: "无法读取 Account 列表。")
    }
    static var permissionProbeMissingContext: String {
        String(localized: "permission.detail.probe.missingContext", defaultValue: "缺少运行态上下文（Zone/Account），未执行探测。")
    }
    static var permissionNoExtraRequired: String {
        String(localized: "permission.detail.noExtraRequired", defaultValue: "该能力无额外权限要求。")
    }
    static var permissionTokenDetailsForbiddenUnverified: String {
        String(localized: "permission.detail.tokenDetails.forbiddenUnverified", defaultValue: "未读取到 Token 明细（缺少 API Tokens Read/Write），该权限项未强校验。")
    }
    static var permissionTokenDetailsUnavailableUnverified: String {
        String(localized: "permission.detail.tokenDetails.unavailableUnverified", defaultValue: "Token 明细不可用，该权限项未强校验。")
    }
    static var permissionTokenDetailsGranted: String {
        String(localized: "permission.detail.tokenDetails.granted", defaultValue: "Token 明细显示已包含该能力所需权限。")
    }
    static var permissionTokenDetailsDenied: String {
        String(localized: "permission.detail.tokenDetails.denied", defaultValue: "Token 明细中未发现该能力所需权限。")
    }
    static var permissionProbeSucceeded: String {
        String(localized: "permission.detail.probe.succeeded", defaultValue: "探测接口返回成功。")
    }
    static var permissionProbeFailed: String {
        String(localized: "permission.detail.probe.failed", defaultValue: "探测接口失败。")
    }
    static var permissionProbeUnauthorized: String {
        String(localized: "permission.detail.probe.unauthorized", defaultValue: "探测接口返回 401，Token 无效或已过期。")
    }
    static var permissionProbeNotFound: String {
        String(localized: "permission.detail.probe.notFound", defaultValue: "探测接口返回 404，当前资源或能力不可用。")
    }
    static func permissionProbeUnsupportedStatus(_ code: Int) -> String {
        let format = String(localized: "permission.detail.probe.unsupportedStatus", defaultValue: "探测接口返回 %lld，当前套餐或 phase 可能不支持。")
        return String(format: format, locale: .current, Int64(code))
    }
    static var permissionEndpointUnauthorized: String {
        String(localized: "permission.detail.endpoint.unauthorized", defaultValue: "接口返回 401，Token 无效或已过期。")
    }
    static var permissionProbeForbiddenPlanLimited: String {
        String(localized: "permission.detail.probe.forbiddenPlanLimited", defaultValue: "探测接口返回 403，判定为套餐/产品限制（非 Token 权限缺失）。")
    }
    static var permissionProbeForbiddenMissingPermission: String {
        String(localized: "permission.detail.probe.forbiddenMissingPermission", defaultValue: "探测接口返回 403，判定为缺少对应权限。")
    }
    static var permissionProbeForbiddenPhaseSkipped: String {
        String(localized: "permission.detail.probe.forbiddenPhaseSkipped", defaultValue: "探测接口返回 403，可能是套餐/产品限制或权限不足（已避免误报，标记为跳过）。")
    }
    static var permissionProbeForbiddenUnknown: String {
        String(localized: "permission.detail.probe.forbiddenUnknown", defaultValue: "探测接口返回 403，可能是缺权限，也可能是套餐/产品限制，请结合 Cloudflare 面板确认。")
    }
    static var permissionEndpointForbiddenPlanLimited: String {
        String(localized: "permission.detail.endpoint.forbiddenPlanLimited", defaultValue: "接口返回 403，判定为套餐/产品限制（非 Token 权限缺失）。")
    }
    static var permissionEndpointForbiddenMissingPermission: String {
        String(localized: "permission.detail.endpoint.forbiddenMissingPermission", defaultValue: "接口返回 403，判定为缺少该能力权限。")
    }
    static var permissionEndpointForbiddenUnknown: String {
        String(localized: "permission.detail.endpoint.forbiddenUnknown", defaultValue: "接口返回 403，可能是缺权限，也可能是套餐/产品限制，请结合 Cloudflare 面板确认。")
    }
}

nonisolated extension L10n {
    enum About {
        static var title: String { String(localized: "about.title", defaultValue: "关于") }
        static var subtitle: String { String(localized: "about.subtitle", defaultValue: "Cloudflare 管理工具") }

        static func version(_ version: String, _ build: String) -> String {
            let format = String(localized: "about.version", defaultValue: "版本 %@ (%@)")
            return String(format: format, locale: .current, version, build)
        }

        static var capabilities: String { String(localized: "about.capabilities", defaultValue: "应用说明") }
        static var capabilityDNS: String { String(localized: "about.capability.dns", defaultValue: "DNS 记录管理") }
        static var capabilityDNSSubtitle: String { String(localized: "about.capability.dns.subtitle", defaultValue: "A/AAAA/CNAME/TXT") }
        static var capabilityDNSDetail: String { String(localized: "about.capability.dns.detail", defaultValue: "快速查看与编辑常见 DNS 记录类型，支持搜索、筛选和批量导入，适合日常运维和应急排障。") }
        static var capabilityDNSHighlight1: String { String(localized: "about.capability.dns.highlight1", defaultValue: "按 Zone 快速筛选并编辑记录") }
        static var capabilityDNSHighlight2: String { String(localized: "about.capability.dns.highlight2", defaultValue: "支持导入并快速回滚") }
        static var capabilitySSL: String { String(localized: "about.capability.ssl", defaultValue: "SSL/TLS 设置") }
        static var capabilitySSLSubtitle: String { String(localized: "about.capability.ssl.subtitle", defaultValue: "证书与模式") }
        static var capabilitySSLDetail: String { String(localized: "about.capability.ssl.detail", defaultValue: "统一管理 SSL/TLS 模式与证书相关配置，减少控制台来回切换，提高配置一致性。") }
        static var capabilitySSLHighlight1: String { String(localized: "about.capability.ssl.highlight1", defaultValue: "统一查看证书与模式状态") }
        static var capabilitySSLHighlight2: String { String(localized: "about.capability.ssl.highlight2", defaultValue: "降低错误配置概率") }
        static var capabilityRules: String { String(localized: "about.capability.rules", defaultValue: "Rulesets 与 Phase Rules") }
        static var capabilityRulesSubtitle: String { String(localized: "about.capability.rules.subtitle", defaultValue: "表达式策略") }
        static var capabilityRulesDetail: String { String(localized: "about.capability.rules.detail", defaultValue: "在可视化编辑与表达式编辑之间自由切换，覆盖多个 phase 的规则读取、创建与更新。") }
        static var capabilityRulesHighlight1: String { String(localized: "about.capability.rules.highlight1", defaultValue: "可视化与表达式编辑双模式") }
        static var capabilityRulesHighlight2: String { String(localized: "about.capability.rules.highlight2", defaultValue: "支持多 phase 规则管理") }
        static var capabilityWorkers: String { String(localized: "about.capability.workers", defaultValue: "Workers 与 Snippets") }
        static var capabilityWorkersSubtitle: String { String(localized: "about.capability.workers.subtitle", defaultValue: "边缘函数") }
        static var capabilityWorkersDetail: String { String(localized: "about.capability.workers.detail", defaultValue: "快速查看 Workers 与 Snippets 相关信息，辅助定位边缘逻辑的发布与调试问题。") }
        static var capabilityWorkersHighlight1: String { String(localized: "about.capability.workers.highlight1", defaultValue: "聚焦边缘逻辑排障") }
        static var capabilityWorkersHighlight2: String { String(localized: "about.capability.workers.highlight2", defaultValue: "提升发布回归定位效率") }
        static var capabilityAnalytics: String { String(localized: "about.capability.analytics", defaultValue: "流量分析与运行日志") }
        static var capabilityAnalyticsSubtitle: String { String(localized: "about.capability.analytics.subtitle", defaultValue: "趋势洞察") }
        static var capabilityAnalyticsDetail: String { String(localized: "about.capability.analytics.detail", defaultValue: "提供近期流量趋势与应用日志上下文，便于将配置变更与指标波动进行关联分析。") }
        static var capabilityAnalyticsHighlight1: String { String(localized: "about.capability.analytics.highlight1", defaultValue: "快速查看关键趋势") }
        static var capabilityAnalyticsHighlight2: String { String(localized: "about.capability.analytics.highlight2", defaultValue: "关联日志定位问题") }
        static var capabilityPermission: String { String(localized: "about.capability.permission", defaultValue: "Token 权限检查与模板复制") }
        static var capabilityPermissionSubtitle: String { String(localized: "about.capability.permission.subtitle", defaultValue: "快速修复") }
        static var capabilityPermissionDetail: String { String(localized: "about.capability.permission.detail", defaultValue: "自动识别缺失权限，生成可复制的人类可读清单与机器参数模板，缩短 Token 配置修复时间。") }
        static var capabilityPermissionHighlight1: String { String(localized: "about.capability.permission.highlight1", defaultValue: "自动识别缺失权限") }
        static var capabilityPermissionHighlight2: String { String(localized: "about.capability.permission.highlight2", defaultValue: "一键复制修复模板") }

        static var openDocs: String { String(localized: "about.action.openDocs", defaultValue: "查看官方文档") }
        static var openDashboard: String { String(localized: "about.action.openDashboard", defaultValue: "打开 Cloudflare 控制台") }
        static var detailOverview: String { String(localized: "about.detail.overview", defaultValue: "功能说明") }
        static var detailHighlights: String { String(localized: "about.detail.highlights", defaultValue: "你可以做什么") }
        static var detailActions: String { String(localized: "about.detail.actions", defaultValue: "相关入口") }

        static var connect: String { String(localized: "about.section.connect", defaultValue: "联系与支持") }
        static var specialThanks: String { String(localized: "about.section.specialThanks", defaultValue: "特别感谢") }
        static var legal: String { String(localized: "about.section.legal", defaultValue: "法律与隐私") }
        static var privacyPolicy: String { String(localized: "about.legal.privacyPolicy", defaultValue: "隐私政策") }
        static var dataPolicy: String { String(localized: "about.legal.dataPolicy", defaultValue: "Token 使用 Keychain 本地存储；账户列表与权限检测快照仅保存在本机。") }

        static var followTwitter: String { String(localized: "about.connect.followTwitter", defaultValue: "关注 Twitter") }
        static var getUpdates: String { String(localized: "about.connect.getUpdates", defaultValue: "获取最新动态") }
        static var joinTelegram: String { String(localized: "about.connect.joinTelegram", defaultValue: "加入 Telegram") }
        static var chatCommunity: String { String(localized: "about.connect.chatCommunity", defaultValue: "加入社区讨论") }
        static var feedback: String { String(localized: "about.connect.feedback", defaultValue: "意见反馈") }
        static var sendEmail: String { String(localized: "about.connect.sendEmail", defaultValue: "通过邮件联系开发者") }

        static var cloudflareAPIDesc: String { String(localized: "about.thanks.cloudflareAPI", defaultValue: "DNS、Rulesets、Workers、Analytics 数据来源") }
        static var swiftuiDesc: String { String(localized: "about.thanks.swiftui", defaultValue: "构建现代 iOS 原生界面与交互") }
        static var keychainDesc: String { String(localized: "about.thanks.keychain", defaultValue: "本地安全存储 Token") }

        static var madeBy: String { String(localized: "about.footer.madeBy", defaultValue: "由 Steve 用心打造") }
        static var tapToShowLove: String { String(localized: "about.footer.tapToShowLove", defaultValue: "点一下，送出一点爱") }
    }
}
