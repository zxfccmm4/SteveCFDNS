import Foundation

enum L10n {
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

    static var mainTabSettings: String {
        String(localized: "main.tab.settings", defaultValue: "设置")
    }

    static var settingsTitle: String {
        String(localized: "settings.title", defaultValue: "设置")
    }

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
        String(localized: "settings.section.accountInfo", defaultValue: "账户信息")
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

    static var settingsTokenInfo: String {
        String(localized: "settings.section.tokenInfo", defaultValue: "Token 信息")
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

    static var permissionCheckDescription: String {
        String(localized: "permission.check.description", defaultValue: "自动检测当前 Token 的关键能力权限")
    }

    static func permissionCheckLastRun(_ dateText: String) -> String {
        let format = String(localized: "permission.check.lastRun", defaultValue: "上次检测: %@")
        return String(format: format, locale: .current, dateText)
    }

    static var permissionCheckFooter: String {
        String(localized: "permission.check.footer", defaultValue: "将检测 Zone、Account、DNS、SSL、防火墙、Workers、Analytics 等读取能力")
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

    static var retry: String { String(localized: "common.retry", defaultValue: "重试") }
    static var add: String { String(localized: "common.add", defaultValue: "添加") }
    static var delete: String { String(localized: "common.delete", defaultValue: "删除") }
    static var edit: String { String(localized: "common.edit", defaultValue: "编辑") }
    static var save: String { String(localized: "common.save", defaultValue: "保存") }
    static var more: String { String(localized: "common.more", defaultValue: "更多") }
    static var loadFailed: String { String(localized: "common.loadFailed", defaultValue: "加载失败") }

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

    static var zoneSearchPrompt: String { String(localized: "zone.search.prompt", defaultValue: "搜索域名") }
    static var zoneEmpty: String { String(localized: "zone.empty", defaultValue: "暂无域名") }
    static var zoneNoMatch: String { String(localized: "zone.noMatch", defaultValue: "未找到匹配域名") }
    static var zoneEmptyHintAdd: String { String(localized: "zone.empty.hint.add", defaultValue: "点击右上角 + 添加域名") }
    static var zoneEmptyHintSearch: String { String(localized: "zone.empty.hint.search", defaultValue: "尝试不同的搜索关键词") }
    static var zoneSectionDomain: String { String(localized: "zone.section.domain", defaultValue: "域名") }
    static var zoneSectionAccount: String { String(localized: "zone.section.account", defaultValue: "账户") }
    static var zonePickAccount: String { String(localized: "zone.pickAccount", defaultValue: "选择账户") }
    static var zoneAddTitle: String { String(localized: "zone.add.title", defaultValue: "添加域名") }
    static var zoneAddFailed: String { String(localized: "zone.add.failed", defaultValue: "添加失败") }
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
    static var zoneCreatedAt: String { String(localized: "zone.detail.createdAt", defaultValue: "创建时间") }
    static var zoneUpdatedAt: String { String(localized: "zone.detail.updatedAt", defaultValue: "修改时间") }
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
    static var zonePageRulesDesc: String { String(localized: "zone.management.pagerules.desc", defaultValue: "URL 匹配与转发规则") }
    static var zoneFirewallTitle: String { String(localized: "zone.management.firewall", defaultValue: "防火墙规则") }
    static var zoneFirewallDesc: String { String(localized: "zone.management.firewall.desc", defaultValue: "查看安全防护规则") }
    static var zoneWorkersDesc: String { String(localized: "zone.management.workers.desc", defaultValue: "查看账户下的 Worker 脚本") }
    static var zoneRulesetsTitle: String { String(localized: "zone.management.rulesets", defaultValue: "Rulesets") }
    static var zoneRulesetsDesc: String { String(localized: "zone.management.rulesets.desc", defaultValue: "管理规则集与规则表达式") }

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
    static var dnsEditRecord: String { String(localized: "dns.editRecord", defaultValue: "编辑记录") }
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

    static var analyticsTitle: String { String(localized: "analytics.title", defaultValue: "Analytics") }
    static var analyticsSectionRange: String { String(localized: "analytics.section.range", defaultValue: "时间范围") }
    static var analyticsEmpty: String { String(localized: "analytics.empty", defaultValue: "暂无统计数据") }
    static var analyticsTryAnotherRange: String { String(localized: "analytics.empty.hint", defaultValue: "切换时间范围后重试") }
    static var analyticsRange1d: String { String(localized: "analytics.range.1d", defaultValue: "1 天") }
    static var analyticsRange7d: String { String(localized: "analytics.range.7d", defaultValue: "7 天") }
    static var analyticsRange30d: String { String(localized: "analytics.range.30d", defaultValue: "30 天") }
    static var analyticsMetricRequests: String { String(localized: "analytics.metric.requests", defaultValue: "请求") }
    static var analyticsMetricPageViews: String { String(localized: "analytics.metric.pageviews", defaultValue: "浏览") }
    static var analyticsMetricVisitors: String { String(localized: "analytics.metric.visitors", defaultValue: "访客") }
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

    static var firewallTitle: String { String(localized: "firewall.title", defaultValue: "防火墙规则") }
    static var firewallNoDescription: String { String(localized: "firewall.noDescription", defaultValue: "无描述") }
    static func firewallPriority(_ value: Int) -> String {
        let format = String(localized: "firewall.priority", defaultValue: "优先级: %lld")
        return String(format: format, locale: .current, value)
    }
    static var firewallPaused: String { String(localized: "firewall.paused", defaultValue: "已暂停") }
    static var firewallRunning: String { String(localized: "firewall.running", defaultValue: "运行中") }
    static var firewallEmpty: String { String(localized: "firewall.empty", defaultValue: "暂无防火墙规则") }
    static var firewallEmptyHint: String { String(localized: "firewall.empty.hint", defaultValue: "当前 Zone 没有配置防火墙规则") }
    static func firewallA11y(_ desc: String, _ action: String, _ status: String) -> String {
        let format = String(localized: "firewall.a11y", defaultValue: "%@, 动作: %@, %@")
        return String(format: format, locale: .current, desc, action, status)
    }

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
    static var pageRulesEmpty: String { String(localized: "pagerules.empty", defaultValue: "暂无 Page Rules") }
    static var pageRulesEmptyHint: String { String(localized: "pagerules.empty.hint", defaultValue: "点击右上角添加规则") }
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

    static var rulesetsTitle: String { String(localized: "rulesets.title", defaultValue: "Rulesets") }
    static var rulesetsEmpty: String { String(localized: "rulesets.empty", defaultValue: "暂无 Ruleset") }
    static var rulesetsEmptyHint: String { String(localized: "rulesets.empty.hint", defaultValue: "点击右上角添加规则集") }
    static func rulesetsRuleCount(_ count: Int) -> String {
        let format = String(localized: "rulesets.ruleCount", defaultValue: "规则数: %lld")
        return String(format: format, locale: .current, count)
    }
    static var rulesetsCreateTitle: String { String(localized: "rulesets.create.title", defaultValue: "创建 Ruleset") }
    static var rulesetsCreateSectionBasic: String { String(localized: "rulesets.create.section.basic", defaultValue: "基本信息") }
    static var rulesetsName: String { String(localized: "rulesets.name", defaultValue: "名称") }
    static var rulesetsDescription: String { String(localized: "rulesets.description", defaultValue: "描述") }
    static var rulesetsDescriptionPlaceholder: String { String(localized: "rulesets.description.placeholder", defaultValue: "可选描述") }
    static var rulesetsKind: String { String(localized: "rulesets.kind", defaultValue: "类型") }
    static var rulesetsPhase: String { String(localized: "rulesets.phase", defaultValue: "阶段") }
    static var rulesetsInfoSection: String { String(localized: "rulesets.section.info", defaultValue: "规则集信息") }
    static var rulesetsRulesSection: String { String(localized: "rulesets.section.rules", defaultValue: "规则") }
    static var rulesetsRulesEmpty: String { String(localized: "rulesets.rules.empty", defaultValue: "暂无规则") }
    static var rulesetsRulesEmptyHint: String { String(localized: "rulesets.rules.empty.hint", defaultValue: "点击右上角添加规则") }
    static var rulesetsRuleCreateTitle: String { String(localized: "rulesets.rule.create.title", defaultValue: "添加规则") }
    static var rulesetsRuleEditTitle: String { String(localized: "rulesets.rule.edit.title", defaultValue: "编辑规则") }
    static var rulesetsRuleSection: String { String(localized: "rulesets.rule.section", defaultValue: "规则配置") }
    static var rulesetsAction: String { String(localized: "rulesets.rule.action", defaultValue: "动作") }
    static var rulesetsExpression: String { String(localized: "rulesets.rule.expression", defaultValue: "表达式") }
    static var rulesetsExpressionPlaceholder: String { String(localized: "rulesets.rule.expression.placeholder", defaultValue: "例如: (http.request.uri.path contains \"/admin\")") }
    static var rulesetsEnabled: String { String(localized: "rulesets.rule.enabled", defaultValue: "启用") }
    static var rulesetsDisabled: String { String(localized: "rulesets.rule.disabled", defaultValue: "禁用") }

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
}
