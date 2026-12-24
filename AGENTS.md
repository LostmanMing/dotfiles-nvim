# AGENTS.md — dotfiles-nvim

本文件供 AI Agent 配置 Neovim 环境时参考。

**重要**: 先询问用户需要配置哪些部分，不要一次性全装。根据用户系统自动选择包管理器，本文件只列所需软件。

**规则**: 新增任何配置（插件、快捷键、选项）必须在对应文件中写注释说明用途。每个 keymap 必须带 `desc`。颜色/风格统一走 `lua/config/theme.lua`（调色板 + 高亮组 + colorscheme + 多主题切换），插件文件不写颜色字面量。

**开发 Skill**: 修改本仓库时使用 `/develop-neovim`；它负责安装、修改、排错和真实交互验收，并复用下方已有的 `verify-nvim-config`。

**验证（强制）**: 任何修改 nvim 配置的改动，提交前必须实际运行 nvim 验证，禁止未运行就声称"已生效/已修复"。最快方式：运行 `skills/verify-nvim-config/verify.sh`（语法校验 + 启动烟测）；涉及键位 / UI / 终端 / 命令的改动，再按 `skills/verify-nvim-config/SKILL.md` 用 tmux 真实会话验证。

## Requirements

### 系统依赖

| 软件 | 用途 | 备注 |
|------|------|------|
| Neovim >= 0.13 | 编辑器本身 | 原生多光标、`CmdAtom` 自动保存、Treesitter 选区与 ui2 消息界面 |
| Git | 插件管理 | lazy.nvim 需要 |
| Node.js >= 18 | LSP 运行时 | jsonls, yamlls 等需要 |
| ShellCheck | Bash LSP 静态检查 | `brew install shellcheck` / `apt install shellcheck` |
| shfmt | Bash LSP 格式化 | `brew install shfmt` / `apt install shfmt` |
| ripgrep | Telescope **必需** | `live_grep`/`grep_string` 只用 rg；`find_files` 的命令选择也是 rg 优先（`__files.lua` 里 `rg → fd → fdfind → find`）。没装会降级到 `find`，那就完全不认 `.gitignore` |
| fd | 仅 rg 不可用时的降级备选 | **rg 在的话一次都不会被调用**，别当成提速手段。Debian/Ubuntu 包名是 `fd-find`、二进制却叫 `fdfind`，而 telescope 先查 `fd` 再查 `fdfind`，所以只会命中后一个分支 |
| clangd | C/C++ LSP | mason 自动装插件，但 clangd 二进制需系统提供 |
| Universal Ctags（JSON 输出） | gd 无 LSP 定义时的符号候选兜底 | macOS: `brew install universal-ctags`；Debian/Ubuntu: `apt install universal-ctags`；不是 macOS 系统 ctags |
| debugpy | Python DAP adapter | `nvim-dap-python` 使用系统 `python3` 中的模块；安装命令见下 |
| lldb-vscode | C/C++ DAP adapter | Ubuntu 22.04 由 `lldb-14` 提供，二进制通常是 `lldb-vscode-14` |
| tree-sitter-cli >= 0.26.1 | parser 编译器 | **用系统包管理器装，不要用 npm**（treesitter main 分支的明确要求） |
| Nerd Font | 图标字体 | JetBrainsMono Nerd Font |

### 版本过旧时的处理

部分系统仓库版本可能太旧（如 Ubuntu 的 tree-sitter），应优先检查 `--version`，不满足则源码/二进制安装：

- **tree-sitter-cli**: 需 >= 0.26.1，且上游要求**不要用 npm 装**。按平台选：
  `brew install tree-sitter-cli` / `pacman -S tree-sitter-cli` / `cargo install tree-sitter-cli`，
  或从 [tree-sitter releases](https://github.com/tree-sitter/tree-sitter/releases) 下二进制。
  Debian/Ubuntu 仓库里的 `tree-sitter` 通常远低于 0.26，别直接 apt。
- **Neovim**: 下载 GitHub Release 二进制或 appimage

### 调试依赖

`lazy.nvim` 会自动安装 `nvim-dap` 和 `nvim-dap-python` 插件；调试 adapter 需单独安装：

```bash
python3 -m pip install --user debugpy
apt-get install -y lldb-14
python3 -m debugpy --version
command -v lldb-vscode-14
```

Python 调试使用当前 `python3` 环境中的 debugpy；C/C++ 与 Python→C++ 混合调试使用 `lldb-vscode-14`。容器内 attach/launch 还需要 `CAP_SYS_PTRACE`，缺少该权限时 LLDB 会启动但无法控制目标进程。

### 搜索为什么会命中 `.gitignore` 排除的文件

**ripgrep 和 fd 都只在 git 仓库内部才读 `.gitignore`**（两者用同一个 `ignore` 库）。实测同一个目录：

| 场景 | `rg --files` / `fd --type f` |
|------|---------------------------|
| 有 `.gitignore`、目录**不是** git 仓库 | `build/a.c ok.c x.log` —— `.gitignore` 被完全忽略 |
| 同一目录 `git init` 之后 | `ok.c` —— 正常过滤 |

所以在「只有 `.gitignore`、没有 `.git`」的目录里搜索，排除项照样会出现。三种解法：

1. **给那个目录加 `.ignore` 或 `.rgignore`** —— rg/fd 认这两个文件且**不要求 git**（实测非仓库里也生效）。最省事：`ln -s .gitignore .ignore`
2. **让 telescope 一律带 `--no-require-git`** —— 要改**两处**，`find_files` 和 `live_grep` 走的是不同参数：`defaults.vimgrep_arguments`（live_grep / grep_string 用）和 `pickers.find_files.find_command`
3. **`git init` 那个目录** —— 如果它本来就该是仓库

当前 `telescope.lua` 已为 `find_files` 与 `live_grep` 设置 `--no-require-git` 和 `!**/.git/**`，项目 `.gitignore` 在非 Git 目录也生效；不在 Lua `file_ignore_patterns` 中逐条过滤，不硬编码排除 build/vendor 等可能包含真实源码的目录。Telescope 固定到 `1e1bab7`，包含上游 `40aedd8` 的 oneshot replay 批次 yield 修复；该修复针对 ff 输入重排，不修复首次枚举或 fg，不再在配置层 monkey-patch finder。性能对照使用维护入口的 search-benchmark 与 --telescope-source；search 场景覆盖 Git/非 Git ignore、隐藏文件、取消和打开文件。

注意 `hidden = true` / `--hidden` 只放开隐藏文件，**不影响** gitignore 过滤，别混淆。另外 `oldfiles`（`<leader>fr`）和 `buffers`（`<leader>fb`）取的是 vim 自己的列表、根本不经过 rg，永远不受 `.gitignore` 约束。

### buffer 按 tab 隔离（scope.nvim）

`lua/plugins/scope.lua`。机制是 **TabLeave 时把当前 tab 的 buffer 全部置为
`buflisted=false` 并缓存，TabEnter 时把进入的那个 tab 的恢复成 `true`**。因为动的是
`buflisted` 本身，bufferline、`:ls`、`:bnext`，以及 `q` 的关闭逻辑（它数
`buflisted`）全都自动变成 tab 作用域。`H`/`L` 读取同一份 BufferLine 顺序，但额外跳过目录和工具 buffer，避免切换到非文件内容。

不要改成 bufferline 的 `custom_filter` 手写 tab 隔离：那样只有 bufferline 是隔离的、
`:ls`/telescope/`q` 仍是全局，反而割裂。bufferline README 的
「How do I see only buffers per tab?」也是指向这个插件。

两条改 `q` 时容易踩的：

1. **`nvim_buf_delete` 是全局的。** 同一文件在两个 tab 都开着时直接删，会让它从另一个
   tab 的 bufferline 里一起消失（实测过）。所以 `config/quit.lua`（智能 q 状态机）里先用
   `open_in_other_tab()` 查 `scope.core.cache`，命中就只设 `buflisted = false`。
2. **`tabclose` 必须排在删 buffer 之后。** 排前面会导致「有 2+ 个 tab」时 `q` 完全关不掉
   buffer（一直堆积），而且在分屏那个 tab 里收到最后一个窗口再按 `q` 会把正在用的 tab
   关掉、人被丢到另一个 tab。

关掉一个 tab 后，只属于它的 buffer 会变成「活着但哪儿都不列出」，连 `<leader>fB` 都搜
不到（文件在磁盘上，重开即可）。`restore_state` 保持默认 `false`——上游自己标注 session
恢复是实验性的。

### Neo-tree 文件树

`lua/plugins/neo-tree.lua` 启用 filesystem 与 git_status source，必须 `lazy=false` 并显式 `hijack_netrw_behavior="open_default"`，让 `nvim <目录>` 在 Netrw 前打开左侧树；右侧空白内容占位是预期行为，但单目录启动时必须在 Neo-tree 窗口打开后设为 unlisted，避免出现文件夹或 `[No Name]` Bufferline tab。`NeoTreeGitUntracked` 必须覆写 OneDark 默认灰色为可见绿 `#81B88B`，而 `NeoTreeGitIgnored` 保持灰色，并在 `ColorScheme` 后重设。`<C-n>` 是当前侧栏的三态：未打开时打开 filesystem，已打开但焦点在代码窗时只 focus 当前 sidebar，焦点在侧栏时关闭当前 source；它绝不切换 source。只有两种 source 中的 `g` 在 filesystem 与 Git-status 间切换，切换时只关闭当前 source，保留 filesystem 的展开状态和宽度；`g` mapping 必须 `nowait=false`，既保留 filesystem 的 `g?` help，也保留 Git-status 的 `ga`/`gu`/`gr` 操作前缀。filesystem 专用 mappings 必须放在 `filesystem.window.mappings`，不要覆盖 Git-status 的 stage/unstage/revert 命令。

预览机制的实现（preview_once / winbar 存取还原 / WinClosed 清理）在 `lua/config/neo-tree-preview.lua`，spec 与 source 切换仍在 `lua/plugins/neo-tree.lua`。`l` 在目录上调用 filesystem `toggle_node` 展开/折叠，不触发 preview；在文件上才是一次性非浮动 preview：按下时只预览当前选中项，之后 `j/k` 不更新预览；焦点必须留在树。此 preview mapping 同时用于 Git-status source。`preview_once()` 的文件路径必须调用原生 `preview`，不能改回订阅 CursorMoved 的 `toggle_preview`。`y` 必须先保留 Neo-tree 内部 file clipboard（供树内 `p` 复制文件），再把选中项绝对路径写到 `+` 寄存器，交由现有 tmux/OSC 52 剪贴板链路跨 pane 粘贴；此 mapping 同时用于 filesystem 和 Git-status。preview target 必须保存原 winbar，并挂 Dropbar 显示面包屑；q、Esc、Enter、`<C-n>` close 和 WinClosed 后恢复原值。树内 `q` 先 revert preview 再回 preview target；Enter 则正式打开**当前选中**项并聚焦编辑窗。ignored 文件默认可见，`I` 只切换 ignored，不要把 dotfile/hidden 过滤混进来。`R` 在 filesystem 和 Git-status 都必须有开始/完成/失败提示，且按 source 使用独立通知 ID，让完成状态替换对应的开始状态。最后内容窗口关闭时仍由 `config/quit.lua` 保存并退出，不能启用 Neo-tree 的 `close_if_last_window` 取代它。

Dashboard 不能直接成为非浮动 preview 的旧 buffer：Neo-tree 会把它的 `bufhidden=wipe` 改成 `hide`，导致 EVA terminal 浮窗残留且退出 preview 后 Dashboard 被恢复。`preview_once()` 必须先把 Dashboard 窗口交给一次性 unlisted buffer，再调用 Neo-tree 原生 preview；普通文件不能走这个特判。

Neo-tree 设置 `use_popups_for_input=false` 后，`a/r` 等文本操作走 `vim.ui.input`，由 `snacks.lua` 的 `input = {}` 接管为全局 Snacks Input；插入态单次 Esc 直接取消，避免补全内容误提交。Snacks setup 后的 adapter 只剥离精确的 `Neo-tree Popup\n` cmdheight=0 兼容前缀，避免多行标题截断；其它全局输入必须原样转发。不要改写 `add`/`rename` 映射或用 Telescope 重做输入：当前链路保留 Neo-tree 的选中路径、`/` 建目录、嵌套/brace 创建、Tab 补全、取消、重复目标错误与刷新。

自动保存、reload 与外部冲突处理都在 `lua/config/options.lua`：`AutoSave` 在 BufLeave、FocusLost、CmdAtom 与 TextChanged 对普通可写文件执行 `silent lockmarks write`（成功静默；失败发固定 id 的 ERROR 通知——不得带回 `silent!`，`!` 会连真失败一起吞掉）。CmdAtom 在多光标聚合操作结束后保存，避免 InsertLeave 写盘切出额外撤销步；TextChanged 继续覆盖异步 LSP/API 修改。`autoread` 使用 0.13 原生文件监听，AutoReload/checktime 轮询已移除；`FileChangedShell` 对已修改 buffer 走原生 ask，否则 reload。不要重新引入 `config.autosave` 模块、WorkspaceEdit 包装、后台 buffer attach、磁盘签名 gate 或 force write。`q`/tab/quit 的显式保存由 `config/quit.lua` 的 save_file 共用；任一文件保存失败必须通知并停止关闭，包含 readonly 的已修改文件。最终用 qa 而不是 qa!，未命名/特殊 buffer 由原生检查保护；可编辑浮窗不能用 close! 丢弃修改。

`nvim-file-operations` 只监听 Neo-tree event 并通知支持 `workspace.fileOperations` 的 LSP；Neo-tree 始终是唯一文件操作入口，不调用该插件当前主线的直接 `rename/create/delete` API。它必须在 `vim.lsp.enable()` 前声明 global capability，且 `auto_save=false`，继续由 `options.lua` 的 AutoSave 保存成功 workspace edit 的普通文件。LuaLS 单文件重命名会给出更新 `require` 的确认；目录/其它语言的 import 更新属于 server 能力，不能承诺。前置 workspace edit 与文件系统操作之间没有自动回滚，失败时用 undo 或 VCS 恢复。

侧栏 filetype 是 `neo-tree`；非浮动 preview 会暂时把真实文件放进编辑窗并设置 `w:neo_tree_preview=1`，只有浮动 preview 才是 `neo-tree-preview`。侧栏参与智能 `q`/窗口计数排除和 `winfixbuf`；preview 保持 Dropbar 面包屑。真实预览文件仍是普通文件 buffer，不要为了 preview 破坏它的 autosave/LSP/H-L 语义。

### Git 标记

`lua/plugins/gitsigns.lua` 必须建立 staged/unstaged 层级：未暂存新增/未跟踪标记用 VS Code 亮绿 `#81B88B`；staged 新增用深绿 `#6A9955`、修改用深黄 `#8A6A28`、删除用可辨识的砖红 `#A65D62`。色值与注册统一在 `lua/config/theme.lua` 的 `M.hl`（经 `Snacks.util.set_hl` 托管，换 colorscheme 自动重挂），改色不改这里。staged sign glyph 必须与 unstaged 相同（`▎` 等），因为两者共用 Snacks statuscolumn 的 Git 槽，不能让 `┃` 的居中视觉位置显得错列。上游默认给 staged sign 50% 前景色，在 OneDark 背景上会变成看不清的墨绿。

### 主题（多主题切换）

默认 OneDark；可选主题集在 `lua/plugins/themes.lua`（全部 `lazy=true`，靠 lazy 在 `ColorSchemePre` 按名加载）。`<leader>T` 的选择器使用 `config/theme.lua` 的 `M.pick`：只在确认时应用，Esc 取消，不做实时预览，也不改回内置 colorscheme picker 的预览机制。持久化：ColorScheme 后写 `stdpath("state")/theme`（格式 name:style），VimEnter 后必须经 `vim.schedule` 还原——直接放在 VimEnter 上下文里 `:colorscheme` 会 E185（lazy 的按需加载在该上下文不生效，实测）。表面色派生：`bg_main←Normal.bg`、`bg_raised` 按其明暗提亮/加深一档；`grey_sep`/`grey_accent` 等是手工挑的固定中性色，不派生。

### 补全（blink，在用）

blink.cmp 在用（`lua/plugins/blink.lua`），保持 1.* 与现有 Tab/C-j/C-k 键位。2026-09 两轮 0.12 内置补全试用的历史结论归档在 TODO.md；0.13 纯配置复测已遵守 10 行 × 60 列，旧尺寸观察不能直接外推，Noice 自身 PUM 视图也有尺寸设置。原生仍缺 friendly-snippets 自动源，完整现用补全链路尚未复评，不随 ui2 试用替换 Blink。当前 macOS 默认 nvim 已通过 Homebrew 升级到 0.13.0。

### 原生 ui2 与多光标

`options.lua` 启用 `vim._core.ui2`，`noice.lua` 的 spec 保留但 disabled，不能重复接管消息与命令行。通知通过 options.lua 的 vim.notify 适配，以 notification kind 进入 nvim_echo/ui2 的无边框右下角 msg 窗口，progress 也路由到 msg；default 保持 cmd，不改变命令行与 pager 位置。保留标题前缀、警告/错误高亮及 id/replace 更新当前消息；Snacks notifier 停用，Snacks 内部通知也走同一入口。Treesitter 日志和 Blink 通知模块的直接 nvim_echo 由 options.lua 按调用来源补 notification kind，仅处理 history=true 且未声明 kind 的消息；保留 chunks/opts/返回 ID，显式 TSLog、普通 echo 与交互提示不变，不按内容前缀路由。默认每次调用进入原生历史，history=false 可跳过，fast-event 回调调度到主循环。消息与通知共用原生 pager，`<leader>Nl/Nh/Nd` 在 keymaps.lua 注册，Nd 清当前消息但不删历史。`lsp.lua` 将 LspProgress begin/report/end 合并为每个 client 一条原生 progress 消息，100ms 内的更新合并；每个 token 保留已报告的标题/百分比，运行时每 100ms 更新动画保活，不推测百分比。并行 token 全部结束后停止刷新并显示完成，不过滤服务的警告/错误通知；hover/签名帮助保持原生 Treesitter 高亮。ui2 仍为 experimental，试用回退需同时停用 ui2 与进度桥接并恢复 Noice。

`gd` 通过 config/definition.lua 优先请求 LSP（有 clangd 时优先它），初始化等待上限约 1.5 秒。无语义结果才后台运行 rg 和 Universal Ctags，候选必须标注非语义并由用户确认；不能自动执行项目构建、把 ctags 候选冒充语义定义或修改项目 tags 文件。使用 --options=NONE 禁用项目/用户 Ctags 配置，所有路径经 argv/stdin 传递。索引按项目缓存于 stdpath(cache)/ctags，五分钟过期，BufWritePost 标记重建；重复请求共享进行中的索引任务，光标/窗口变化后不再跳转。维护入口 definitions 场景覆盖真实 gd、LSP 优先、候选、取消、缓存和无结果。

`gD` 使用 buf_request_all 的 per-client params 回调，必须传 client.offset_encoding，并在响应后确认来源窗口仍显示原 buffer。Treesitter Context 起始行跳转为 `<leader>cx`，不能覆盖 `[C`。clangd 解析 Mason/PATH 中的实际可执行文件，原生查找编译数据库；worker 为 available_parallelism()/2 的下取整，限定 1–8，不全局关闭背景索引。Lualine 只显示文件名，diff/诊断保留文字符号；Dropbar 路径最多两级。

Ctrl-Z 在 normal/insert/visual/select/operator/cmdline/terminal 模式统一 Nop，保留给 tmux 前缀；不要恢复 Neovim 的 Ctrl-Z 挂起行为。原生 Q/gQ/zq 与 ]C/[C 不重映射；`<leader>um` 用 nvim.multicursor namespace API 清除光标，Ctrl-L 保留 tmux 导航；`<leader>uf` 非递归转发原生 q=，q 保留智能关闭。Treesitter Enter/Backspace 使用原生 child/parent 选区 API，不再维护手写节点历史；quickfix/cmdwin 与 ui2 消息分页的 Enter 必须放行。

### 代码折叠

options.lua 使用 foldenable=true、foldlevel=99、foldlevelstart=99：启用 Treesitter 折叠计算但默认全部展开，不能用 foldenable=false 表达默认展开，否则首次 za 前可能没有已计算折叠。treesitter.lua 在 parser 启动后设置窗口级 foldexpr/foldmethod；无 parser/query、空白行或单行结构的 E490 是原生提示，不全局吞掉或用键位包装规避。维护入口的 folds 场景覆盖 C/Lua/Python、真实 za 开合与新 split。

### 剪贴板

配置在 `lua/config/options.lua`，与 tmux 侧配合成三方互通（本地机器 ↔ 远程 tmux ↔ 远程 nvim）：

| 方向 | 走什么 |
|------|--------|
| 复制 | **两条并行**：内置 `vim.ui.clipboard.osc52` 的 `copy`（零 fork，在 tmux 内会被 tmux 截获写进它自己的 buffer 再转发出去）**加上**探到的本地工具（`pbcopy`/`wl-copy`/`xclip`/`clip.exe`，用 `vim.system` 异步写）。谁通算谁的 |
| 粘贴（tmux 内） | `tmux save-buffer -` —— 能同时拿到 nvim 自己 yank 的和 tmux copy-mode 里 `y` 复制的 |
| 粘贴（无 tmux 但有工具） | `pbpaste` / `wl-paste` / `xclip -o` |
| 粘贴（都没有） | 会话内缓存 |

三条**不能改**的地方，都是踩过的：

1. **复制必须两条都发，不能二选一。** 曾经改成「有 `DISPLAY` 就只走 `xclip`」，结果 nvim 复制的东西既没进 tmux buffer 也没到本地；后来又反过来「远程就只发 OSC 52、不用工具」，结果那台本地终端**不接受 OSC 52** 的机器（一直靠 SSH X11 转发 + `xclip`）直接复制不出去。两次都是二选一造成的。现在并行，工具失败也不影响 OSC 52 那条。
2. **不能用 `osc52.paste`。** 它发 OSC 52 读请求后等终端回应，而绝大多数终端出于安全不回——runtime 源码里写死先等 1s、再等 9s，每次 `p` 都会卡住。
3. **`cache_enabled` 必须是 0。** 开了之后 nvim 只认自己上次复制的内容，tmux copy-mode 里新复制的东西 `p` 不出来。

依赖 tmux 侧 `set-clipboard on`（改成 `external` 就不写 tmux buffer，nvim ↔ tmux 那条腿会断）。终端支持 OSC 52 时不需要装任何工具；不支持则需要 X11 转发 + `xclip`。

`:ClipboardInfo` 可以随时查当前走的哪条路；只有在「没 tmux 也没工具」这种真降级时才会在启动后弹一条 WARN。**注意有一种问题检测不到**：终端拒收 OSC 52 时复制静默失败，OSC 52 是单向写、拿不到回执，只能手动复制后到本地 Cmd+V 验证。

## Installation

Standalone installation remains the HTTPS clone documented in `README.md`. When integrating with the root dotfiles repository, always route through `/env-setup`; it validates and reuses `~/dotfiles-nvim` when possible, otherwise initializes only pinned `.config/nvim`, and refuses link collisions.

Without a skill host:

```bash
~/dotfiles/.agents/skills/env-setup/scripts/bootstrap.sh --check
~/dotfiles/.agents/skills/env-setup/scripts/bootstrap.sh --apply
```

Base activation only checks `nvim --version`. Do not launch configured Neovim during this phase because `lazy-setup.lua` may bootstrap plugins; plugin, LSP, tree-sitter, and DAP setup is follow-up work.

## LSP Servers

mason 自动安装：`clangd`, `lua_ls`, `pyright`, `bashls`, `neocmake`, `marksman`, `jsonls`, `yamlls`

## 配置文档

快捷键、插件列表等详见 `README.md`。
