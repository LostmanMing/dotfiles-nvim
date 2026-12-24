---
name: verify-nvim-config
description: 验证 Neovim 配置修改或版本升级，运行 Lua 语法与启动烟测，并对插件、keymap、UI、LSP 和终端行为做隔离真实交互验收；不能仅凭读代码或 headless 通过声称功能生效。
---

# verify-nvim-config

**改了配置就跑 nvim 验证，用真实输出说话。没验证过，不许说"已生效/已修复"。**

改完运行（最快路径，一条命令覆盖语法 + 启动）：

```bash
skills/verify-nvim-config/verify.sh
NVIM_BIN="$HOME/.local/opt/nvim-0.13.0/bin/nvim" skills/verify-nvim-config/verify.sh
```

脚本支持 macOS 自带 Bash 3.2；`NVIM_BIN` 可选，用于验证尚未切换 PATH 的并行安装。升级前先准备隔离的配置、插件资源和 XDG data/state/cache 副本，再把对应 `XDG_*_HOME` 传给脚本；单独设一个空 data 目录会触发插件安装。脚本禁用 ShaDa 写入和 swap，但完整配置仍可能执行插件安装或自动保存。

绿 = 语法和启动没问题。**但这不等于效果对**。集成根 dotfiles 时，交互验收统一调用 `python3 <DOTFILES_ROOT>/.agents/skills/env-setup/scripts/verify-runtime.py nvim --config <ROOT>`，可用 `--cases` 聚焦 parsers/lsp/hover/python-dap/notifications/plugin-notifications/lsp-progress/search/editing/theme/quit-safety/folds/definitions；脚本管理资源副本、真实按键、截图与清理，禁止临时手写驱动。新增覆盖要扩展该维护脚本；独立仓库缺少此入口时报告交互验收未完成，不以烟测替代。

维护脚本的交互约束：

1. 用唯一 `tmux -L <socket> -f /dev/null` 创建私有会话，指定测试项目工作目录，再以同一组 XDG 环境变量启动目标二进制。不要复用或重启用户的 server。
2. 用实际按键触发功能，检查焦点、buffer、模式和输出，而不只是内部函数返回值；文件树覆盖目录启动和开关，补全覆盖显示、选择、接受和取消。多光标核对聚合修改、单步撤销及磁盘一致性；原生选区 Enter 分别覆盖 quickfix、cmdwin 和 ui2 消息分页；重启恢复除窗口布局外，还要切 tab 验证 scope cache 与 buflisted 隔离。
3. 等待输入循环处理完上一操作再发送下一按键；可用 `vim.defer_fn` 发出 `tmux wait-for -S` 信号。不要在同步 `--remote-expr` 中用 `vim.wait` 等补全显示，也不要在命令行浮窗尚未收尾时通过 RPC 执行改变窗口/buffer 的命令。
4. 捕获 pane，并对返回状态做明确断言；`false`、错误输出或未执行的断言不能算通过。验证消息历史使用 `:echomsg`，普通 `:echo` 不保证进入历史。
5. 结束后只关闭自己创建的会话；保留或清理自己的测试目录，不触碰现用配置、插件锁文件和用户文件。

最后用 `git diff`/`git status` 核对改动，只报告真实跑出来的结果。只有用户明确要求时才提交；提交也不代表已 push 或同步远端。
