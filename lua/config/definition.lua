local M = {}
local indexes = {}
local request_id = 0
-- 外部变更最多五分钟后重建；编辑器内写文件会立即标记索引过期。
local cache_age = 300

local function find_ctags(root, callback)
    local candidates = { vim.fn.exepath("ctags"), vim.fn.exepath("universal-ctags"),
        "/opt/homebrew/bin/ctags", "/usr/local/bin/ctags" }
    local function check(index)
        local binary = candidates[index]
        if not binary then callback(nil); return end
        if binary == "" or vim.fn.executable(binary) == 0 then check(index + 1); return end
        vim.system({ binary, "--options=NONE", "--version" }, { cwd = root, text = true, timeout = 3000 },
            vim.schedule_wrap(function(result)
                if result.code == 0 and result.stdout:find("Universal Ctags", 1, true) then
                    callback(binary)
                else
                    check(index + 1)
                end
            end))
    end
    check(1)
end

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO, { title = "Definition", id = "definition_index" })
end

local function project_root(buf)
    local client = vim.lsp.get_clients({ bufnr = buf, name = "clangd" })[1]
    return (client and client.root_dir)
        or vim.fs.root(buf, { ".git", "compile_commands.json", ".clangd" })
        or vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
end

local function show_candidates(items, title, root)
    local opts = { cwd = root, initial_mode = "normal" }
    require("telescope.pickers").new(opts, {
        prompt_title = title,
        finder = require("telescope.finders").new_table({
            results = items,
            entry_maker = require("telescope.make_entry").gen_from_quickfix(opts),
        }),
        previewer = require("telescope.config").values.qflist_previewer(opts),
        sorter = require("telescope.config").values.generic_sorter(opts),
        push_tagstack_on_edit = true,
    }):find()
end

local function load_index(path, root, callback)
    local file, err = io.open(path, "r")
    if not file then callback(nil, err); return end
    local symbols = {}
    local function batch()
        for _ = 1, 500 do
            local line = file:read("*l")
            if not line then
                file:close()
                callback(symbols)
                return
            end
            local ok, tag = pcall(vim.json.decode, line)
            if ok and type(tag) == "table" and tag._type == "tag" and type(tag.name) == "string"
                and type(tag.path) == "string" and type(tag.line) == "number" and tag.line >= 1 then
                local filename = vim.fs.normalize(vim.fs.joinpath(root, tag.path))
                if filename:sub(1, #root + 1) == root .. "/" then
                    local entries = symbols[tag.name] or {}
                    entries[#entries + 1] = { filename = filename, lnum = tag.line, col = 1, text = tag.name .. " [" .. (type(tag.kind) == "string" and tag.kind or "symbol") .. "]" }
                    symbols[tag.name] = entries
                end
            end
        end
        vim.schedule(batch)
    end
    batch()
end

local function get_index(root, callback)
    local current = indexes[root]
    if current and current.loading then
        current.callbacks[#current.callbacks + 1] = callback
        return
    end
    if current and current.symbols and not current.dirty and os.time() - current.time < cache_age then
        callback(current.symbols)
        return
    end
    local dirty = current and current.dirty
    current = { loading = true, callbacks = { callback } }
    indexes[root] = current
    local function finish(symbols, err, timestamp)
        current.loading = false
        current.symbols = symbols
        current.time = timestamp or os.time()
        if not symbols then current.dirty = true end
        local callbacks = current.callbacks
        current.callbacks = nil
        for _, cb in ipairs(callbacks) do cb(symbols, err) end
    end
    local directory = vim.fn.stdpath("cache") .. "/ctags"
    vim.fn.mkdir(directory, "p", "0700")
    local path = directory .. "/" .. vim.fn.sha256(root) .. ".jsonl"
    local stat = vim.uv.fs_stat(path)
    if not dirty and stat and os.time() - stat.mtime.sec < cache_age then
        load_index(path, root, function(symbols, err) finish(symbols, err, stat.mtime.sec) end)
        return
    end
    if vim.fn.executable("rg") == 0 then
        finish(nil, "需要 Universal Ctags 和 ripgrep；macOS: brew install universal-ctags，Linux: 安装 universal-ctags")
        return
    end
    notify("LSP 未找到定义，正在后台建立 Ctags 候选索引…")
    find_ctags(root, function(binary)
        if not binary then
            finish(nil, "需要 Universal Ctags（非系统自带旧版）；macOS: brew install universal-ctags")
            return
        end
        vim.system({ "rg", "--files", "--hidden", "--glob", "!**/.git/**", "--no-require-git", "-0" },
            { cwd = root, text = false, timeout = 30000 }, vim.schedule_wrap(function(files)
                if files.code ~= 0 and files.code ~= 1 then finish(nil, files.stderr); return end
                local paths = {}
                for filename in files.stdout:gmatch("([^%z]+)%z") do
                    if not filename:find("[\r\n]") then paths[#paths + 1] = filename end
                end
                if #paths == 0 then finish({}); return end
                local temporary = path .. "." .. vim.fn.getpid() .. ".tmp"
                vim.system({ binary, "--options=NONE", "--output-format=json", "--fields=+n", "--extras=-p",
                    "--links=no", "-f", temporary, "-L", "-" },
                    { cwd = root, stdin = table.concat(paths, "\n") .. "\n", text = true, timeout = 60000 },
                    vim.schedule_wrap(function(result)
                        if result.code ~= 0 then
                            vim.uv.fs_unlink(temporary)
                            finish(nil, result.stderr ~= "" and result.stderr or "Ctags 索引失败")
                            return
                        end
                        local ok, err = vim.uv.fs_chmod(temporary, 384)
                        if ok then ok, err = vim.uv.fs_rename(temporary, path) end
                        if not ok then finish(nil, err); return end
                        load_index(path, root, finish)
                    end))
            end))
    end)
end

vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("DefinitionIndex", { clear = true }),
    callback = function(args)
        local filename = vim.api.nvim_buf_get_name(args.buf)
        for root, index in pairs(indexes) do
            if filename:sub(1, #root + 1) == root .. "/" then index.dirty = true end
        end
    end,
})

function M.goto_definition()
    local buf = vim.api.nvim_get_current_buf()
    if not require("config.util").is_file_buf(buf) then return end
    local win = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(win)
    local changedtick = vim.api.nvim_buf_get_changedtick(buf)
    local word = vim.fn.expand("<cword>")
    if word == "" then return end
    request_id = request_id + 1
    local id = request_id
    local function valid()
        if id ~= request_id or not vim.api.nvim_win_is_valid(win) or vim.api.nvim_get_current_win() ~= win
            or vim.api.nvim_win_get_buf(win) ~= buf or vim.api.nvim_buf_get_changedtick(buf) ~= changedtick then return false end
        local position = vim.api.nvim_win_get_cursor(win)
        return position[1] == cursor[1] and position[2] == cursor[2]
    end
    local function fallback()
        if not valid() then return end
        local root = project_root(buf)
        get_index(root, function(symbols, err)
            if not valid() then return end
            if not symbols then notify(err, vim.log.levels.WARN); return end
            local items = symbols[word] or {}
            if #items == 0 then notify("LSP 与 Ctags 均未找到: " .. word); return end
            show_candidates(items, "Ctags 候选（非语义定义）: " .. word, root)
        end)
    end
    local attempts = 0
    local function request()
        if not valid() then return end
        local clients = vim.lsp.get_clients({ bufnr = buf })
        local clangd = vim.lsp.get_clients({ bufnr = buf, name = "clangd" })[1]
        if clangd then clients = { clangd } end
        local client
        for _, candidate in ipairs(clients) do
            if candidate.initialized and candidate:supports_method("textDocument/definition", buf) then
                client = candidate
                break
            end
        end
        if not client then
            attempts = attempts + 1
            if attempts < 30 and (#clients > 0 or vim.lsp.is_enabled("clangd") and vim.tbl_contains({ "c", "cpp", "objc", "objcpp", "cuda" }, vim.bo[buf].filetype)) then
                vim.defer_fn(request, 50)
            else
                fallback()
            end
            return
        end
        local sent = client:request("textDocument/definition", vim.lsp.util.make_position_params(win, client.offset_encoding),
            function(err, result)
                if not valid() then return end
                if err then notify("LSP 定义请求失败: " .. err.message, vim.log.levels.WARN) end
                if err or not result or vim.tbl_isempty(result) then fallback(); return end
                local locations = vim.islist(result) and result or { result }
                if #locations == 1 then
                    vim.lsp.util.show_document(locations[1], client.offset_encoding, { focus = true, reuse_win = true })
                else
                    show_candidates(vim.lsp.util.locations_to_items(locations, client.offset_encoding), "LSP Definitions", client.root_dir or project_root(buf))
                end
            end, buf)
        if not sent then fallback() end
    end
    request()
end

return M
