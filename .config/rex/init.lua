-- Resume Neovim from the session files it saves (see .config/nvim/lua/config/rex.lua).
rex.set("resume.trust.nvim", {
    command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})

-- Resume Amp in the thread it had open (see .config/amp/plugins/rex-resume.ts).
rex.set("resume.trust.amp", {
    command = { "amp", "threads", "continue", rex.match.uuid { prefix = "T-" } },
})
