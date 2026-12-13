# immortalwrt-mt798x-firmware

用 GitHub Actions 编译 mt798x 设备的 [ImmortalWrt](https://github.com/chasey-dev/immortalwrt-mt798x-rebase) 固件

## 特性

- [oxidns](https://github.com/svenshi/oxidns) / [luci-app-oxidns](https://github.com/svenshi/luci-app-oxidns) —— Rust DNS 引擎 + WebUI
- [nikki-rs](https://github.com/CHKayanami/OpenWrt-nikki-rs) —— Rust 代理内核（clash-rs），自带 WebUI
- [ddns-scripts](https://openwrt.org/docs/guide-user/services/ddns/client) —— DDNS
- [MediaTek HNAT](https://github.com/chasey-dev/immortalwrt-mt798x-rebase/tree/25.12/package/mtk/applications/hnat-detect) —— 硬件加速
- [turboacc-mtk](https://github.com/chasey-dev/immortalwrt-mt798x-rebase/tree/25.12/package/mtk/applications/luci-app-turboacc-mtk) —— 加速面板，含 BBR、FullCone NAT

## 后台

`http://192.168.1.1`，用户名 `root`，无密码。

## 怎么出包

- **手动**：Actions → `Build firmware` → Run workflow，`target` 填目录名（默认 `rax3000m`）
- **自动**：`Check Upstream` 每周五 18:00 检查，只有上游固件有新提交、或依赖包发了新版本时才构建

固件在 Releases 下载，tag 形如 `2026.12.13-1200-rax3000m`。

## 怎么改

| 想改什么 | 动这里 |
| :--- | :--- |
| 加减软件包、内核选项 | `rax3000m/config` |
| 换上游源码或分支 | `rax3000m/target.env` |
| 加 feed | `common/feeds.extra`（通用）或 `rax3000m/feeds.extra`（设备专属） |
| 加预编译包 | `common/packages/<名字>/Makefile` |
| 拉单包仓库 | `common/apps.env` |
| 改默认值、跑自定义命令 | `common/customize.sh` 或 `rax3000m/customize.sh`（工作目录是 `openwrt/`） |
| 固定某个依赖的版本 | `feeds.extra` 写 `^<tag>`，`apps.env` 写 `@<tag>` |
| 加设备 | 新建一个与 `rax3000m/` 并列的目录，放 `target.env` + `config` |

改完不会自动构建，手动跑一次即可。

## 目录

```
common/            通用：feeds、apps、预编译包、自定义钩子
rax3000m/          本设备：target.env、config
scripts/           构建步骤，一个脚本一件事，可单独本地运行
.github/workflows/ build.yml（编译发布）、check-upstream.yml（每周判定）
```

## 构建流程

`build.yml` 依次执行：准备环境 → 拉上游源码 → 装 feed → 装本地包（预编译包自动跟上游最新版）→ 应用配置 → 编译 → 整理产物 → 写 release。具体步骤都在 `scripts/` 里。

判定要不要构建：比对上一次 release 正文里的 `upstream-sha`（固件提交）和 `versions-sha`（依赖版本）。两项都没变就跳过；依赖版本取的是 feed 仓库、`apps.env` 和本地 Makefile 声明的仓库的最新 tag。

## 致谢

- [chasey-dev/immortalwrt-mt798x-rebase](https://github.com/chasey-dev/immortalwrt-mt798x-rebase)：固件源码（ImmortalWrt 25.12）
- [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)：原始工作流骨架
- [shawnpxtl/Actions-CMCC-RAX3000M](https://github.com/shawnpxtl/Actions-CMCC-RAX3000M)：本仓库的前身，RAX3000M 适配与配置
- [svenshi/oxidns](https://github.com/svenshi/oxidns) / [svenshi/luci-app-oxidns](https://github.com/svenshi/luci-app-oxidns)：oxidns 与它的 LuCI 面板
- [CHKayanami/OpenWrt-nikki-rs](https://github.com/CHKayanami/OpenWrt-nikki-rs)：nikki-rs 代理内核
- 以及所有 OpenWRT / ImmortalWrt 相关贡献者

## License

MIT，见 [LICENSE](LICENSE)。
