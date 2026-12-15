# TODO — dotfiles-nvim

想要的新特性 / 升级待办。动某项前先在此补上实测结论与决策点；完成后勾掉，结论归档进 commit 或 AGENTS.md。

## Neovim 0.13（正式版发布于 2026-12-09）

- [x] 当前 macOS 通过 Homebrew 升级到 0.13.0：默认 `/opt/homebrew/bin/nvim` 已切换，旧版已清理，未改 rc；语法、完整配置启动与真实终端 Noice 验证通过，保留现有插件。Homebrew 后续 pkgconf 重装因 Command Line Tools 过旧失败，另行处理。
- [x] 精简 `AutoReload`：已移除 checktime 轮询，保留 autoread 与冲突处理；隔离完整配置的被动刷新验证通过，此前原子替换约 142ms、未保存冲突 ask 也通过。NFS 等远程文件系统未测。

### 2026-12-14 新功能隔离验收

- [x] 多光标适配：原生 Q 插入、gQ 恢复、follow 移动通过；`<leader>um` 使用 nvim.multicursor namespace API 清除，`<leader>uf` 切换跟随，保留 Ctrl-L 导航与 q 智能关闭。
- [x] AutoSave 时机：InsertLeave 已改为 CmdAtom，保留 TextChanged；多光标单步撤销、写盘一致性、Blink 接受后的保存通过，异步 API 修改保存的隔离对照也通过。
- [x] 原生选区：Enter/Backspace 已改用 child/parent API，移除手写历史；选区扩展/收缩、quickfix/cmdwin 回车通过，ui2 待分页时让 Enter 优先走原生消息处理。
- [ ] restart 与 scope：原生重启能恢复两 tab/三窗口，但默认 scope cache 使重启后的 tab 隔离失效；隔离副本通过 SessionWritePre 调 ScopeSaveState、sessionoptions 加 globals、SessionLoadPost 调 ScopeLoadState 后，重启及切 tab 隔离通过。隐藏 buffer、共享文件等复杂会话未测。

## ui2（`vim._core.ui2`）替代 noice —— 已启用试用，Blink 保留

- [x] 通知统一到 ui2：Snacks notifier 已停用，vim.notify 适配保留标题前缀、警告/错误高亮和 id/replace 更新；原生历史记录每次调用，history=false 可跳过。真实终端验证同 ID 更新、fast-event 调度、Snacks 内部通知及 Nl/Nh/Nd；fast-event 选项快照回归通过。

2026-12-14 在隔离完整配置中禁用 Noice，并用 `require('vim._core.ui2').enable()` 复测：短消息、错误、60 行消息 spill/pager、messages 历史、confirm、cmdheight=0、Tab 命令补全通过；命令行位于底部，默认不自动弹补全菜单。模块仍标记 experimental。

- [x] LSP 进度桥接：begin/report/end 已按 client/token 转为原生 progress，25%/80%/完成状态通过真实 LSP handler 链路模拟验证；使用底部消息区避免与右下角 Snacks 通知重叠。真实大项目索引未测。
- [x] hover / 签名帮助 markdown：0.13 的完整配置和无插件会话均验证 LuaLS 原生 Treesitter 高亮可用，需已有 parser；旧的“禁用 Noice 就丢高亮”结论不再适用。
- [ ] msg 噪音过滤：ui2 没有按内容过滤消息的 messagefilter；现有 silent write 可静默 AutoSave，手动 write 等差异需单独处理。
- [x] `<leader>Nl/Nh/Nd` 重映射：最近消息/历史走原生 pager，Nd 同时清 ui2 当前消息与 Snacks 通知，保留历史；消息显示、60 行分页、确认输入、cmdwin、Neo-tree 输入取消和 Blink C-j/C-k/Tab 回归通过。
- [x] 底部命令行、Tab 命令补全、长消息 `[+x]`/pager 已验证；Enter 分页与原生选区的优先级冲突已修复。
- [ ] 敏感输入与长期稳定性继续在试用中观察；普通 confirm 和 Neo-tree 输入取消已通过。

现用配置已停用 Noice spec 并启用 ui2，命令行在底部按需显示，长消息走原生 pager；回退需停用 options.lua 的 ui2 启用与 lsp.lua 的进度桥接，并恢复 Noice enabled。

## 内置补全替代 blink —— **两轮试用后回退（2026-09-19），结论归档**

- 两轮试用均回退，blink 继续在用。第一轮作废（交互会话跑旧 0.12.0-dev 二进制、两版 `vim.lsp.completion` 相差 745 行，属无效环境）；第二轮在系统统一 0.12.5 后，从全配置试到最小形态（只加 `autocomplete = true`）。
- **决定性短板（实测）**：0.12.5 的 autocomplete 菜单**不遵守 `pumheight`/`pummaxwidth`**——pumheight=10 时弹出 20 行菜单、pummaxwidth=60 时铺到约 92 列，浮窗尺寸无法约束、挡代码；blink 自绘浮窗（max_height 配置被遵守）故无此问题。这是当时的观察结论；0.13 的隔离复测与之不同，不能直接外推。
- 当时试用配置中的其他差距：菜单刷新依赖服务端 `isIncomplete`（lua_ls 在未分析工作区退化）、无 snippet/路径源、无 ghost text。
- 2026-12-14 的 0.13 纯配置复测：32 个长标签的手动 complete、自动 buffer/函数源和手动路径补全均为 10 行 × 60 列；旧尺寸问题未复现。Noice 有独立的 PUM 视图尺寸，不能仅据旧观察归因于 nvim；真实 LSP 与 Noice 联用尚未复测。
- 0.13 原生已有 buffer/路径补全、LSP snippet 展开及嵌套 snippet；仍没有 friendly-snippets 自动源，preinsert 也不等价于 Blink ghost_text。暂保留 Blink，复评需覆盖真实 LSP 和完整现用工作流。

## 既存问题（先前发现，未处理）

- [ ] lua_ls 缺 globals 配置：全仓库文件都有 `Undefined global vim` 诊断（旧文件同样存在）
- [ ] 系统 tree-sitter-cli 0.22.6 < AGENTS 要求的 0.26.1（parser 源码编译可能受影响）
