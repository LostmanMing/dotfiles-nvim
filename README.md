# dotfiles-nvim

My Neovim configuration, managed as a standalone repo.

Part of [LostmanMing/dotfiles](https://github.com/LostmanMing/dotfiles).

## Requirements

- Neovim >= 0.13（原生多光标、`CmdAtom` 自动保存、Treesitter 选区与 ui2 消息界面）
- Git
- A [Nerd Font](https://www.nerdfonts.com/) (for icons)
- [tree-sitter-cli](https://github.com/tree-sitter/tree-sitter) (for building parsers)
- [ripgrep](https://github.com/BurntSushi/ripgrep) —— telescope 的 `find_files` / `live_grep` 和 todo-comments 都要，**必需**

剪贴板：复制**同时**走 OSC 52 和本地剪贴板工具（`xclip`/`pbcopy` 等，探到才用），谁通算谁的；在 tmux 内还会经 tmux buffer 与 tmux 侧互通。终端支持 OSC 52 就什么都不用装，不支持则需要 X11 转发 + `xclip`。细节见 `AGENTS.md`。唯一的限制是本地机器复制的内容、远程 normal 模式下 `p` 拿不到，用终端的 Cmd+V 即可。

### macOS

```bash
brew install ripgrep tree-sitter-cli
brew install --cask font-jetbrains-mono-nerd-font
```

### Linux (Ubuntu/Debian)

```bash
sudo apt install ripgrep fonts-jetbrains-mono
# tree-sitter-cli 属于后续补齐项；需要立即编译 parser 时，按 AGENTS.md 选择 brew/pacman/cargo 或上游 release，别用旧 apt/npm 包。
```

## Standalone Installation

```bash
git clone https://github.com/LostmanMing/dotfiles-nvim.git ~/.config/nvim
nvim --version | head -n1
```

First full launch may bootstrap lazy.nvim and install plugins. If the network is slow, get tmux and the config symlink in place first, then run `nvim` / `:Lazy sync` when you are ready.

## As Part of the Root Dotfiles

Use `/env-setup` after cloning the root repository. It safely prefers a valid `~/dotfiles-nvim`, otherwise initializes only the pinned `.config/nvim` submodule over HTTPS, and refuses to overwrite an existing `~/.config/nvim`.

Without a skill host, run:

```bash
~/dotfiles/.agents/skills/env-setup/scripts/bootstrap.sh --check
~/dotfiles/.agents/skills/env-setup/scripts/bootstrap.sh --apply
```

The bootstrap checks `nvim --version` but deliberately does not start this configuration; the first full launch may bootstrap lazy.nvim, plugins, and LSP tooling.

## Structure

```
nvim/
├── init.lua
├── lua/
│   ├── config/
│   │   ├── options.lua
│   │   ├── keymaps.lua           # 全局键位注册
│   │   ├── theme.lua             # 主题统一入口（调色板/高亮组/colorscheme）
│   │   ├── quit.lua              # 智能 q 状态机 + BufEnter 自动退出
│   │   ├── neo-tree-preview.lua  # 文件树预览机制（winbar / 跨 tab 可见性信号）
│   │   ├── dashboard.lua         # EVA 启动页 sections
│   │   ├── terminal.lua          # toggleterm 状态机（环切 / gf / on_exit）
│   │   ├── lazy-setup.lua
│   │   └── util.lua
│   └── plugins/
│       ├── blink.lua
│       ├── bufferline.lua
│       ├── dap.lua
│       ├── diffview.lua
│       ├── dropbar.lua
│       ├── file-operations.lua
│       ├── flash.lua
│       ├── gitsigns.lua
│       ├── leetcode.lua
│       ├── lsp.lua
│       ├── lualine.lua
│       ├── markdown.lua
│       ├── neo-tree.lua
│       ├── noice.lua
│       ├── onedarkpro.lua
│       ├── pairs.lua
│       ├── scope.lua
│       ├── sleuth.lua
│       ├── smear-cursor.lua
│       ├── snacks.lua
│       ├── surround.lua
│       ├── telescope.lua
│       ├── themes.lua
│       ├── tmux.lua
│       ├── todo-comments.lua
│       ├── toggleterm.lua
│       ├── treesitter-context.lua
│       ├── treesitter.lua
│       ├── trouble.lua
│       └── which-key.lua
├── scripts/          # 启动页图案资源与生成脚本
└── lazy-lock.json
```

## Plugins

| Plugin | 功能 | 快捷键 |
|--------|------|--------|
| [lazy.nvim](https://github.com/folke/lazy.nvim) | 插件包管理器 | - |
| [onedarkpro.nvim](https://github.com/olimorris/onedarkpro.nvim) | OneDark 配色主题（默认） | `<leader>T` |
| 主题集：tokyonight · catppuccin · kanagawa · gruvbox | 可选配色主题（lazy 加载；加主题在 `lua/plugins/themes.lua`） | `<leader>T` |
| [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | 底部状态栏 | - |
| [which-key.nvim](https://github.com/folke/which-key.nvim) | `<leader>` 后弹出快捷键提示 | `<leader>` |
| [bufferline.nvim](https://github.com/akinsho/bufferline.nvim) | 顶部 buffer 标签栏 | - |
| [scope.nvim](https://github.com/tiagovla/scope.nvim) | buffer 按 tab 隔离（见下方 Tab 一节） | `:ScopeList` |
| [neo-tree.nvim](https://github.com/nvim-neo-tree/neo-tree.nvim) | 侧边文件树、预览与 Git 状态 | `Ctrl+n` |
| [nvim-file-operations](https://github.com/Crysthamus/nvim-file-operations) | Neo-tree 移动/重命名时通知支持该协议的 LSP 更新引用 | - |
| [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) | 模糊搜索（文件/文本/buffer/符号） | `<leader>f*` |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) | 语法高亮、增量选择、文本对象 | `vif/vaf`, `]f/[f` |
| [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context) | 把当前函数/循环的签名行钉在窗口顶部 | `<leader>cc`, `[C` |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) | 文本对象：函数/类/参数/循环的选择与跳转 | `vif/vaf`, `]f/[f`, `]p/[p` |
| [dropbar.nvim](https://github.com/Bekaboo/dropbar.nvim) | 窗口顶部面包屑导航（路径 > 类 > 函数） | `<leader>cb` |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | LSP 服务器自动安装管理（clangd / lua_ls / pyright 等 8 个） | - |
| [blink.cmp](https://github.com/saghen/blink.cmp) | 自动补全引擎（自带 LSP/路径/buffer/片段源，片段走内置 `vim.snippet`） | `Tab` / `S-Tab` / `C-j` / `C-k` / `CR` |
| [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) | 通用代码片段集合（由 blink 读取） | - |
| [nvim-surround](https://github.com/kylechui/nvim-surround) | 添加/删除/替换包围字符 | `ys`, `ds`, `cs` |
| [mini.pairs](https://github.com/echasnovski/mini.pairs) | 自动配对括号和引号 | - |
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | 行号旁 git 增删改标记，hunk 操作 | `<leader>gs/gr/gp/gb/gd` |
| [diffview.nvim](https://github.com/sindrets/diffview.nvim) | Git diff / 文件历史面板 | `<leader>gv/gV/gh/gH` |
| [nvim-dap](https://github.com/mfussenegger/nvim-dap) | 调试器（Python debugpy / C·C++ lldb-vscode；配 nvim-dap-python） | `<leader>db/dc/do/di/dO/dr/dq/dA` |
| [flash.nvim](https://github.com/folke/flash.nvim) | 输入字符屏幕标记，一键跳转 | `<leader>s` / `<leader>S` |
| [leetcode.nvim](https://github.com/kawre/leetcode.nvim) | LeetCode 题库浏览与作答 | `<leader>ld/ll/lr` |
| [trouble.nvim](https://github.com/folke/trouble.nvim) | 诊断列表面板 | `<leader>xx` |
| [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) | 内嵌终端，多方向多实例 | `<leader>tt/tf/th/tv` |
| [vim-tmux-navigator](https://github.com/christoomey/vim-tmux-navigator) | nvim ↔ tmux 面板无缝导航 | `Ctrl+hjkl` |
| Neovim ui2 | 原生命令行/历史 pager；通知与 LSP 进度显示在右下角消息窗 | `<leader>N*` |
| [noice.nvim](https://github.com/folke/noice.nvim) | 已停用，保留 spec 供 ui2 试用回退 | — |
| [snacks.nvim](https://github.com/folke/snacks.nvim) | 启动页（EVA 初号机图案）、缩进线、大文件降级、引用高亮、statuscolumn（git 标记移到行号右侧）；notifier 已停用 | `]]/[[`, `<leader>ci` |
| [todo-comments.nvim](https://github.com/folke/todo-comments.nvim) | TODO/FIX/HACK 等注释关键词高亮与检索 | `]t/[t`, `<leader>xt/ft` |
| [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim) | Markdown 在编辑器内渲染（标题/表格/复选框） | `<leader>mt` |
| [smear-cursor.nvim](https://github.com/sphamba/smear-cursor.nvim) | 光标移动拖影动画 | - |
| [vim-sleuth](https://github.com/tpope/vim-sleuth) | 按文件自动检测缩进宽度 | - |


## Keybindings

### 通用

| Key | Action |
|-----|--------|
| `<Space>` | Leader key |
| `jj` | 退出插入模式 |
| `q` | 智能关闭（浮窗 → split → tab → buffer → 全部退出） |
| `<Esc>` | 清除搜索高亮 |
| `<C-z>` | 所有模式禁用挂起，保留给 tmux 前缀 |

### 自动保存与外部修改

`lua/config/options.lua` 在离开 buffer、失去焦点、原子用户操作 `CmdAtom` 结束或触发 `TextChanged` 时保存普通文件。`CmdAtom` 等待多光标聚合修改完成，避免 InsertLeave 写盘切出额外撤销步；`TextChanged` 继续覆盖异步 LSP/API 修改。未命名、URI、目录、只读、终端、Neo-tree、Diffview 等特殊 buffer 不会自动写盘。

`autoread` 使用 Neovim 0.13 原生文件监听，不再注册 AutoReload/checktime 轮询；未修改 buffer 自动重载，本地已有未保存修改时仍使用原生确认流程选择保留或重载。

### 代码折叠

Treesitter 提供折叠范围，折叠计算默认启用，但 `foldlevel=99` / `foldlevelstart=99` 让打开的文件保持全部展开。光标在多行函数、循环等可折叠结构内时，`za` 切换折叠，`zc` 折叠、`zo` 展开，`zM` 全部折叠、`zR` 全部展开。空白行、单行结构、缺少 parser/folds query 或大文件降级后的 buffer 可能没有折叠，原生 `E490` 提示仍保留。

### 原生多光标

| Key | Action |
|-----|--------|
| `Q` / Visual `Q` | 添加光标 / 为选区各行添加光标 |
| `zq{motion}` | 按 motion 批量添加光标 |
| `gQ` | 恢复上一组光标 |
| `]C` / `[C` | 跳转到下一 / 上一光标 |
| `<leader>um` | 清除多光标；Ctrl-L 继续用于窗口/tmux 导航 |
| `<leader>uf` | 切换跟随模式；`q` 继续用于智能关闭 |

### 撤销树

| Key | Action |
|-----|--------|
| `<leader>ut` | 打开 / 关闭撤销树侧栏（Neovim 0.12 内置包 `nvim.undotree`，首次按下才加载） |

右侧 30 列竖窗，与代码窗并排，浏览时改动详情直接可见；树窗内光标移动即实时应用对应保存点；`⏎` 采纳并关闭；`q` / `Esc` 放弃浏览、恢复打开前的保存点；`<leader>ut` 再按一次为直接关闭（保留当前）。配合 `undofile`，关掉重开也能翻历史分支。

### 主题

| Key | Action |
|-----|--------|
| `<leader>T` | 切换主题（Telescope 选择器：`⏎` 应用并保存、`Esc` 取消，不实时预览） |

默认 OneDark；可选主题集见 `lua/plugins/themes.lua`（tokyonight / catppuccin / kanagawa / gruvbox，lazy 加载，加主题就在那加一行）。选择会持久化（`stdpath("state")/theme`），重启自动还原。切换后自定义高亮（git 分档、bufferline、粘性上下文等）自动重注册，`bg_main` / `bg_raised` 两个表面色跟随当前主题重派生，`grey_sep` 等中性色固定。

### 窗口

| Key | Action |
|-----|--------|
| `<C-h/j/k/l>` | 窗口导航（左/下/上/右） |
| `<S-Up/Down/Left/Right>` | 调整窗口大小 |
| `\` | 垂直分屏 |
| `-` | 水平分屏 |

### Tab（标签页）

想开新文件又不想拆掉当前分屏布局时用：分屏布局留在原 tab 里，新文件在新 tab 打开。
多个 tab 时 bufferline 右上角会显示 tab 编号。

**buffer 按 tab 隔离**（scope.nvim）：每个 tab 的 bufferline 只显示在这个 tab 里开过的
文件，`H`/`L` 也只在本 tab 内循环。没有这层隔离时每个 tab 的 tabline 长得完全一样，
在临时 tab 里按 `H`/`L` 切到主 tab 的文件后，很容易误以为分屏布局被破坏了。

| Key | Action |
|-----|--------|
| `<leader><Tab>n` | 新建 tab |
| `<leader><Tab>d` | 关闭当前 tab（先写盘本 tab 的改动） |
| `gt` / `gT` | 下一个 / 上一个 tab（原生） |
| `<leader>ff` 后 `<C-t>` | 把选中的文件开到新 tab（telescope 自带） |
| `<leader>fB` | 跨 tab 搜 buffer，选中会跳到它所在的 tab |
| `:ScopeList` | 排查哪个 buffer 归哪个 tab |
| `:ScopeMoveBuf` | 把当前 buffer 搬到别的 tab |

几点实测出来的行为，改这块前先看：

- `q` **不会**关 tab——它优先关 split、再关 buffer，只有当这个 tab 连 buffer 都没得
  显示时才顺带 `tabclose`。所以在分屏那个 tab 里连按 `q` 不会把布局所在的 tab 弄掉。
  要主动关 tab 用 `<leader><Tab>d`。
- 同一个文件在两个 tab 都开着时，`q` 只在当前 tab 取消列出、**不真删**。
  `nvim_buf_delete` 是全局的，真删会让它从另一个 tab 里一起消失。
- 关掉一个 tab 后，只属于它的 buffer 会变成「活着但哪儿都不列出」，`<leader>fB`
  也搜不到。文件本身在磁盘上，重新 `<leader>ff` 打开即可。

### Buffer

| Key | Action |
|-----|--------|
| `H` | 上一个文件 buffer（只在当前 tab 内循环，跳过目录/工具 buffer） |
| `L` | 下一个文件 buffer（只在当前 tab 内循环，跳过目录/工具 buffer） |
| `q` | 关闭当前 buffer（智能关闭） |

`q` 与关闭 tab 都会先保存文件；任何写盘失败都会提示并取消关闭，未命名或特殊 buffer 的未保存内容由原生退出检查保护。底部状态栏只显示文件名，路径在面包屑中保留最近两级；diff 使用 `+/~/-`，诊断使用 `E/W/I/H`，不只依赖颜色。

### 文件查找 (Telescope)

| Key | Action |
|-----|--------|
| `<leader>ff` | 搜文件名 |
| `<leader>fg` | 全局搜文本 (live grep) |
| `<leader>fb` | 搜已打开的 buffer |
| `<leader>fr` | 最近打开的文件 |
| `<leader>fs` | 当前文件符号（类/函数/变量） |
| `<leader>fd` | 诊断列表 |
| `<leader>fh` | 帮助文档 |
| `<leader>fo` | 恢复上次搜索 |

文件和内容搜索继续使用 Telescope + ripgrep，保留原生 fzf 排序与预览。Telescope 固定版本包含上游 [文件结果重排调度修复](https://github.com/nvim-telescope/telescope.nvim/commit/40aedd8a68c78a656a10a8d62d80c54af59420fb)，不在配置层重写 finder；该修复针对 `ff` 输入筛选，不保证首次枚举或 `fg` 同幅度提速。`.git` 内容由 `rg` 提前排除，Git/非 Git 目录都遵守 `.gitignore`；构建产物等按项目 ignore 规则处理，不全局隐藏源码目录。

### LSP / 代码

| Key | Action |
|-----|--------|
| `gd` | LSP 定义优先（C/C++ 优先 clangd），无结果时展示 Ctags 候选 |
| `gD` | 按窗口形状智能分屏查看定义，按 LSP client 编码构造请求 |
| `grd` | 跳转到声明 (原生，无 Telescope picker) |
| `grt` | 跳转到类型定义 (Telescope) |
| `gri` | 跳转到实现 (Telescope) |
| `grr` | 查找引用 (Telescope) |
| `grn` | 重命名符号 |
| `gra` | 代码操作 (code action) |
| `K` | 悬浮文档 |
| `gh` | 诊断 / 悬浮文档 |
| `<leader>cd` | 切换诊断显示（波浪线、当前行诊断文字，带通知） |
| `<C-k>` (插入模式) | 参数签名提示 |
| `<leader>cf` | 格式化代码 |
| `<leader>ci` | 切换 inlay hints（参数名/类型显示，带通知） |
| `<leader>ct` | 切换色值圆点（LSP documentColor，0.12 内置） |
| `<leader>cc` | 切换粘性上下文（顶部钉住函数签名） |
| `<leader>cb` | 面包屑交互选择（在层级间跳转） |
| `<leader>cx` | 跳到当前上下文起始行，保留原生 `[C` 多光标导航 |
| `]]` / `[[` | 下一处 / 上一处引用（同一符号） |
| `[d` / `]d` | 上一个 / 下一个诊断 |
| `<leader>xx` | Trouble 诊断面板 |

`gd` 在 LSP 未初始化时最多等待约 1.5 秒；单个语义定义直接跳转，多个结果用 Telescope 选择。LSP 无结果或请求失败时，才后台生成 Universal Ctags 索引并展示明确标注为“非语义定义”的候选，单个候选也需要确认。`rg` 枚举项目文件并遵守 ignore 规则，Ctags 不读取项目 `.ctags` 配置，不执行构建；索引缓存到 `stdpath("cache")/ctags`，编辑器内保存文件后重建，外部变更最多约五分钟后刷新。等待期间移开光标或切换窗口会取消本次跳转，不抢焦点。

Ctags 兜底需要 **Universal Ctags（支持 JSON 输出）**，不是 macOS 自带 ctags：macOS 用 `brew install universal-ctags`，Debian/Ubuntu 用 `apt install universal-ctags`。配置会检查 PATH 和 Homebrew 的常见安装位置，无需更改 Shell PATH；其他安装位置请将 Universal Ctags 放入 PATH。Ctags 只提供同名符号候选，模板、重载和宏仍以 clangd 的语义结果为准，准确的跨文件跳转仍应配置 `compile_commands.json`。

clangd 保留后台索引与磁盘缓存，由原生查找 `compile_commands.json`；不再全局强制 `build/`。启动时解析实际可执行文件路径（Mason 优先），worker 为可用 CPU 的一半，至少 1、最多 8；项目例外用 `.clangd` 配置，不全局关闭索引。

### Git

| Key | Action |
|-----|--------|
| `<leader>gs` | Stage hunk |
| `<leader>gr` | Reset hunk |
| `<leader>gp` | 预览 hunk |
| `<leader>gb` | Blame 当前行 |
| `<leader>gd` | Diff against index |
| `[c` / `]c` | 上一个 / 下一个 hunk |
| `<leader>gv` / `<leader>gV` | 打开 / 关闭 Diffview |
| `<leader>gh` / `<leader>gH` | 当前文件历史 / 仓库历史 |

### TODO 注释

| Key | Action |
|-----|--------|
| `]t` / `[t` | 下一个 / 上一个 TODO |
| `<leader>xt` | TODO 列表（Trouble 面板） |
| `<leader>ft` | 搜索 TODO（Telescope，需要 ripgrep） |

支持的关键词：`TODO` `FIX` `HACK` `WARN` `PERF` `NOTE` `TEST`

### Markdown

| Key | Action |
|-----|--------|
| `<leader>mt` | 切换 markdown 渲染（看原始文本） |

打开 `.md` 文件自动渲染标题、表格、复选框、引用和代码块；进插入模式自动显示原始文本。

### Flash 快速跳转

| Key | Action |
|-----|--------|
| `<leader>s` | 输入字符 → 标签标记 → 按标签键跳转 |
| `<leader>S` | 选中语法节点（函数/类等） |
| `<leader>j` | 给下方各行首打标签，按标签跳到某行 |
| `<leader>k` | 给上方各行首打标签，按标签跳到某行 |

### 通知 / 消息（ui2 试用）

编辑器消息、通知与命令行统一由原生 `vim._core.ui2` 呈现，Snacks notifier 已停用。通知通过 `notification` kind 显示在原生无边框的右下角消息窗，LSP 进度也走该窗口；普通命令输出、命令行与历史 pager 保持原位置。`vim.notify` 保留标题前缀、警告/错误高亮及 `id`/`replace` 更新当前消息；默认每次调用进入原生历史，`history=false` 可不记历史，fast-event 回调会调度到主循环。Snacks 内部通知也沿用该入口。Treesitter 安装日志与 Blink 内部通知的直接 `nvim_echo` 调用由配置层按调用模块标记为 `notification`，保留原始高亮、历史与消息选项；显式 `:TSLog`、普通命令和交互提示仍留在原位置，不按消息文字前缀判断来源。

底部命令行按需显示；长消息显示 `[+x]`，用 `g<` 或命令后 Enter 打开 pager，pager 内 `q` 关闭。模块仍为 experimental，Blink、Snacks Input/Picker 保持不变。

| Key | Action |
|-----|--------|
| `<leader>Nl` | 在原生 pager 显示最近一条消息或通知 |
| `<leader>Nh` | 打开原生消息与通知历史 |
| `<leader>Nd` | 清除当前消息与通知，保留历史 |

LSP begin/report/end 按服务合并为一条原生 progress 消息，100ms 内的突发更新合并；运行时每 100ms 更新动画以保持可见，百分比仅使用服务报告的值，纯文本更新不会抹掉已有百分比。并行任务全部结束后才显示完成并按普通消息超时消失，警告/错误通知仍正常显示，不额外引入进度插件。自动保存继续静默；手动 write 等原生消息不再经过 Noice 的按内容过滤。

回退 ui2 试用时，停用 `options.lua` 的 ui2 启用块与 `lsp.lua` 的进度桥接，并恢复 `noice.lua` 的 enabled；不要同时让两套 UI 接管消息。

### Treesitter 文本对象 & 跳转

普通代码中 Enter 启动原生节点选区，可视态 Enter 向 parent 扩展、Backspace 向 child 收缩；quickfix、cmdwin 和 ui2 消息分页的 Enter 保留原生行为。

| Key | Action |
|-----|--------|
| `vif` / `vaf` | 选中函数内部 / 整个函数 |
| `vip` / `vap` | 选中参数内部 / 整个参数 |
| `vil` / `val` | 选中循环内部 / 整个循环 |
| `vic` / `vac` | 选中类内部 / 整个类 |
| `]f` / `[f` | 下一个 / 上一个函数 |
| `]p` / `[p` | 下一个 / 上一个参数 |
| `<leader>na` / `<leader>pa` | 参数与下一个 / 上一个互换 |
| `<Enter>` (n) | 开始增量选中语法节点 |
| `<Enter>` (v) | 扩大选中范围 |
| `<BS>` (v) | 缩小选中范围 |

### 终端 (Toggleterm)

| Key | Action |
|-----|--------|
| `<leader>tt` | 全屏终端（新 tab） |
| `<leader>tf` | 浮动终端 |
| `<leader>th` | 水平终端（底部） |
| `<leader>tv` | 垂直终端（右侧） |

终端内快捷键（仅 toggleterm 终端内生效）：

| Key | Action |
|-----|--------|
| `<C-n>` | 新建终端（继承当前方向） |
| `<C-]>` | 切换到下一个终端（环形） |
| `gf` / `gF` | 在编辑窗口打开光标下的文件 |
| `<Esc>` | 退出到 normal 模式 |

### 文件树 (Neo-tree)

| Key | Action |
|-----|--------|
| `<C-n>` | 未打开时显示文件树；已打开时聚焦；焦点在侧栏时关闭当前视图 |
| `g` (树上) | 唯一切换完整文件树与当前仓库 Git 变动文件树的按键 |
| `l` (文件树 / Git 变动树上) | 目录展开/折叠；文件一次性非浮动预览，`j/k` 不更新预览；顶部显示面包屑 |
| `Enter` (树上) | 正式打开当前选中项并聚焦编辑窗口 |
| `q` (树上) | 取消预览后聚焦到右侧编辑窗口并恢复原标题 |
| `a` (树上) | 新建文件；名称以 `/` 结尾时新建目录 |
| `r` (树上) | 重命名 |
| `d` (树上) | 删除 |
| `y` (树上) | 复制选中项绝对路径到 tmux/系统剪贴板；仍可用 `p` 在树内复制文件 |
| `R` (树上) | 刷新当前文件树或 Git 状态，并显示开始与耗时 |
| `I` (树上) | 隐藏/恢复 `.gitignore` 排除的文件 |

默认**显示** `.gitignore` 排除的文件，并按 Git 状态给文件名着色：未跟踪新增路径为绿色，ignored 路径为灰色；按 `I` 只切换 ignored 文件。目录树初始宽度为 30，手动调整后聚焦、预览和打开文件不会重置宽度。

树上按 `g` 显示当前仓库已修改、暂存、未跟踪和删除的路径；再按 `g` 回到完整文件树，保留原先的展开状态。`<C-n>` 只聚焦或关闭当前侧栏，不切换视图。

`nvim <目录>` 会由 Neo-tree 在启动时直接接管，不进入 Netrw。右侧先保留一个不进入 Bufferline 的空白内容区；preview 或打开文件后才显示该文件名。

`a`、`r` 等文件操作通过统一的 Snacks Input 输入框完成；无论 `cmdheight` 是否为 0，创建/重命名提示都会完整显示。文件名以 `/` 结尾时创建目录，Esc 或 `q` 取消且不会写入任何内容。

Neo-tree 的单文件移动/重命名会通知支持 `workspace.fileOperations` 的 LSP；例如 LuaLS 会询问是否更新 `require` 路径。目录重命名和其它语言的引用更新取决于对应 server，不能保证。若 LSP 已先应用 workspace edit 而文件系统操作随后失败，需要用 undo 或 VCS 手动恢复。

### 启动页 (Dashboard)

不带文件参数运行 `nvim` 时显示（EVA 初号机图案）。以下按键仅在启动页生效：

| Key | Action |
|-----|--------|
| `f` | 找文件 (Telescope) |
| `n` | 新建文件 |
| `g` | 全局搜文本 (live grep) |
| `c` | 打开配置 (init.lua) |
| `l` | 打开 Lazy 面板 |
| `q` | 退出 Neovim |
