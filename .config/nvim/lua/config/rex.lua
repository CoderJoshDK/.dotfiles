-- Let Rex resume Neovim after a server restart.
-- Inside Rex, each instance keeps its own session file up to date and reports
-- `nvim -S <file>` through the program resume protocol (OSC 7577) each time it is saved.
-- https://www.superlogical.com/rex/docs/customize/resume-rules#example-neovim-sessions

-- Take the token before anything (such as :terminal) can inherit it.
local token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil
if not token then return end

local dir = vim.fn.stdpath("state") .. "/sessions"
local max_age = 30 * 24 * 60 * 60
vim.fn.mkdir(dir, "p")

-- This instance's session file: the one Rex resumed it with, or a new one.
local file

local function save()
    if vim.v.exiting ~= vim.NIL or vim.api.nvim_win_get_config(0).relative ~= "" then return end
    if not file then
        if vim.startswith(vim.v.this_session, dir .. "/") then
            file = vim.v.this_session
        else
            local name = vim.fs.basename(vim.fn.getcwd(-1, -1)):gsub("^%.+", "")
            file = ("%s/%s-%d-%d.vim"):format(dir, name, os.time(), vim.fn.getpid())
        end
    end
    pcall(vim.cmd.mksession, { vim.fn.fnameescape(file), bang = true })
end

-- Remove files no instance has saved or loaded in a while, such as ones left by a
-- crash or a restore that was never needed. Running instances save often, and this
-- runs after our own first save, so a file that was just resumed is never old.
local function remove_old()
    local now = os.time()
    for name in vim.fs.dir(dir) do
        local path = dir .. "/" .. name
        local stat = vim.uv.fs_stat(path)
        if stat and now - stat.mtime.sec > max_age then os.remove(path) end
    end
end

local group = vim.api.nvim_create_augroup("rex_resume", {})

vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "TabEnter", "DirChanged" }, {
    group = group,
    callback = vim.schedule_wrap(save),
})

vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = vim.schedule_wrap(function()
        save()
        remove_old()
    end),
})

-- Quitting on purpose ends the session, so Rex won't resume it. Keep the file when
-- Neovim exits because its terminal went away (the UI has detached by then), which
-- is when Rex needs it.
vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
        if file and #vim.api.nvim_list_uis() > 0 then os.remove(file) end
    end,
})

vim.api.nvim_create_autocmd("SessionWritePost", {
    group = group,
    callback = function()
        if vim.v.this_session ~= file then
            -- Not our session, so don't report it. :restart writes one just before it starts
            -- the new server, which needs the token. Clear it again once :restart is done.
            vim.env.OSC7577_TOKEN = token
            vim.schedule(function() vim.env.OSC7577_TOKEN = nil end)
            return
        end
        local ui = vim.api.nvim_list_uis()[1]
        if not ui then return end
        local argv = { "nvim", "-S", file }
        for i, arg in ipairs(argv) do argv[i] = vim.base64.encode(arg) end
        -- This process is Neovim's server. The terminal runs the TUI, which is not our
        -- parent after :restart.
        local pid = vim.api.nvim_get_chan_info(ui.chan).client.attributes.pid
        local body = ("pid=%d:time=%d:argv=%s"):format(
            pid, os.time(), table.concat(argv, ","))
        local mac = vim.fn.sha256(body .. ":" .. token)
        io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
    end,
})
