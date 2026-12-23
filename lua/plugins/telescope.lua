return {
    {
        "nvim-telescope/telescope.nvim",
        -- 上游修复文件结果重排的逐条 yield，同时修复预览 MIME 检查的 shell 插值。
        commit = "1e1bab730218eaf97fce743be3f56e51075928ac",
        cmd = "Telescope",
        dependencies = {
            "nvim-lua/plenary.nvim",
            {
                "nvim-telescope/telescope-fzf-native.nvim",
                build = "make",
            },
        },
        keys = {
            { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "找文件" },
            { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "搜文本" },
            { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "搜 buffer" },
            { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "帮助" },
            { "<leader>fr", "<cmd>Telescope oldfiles<CR>", desc = "最近文件" },
            { "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>", desc = "当前文件符号" },
            { "<leader>fd", "<cmd>Telescope diagnostics<CR>", desc = "诊断" },
            { "<leader>fo", "<cmd>Telescope resume<CR>", desc = "恢复上次搜索" },
        },
        opts = {
            defaults = {
                path_display = { "truncate" },
                initial_mode = "normal",
            },
            -- 排除规则放到 rg，避免结果进入 Lua 主循环后才过滤。
            pickers = {
                find_files = {
                    hidden = true,
                    -- 非 Git 目录也遵守 .gitignore；不硬编码排除真实源码目录。
                    find_command = { "rg", "--files", "--color", "never", "--glob", "!**/.git/**", "--no-require-git" },
                },
                live_grep = {
                    -- 与 find_files 一致：搜隐藏文件但跳过 .git/，保留项目 ignore 规则。
                    additional_args = { "--hidden", "--glob", "!**/.git/**", "--no-require-git" },
                },
            },
        },
        config = function(_, opts)
            require("telescope").setup(opts)
            pcall(function()
                require("telescope").load_extension("fzf")
            end)
        end,
    },
}
