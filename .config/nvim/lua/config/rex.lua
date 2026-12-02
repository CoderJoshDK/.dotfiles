-- Let Rex resume Neovim after a server restart.
-- Inside Rex, keep a session file per working directory up to date and report
-- `nvim -S <file>` through the program resume protocol (OSC 7577) each time it is saved.
-- https://www.superlogical.com/rex/docs/customize/resume-rules#example-neovim-sessions

-- Take the token before anything (such as :terminal) can inherit it.
local token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil
if not token then return end

local dir = vim.fn.stdpath("state") .. "/sessions"
vim.fn.mkdir(dir, "p")

local function save()
    if vim.v.exiting ~= vim.NIL or vim.api.nvim_win_get_config(0).relative ~= "" then return end
    local cwd = vim.fn.getcwd(-1, -1)
    local file = ("%s/%s-%s.vim"):format(dir, (vim.fs.basename(cwd):gsub("^%.+", "")), vim.fn.sha256(cwd):sub(1, 12))
    pcall(vim.cmd.mksession, { vim.fn.fnameescape(file), bang = true })
end

local group = vim.api.nvim_create_augroup("rex_resume", {})

vim.api.nvim_create_autocmd({ "VimEnter", "BufEnter", "WinEnter", "TabEnter", "DirChanged" }, {
    group = group,
    callback = vim.schedule_wrap(save),
})

vim.api.nvim_create_autocmd("SessionWritePost", {
    group = group,
    callback = function()
        local argv = { "nvim", "-S", vim.v.this_session }
        for i, arg in ipairs(argv) do argv[i] = vim.base64.encode(arg) end
        -- This process is Neovim's server. The terminal runs its parent, the TUI.
        local body = ("pid=%d:time=%d:argv=%s"):format(
            vim.uv.os_getppid(), os.time(), table.concat(argv, ","))
        local mac = vim.fn.sha256(body .. ":" .. token)
        io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
    end,
})
