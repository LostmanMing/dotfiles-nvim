return {
    -- Mason: LSP installer
    {
        "mason-org/mason.nvim",
        lazy = false,
        config = function()
            require("mason").setup({
                ui = {
                    icons = {
                        package_installed = "✓",
                        package_pending = "➜",
                        package_uninstalled = "✗",
                    },
                },
            })
        end,
    },

    -- Mason LSP config integration
    {
        "mason-org/mason-lspconfig.nvim",
        lazy = false,
        dependencies = {
            "mason-org/mason.nvim",
            "Crysthamus/nvim-file-operations",
        },
        config = function()
            local servers = {
                "lua_ls",
                "bashls",
                "pyright",
                "clangd",
                "neocmake",
                "marksman",
                "jsonls",
                "yamlls",
            }

            require("mason-lspconfig").setup({
                -- 关闭自动 enable：只启用下面循环里带 capabilities/on_attach 的 server，
                -- 避免 :Mason 另装的 server 被裸启用（缺补全能力和虚拟 buffer 守卫）
                automatic_enable = false,
                ensure_installed = servers,
            })

            -- ui2 会按 timeout 移除运行中的进度；动画保活同一 ID，不推测服务未报告的百分比。
            local progress = {}
            local function render_progress(id, current)
                if progress[id] ~= current then return end
                if current.timer then
                    if not current.timer:is_closing() then
                        current.timer:stop()
                        current.timer:close()
                    end
                    current.timer = nil
                end
                local active = vim.lsp.get_client_by_id(id)
                if not active then
                    progress[id] = nil
                    return
                end
                local complete = next(current.tokens) == nil
                local latest = current.tokens[current.latest] or current.completed
                local message = latest.title or active.name
                if latest.message then
                    message = message .. ": " .. latest.message
                elseif complete then
                    message = message .. ": 完成"
                end
                if not complete then
                    local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
                    current.frame = (current.frame or 0) % #frames + 1
                    message = message .. " " .. frames[current.frame]
                end
                vim.api.nvim_echo({ { message } }, false, {
                    kind = "progress",
                    id = ("lsp_%d"):format(id),
                    title = active.name,
                    source = active.name,
                    status = complete and "success" or "running",
                    percent = complete and 100 or latest.percentage,
                })
                if complete then
                    progress[id] = nil
                else
                    local timeout = tonumber(vim.opt.messagesopt:get().timeout) or 2500
                    local timer
                    timer = vim.defer_fn(function()
                        if current.timer ~= timer then return end
                        current.timer = nil
                        if not current.scheduled then render_progress(id, current) end
                    end, math.min(100, math.max(1, math.floor(timeout / 2))))
                    current.timer = timer
                end
            end
            vim.api.nvim_create_autocmd("LspProgress", {
                group = vim.api.nvim_create_augroup("LspProgressMessages", { clear = true }),
                callback = function(args)
                    local value = args.data.params.value
                    if type(value) ~= "table" or not value.kind then return end
                    local client = vim.lsp.get_client_by_id(args.data.client_id)
                    if not client then return end
                    local current = progress[client.id] or { tokens = {} }
                    progress[client.id] = current
                    local token = args.data.params.token
                    local latest = current.tokens[token] or {}
                    if value.kind == "end" then
                        current.completed = { title = value.title or latest.title, message = value.message }
                        current.tokens[token] = nil
                        if current.latest == token then current.latest = next(current.tokens) end
                    else
                        for _, key in ipairs({ "title", "message", "percentage" }) do
                            if value[key] ~= nil then latest[key] = value[key] end
                        end
                        current.tokens[token] = latest
                        current.latest = token
                    end
                    if current.scheduled then return end
                    current.scheduled = true
                    vim.defer_fn(function()
                        current.scheduled = false
                        render_progress(client.id, current)
                    end, 100)
                end,
            })

            -- ─── LSP 按键（gr 系列对齐 archibate）───
            -- gd 优先 LSP，无结果时由 Ctags 展示候选；gD 保持语义定义的智能分屏。
            -- 其它多结果跳转仍走 Telescope（带预览列表），与 grr 引用界面一致。
            -- grd 声明保持原生：Telescope 没有 lsp_declarations picker，且声明几乎只有一处。
            local function goto_definition(open_cmd)
                local win = vim.api.nvim_get_current_win()
                local buf = vim.api.nvim_get_current_buf()
                vim.lsp.buf_request_all(buf, "textDocument/definition", function(client)
                    return vim.lsp.util.make_position_params(win, client.offset_encoding)
                end, function(results)
                    local location, offset_encoding
                    for client_id, response in pairs(results) do
                        local result = response.result
                        if result and not vim.tbl_isempty(result) then
                            local client = vim.lsp.get_client_by_id(client_id)
                            local locations = vim.islist(result) and result or { result }
                            location = locations[1]
                            offset_encoding = client and client.offset_encoding or "utf-16"
                            break
                        end
                    end
                    if not location then
                        vim.notify("未找到定义", vim.log.levels.INFO, { title = "LSP" })
                        return
                    end
                    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then return end
                    vim.api.nvim_set_current_win(win)
                    if open_cmd then
                        vim.cmd(open_cmd)
                    end
                    vim.lsp.util.show_document(location, offset_encoding, { focus = true, reuse_win = false })
                end)
            end

            vim.keymap.set("n", "gd", function() require("config.definition").goto_definition() end,
                { desc = "LSP 定义优先，Ctags 候选兜底" })
            vim.keymap.set("n", "gD", function()
                local width = vim.api.nvim_win_get_width(0)
                local height = vim.api.nvim_win_get_height(0)
                local open_cmd = width >= height * 2 and "rightbelow vsplit" or "rightbelow split"
                goto_definition(open_cmd)
            end, { desc = "智能分屏查看定义" })
            vim.keymap.set("n", "grd", vim.lsp.buf.declaration, { desc = "跳转到声明" })
            vim.keymap.set("n", "grt", "<cmd>Telescope lsp_type_definitions<CR>", { desc = "跳转到类型定义" })
            vim.keymap.set("n", "gri", "<cmd>Telescope lsp_implementations<CR>", { desc = "跳转到实现" })
            vim.keymap.set("n", "grr", "<cmd>Telescope lsp_references<CR>", { desc = "查找引用" })
            vim.keymap.set("n", "grn", vim.lsp.buf.rename, { desc = "重命名符号" })
            vim.keymap.set("n", "gra", vim.lsp.buf.code_action, { desc = "代码操作" })
            -- K 悬浮文档：0.11+ 内置在 LSP attach 时 buffer-local 映射，无需全局设
            -- （全局映射会让非 LSP buffer 的 K 失去 man/keywordprg 查询）
            vim.keymap.set("i", "<C-k>", vim.lsp.buf.signature_help, { desc = "参数签名提示" })
            vim.keymap.set("n", "<leader>cf", function()
                vim.lsp.buf.format({ async = true })
            end, { desc = "格式化代码" })
            vim.keymap.set("n", "<leader>ct", function()
                -- 0.12 签名是 (enable, filter, opts)，bufnr 要放在 filter 表里
                vim.lsp.document_color.enable(not vim.lsp.document_color.is_enabled({ bufnr = 0 }),
                    { bufnr = 0 }, { style = "● " })
            end, { desc = "切换色值圆点" })

            -- inlay hint 开关移到 snacks.lua：用 Snacks.toggle.inlay_hints()（同为 bufnr=0
            -- 作用域，但多了通知和 which-key 图标），键位仍是 <leader>ci

            -- ─── on_attach / capabilities ───
            -- clangd 只支持真实磁盘文件；共享判断也排除 URI、目录和特殊 buffer。
            local function is_real_file(bufnr)
                return require("config.util").is_file_buf(bufnr)
            end

            -- 参数签名自动触发用的共享 augroup（buffer-local 注册，见 on_attach）
            local sig_group = vim.api.nvim_create_augroup("LspSignatureHelp", { clear = true })

            local on_attach = function(client, bufnr)
                -- 虚拟 buffer：clangd 不支持非 file URI，直接卸载该 client 避免报错
                if not is_real_file(bufnr) then
                    vim.schedule(function()
                        pcall(vim.lsp.buf_detach_client, bufnr, client.id)
                    end)
                    return
                end
                -- 注：Neovim 0.11+ 会在 attach 时自动设置 omnifunc，无需手动设
                if client:supports_method("textDocument/inlayHint") then
                    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
                end
                -- 色值预览是 0.12 内置能力（不需要 nvim-highlight-colors 这类插件）。
                -- 但默认 style="background" 会把色值文字整段涂成色块并把前景反白，
                -- 直接盖掉 treesitter 的字符串高亮；改成在色值前面加一个该颜色的圆点，
                -- 原文的语法高亮保持不变。
                if client:supports_method("textDocument/documentColor") then
                    vim.lsp.document_color.enable(true, { bufnr = bufnr }, { style = "● " })
                end
                -- 参数签名自动触发：仅在支持 signatureHelp 的 buffer 上，限定 buffer-local
                if client:supports_method("textDocument/signatureHelp") then
                    vim.api.nvim_clear_autocmds({ group = sig_group, buffer = bufnr })
                    vim.api.nvim_create_autocmd("InsertCharPre", {
                        group = sig_group,
                        buffer = bufnr,
                        callback = function()
                            local ch = vim.v.char
                            if ch == "(" or ch == "," then
                                vim.schedule(vim.lsp.buf.signature_help)
                            end
                        end,
                    })
                end
            end

            -- 补全 capabilities 不用手动传：blink.cmp 在 0.11+ 会自己调
            -- vim.lsp.config('*', { capabilities = ... })，而 vim.lsp.config 会把 '*'
            -- 的配置合并进每个具体 server，所以下面只需要给 on_attach。
            -- 文件操作 capability 必须在 vim.lsp.enable() 前宣告，Neo-tree 重命名/移动时
            -- 才能让支持 workspace.fileOperations 的 LSP 返回 import/path 更新。
            vim.lsp.config("*", {
                capabilities = require("nvim-file-operations.config").default_capabilities(),
            })

            -- 留出交互任务的 CPU，最多八个 worker，避免大机器无限并发耗尽内存。
            local clangd_workers = math.max(1, math.min(8, math.floor(vim.uv.available_parallelism() / 2)))
            vim.lsp.config("clangd", {
                cmd = {
                    vim.fn.exepath("clangd"),
                    "--background-index",
                    "--pch-storage=memory",
                    "--completion-style=detailed",
                    "--limit-results=20",
                    "--header-insertion=never",
                    "--query-driver=/usr/bin/c++,/usr/bin/g++,/usr/bin/gcc",
                    "-j=" .. clangd_workers,
                },
            })

            -- ─── 通用 server 启用（继承 nvim-lspconfig 预设 + 追加 on_attach）───
            for _, server in ipairs(servers) do
                vim.lsp.config(server, {
                    on_attach = on_attach,
                })
                vim.lsp.enable(server)
            end
        end,
    },

    -- nvim-lspconfig 提供所有 server 的预设 config
    {
        "neovim/nvim-lspconfig",
        lazy = false,
        dependencies = { "mason-org/mason-lspconfig.nvim" },
    },
}
