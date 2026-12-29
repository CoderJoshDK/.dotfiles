-- [[ Basic Keymaps ]]

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })

-- Movement
vim.keymap.set({ 'n', 'v' }, '<C-u>', '<C-u>zz', { desc = 'Go up half page; center page' })
vim.keymap.set({ 'n', 'v' }, '<C-d>', '<C-d>zz', { desc = 'Go down half page; center page' })
-- Window Movement
vim.keymap.set("n", "<C-h>", "<C-w>h", { silent = true, noremap = true }) -- left window
vim.keymap.set("n", "<C-k>", "<C-w>k", { silent = true, noremap = true }) -- up window
vim.keymap.set("n", "<C-j>", "<C-w>j", { silent = true, noremap = true }) -- down window
vim.keymap.set("n", "<C-l>", "<C-w>l", { silent = true, noremap = true }) -- right window

-- Remap for dealing with word wrap
vim.keymap.set('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Diagnostic keymaps
local function open_diagnostic(_, bufnr)
    vim.diagnostic.open_float({ bufnr = bufnr, scope = 'cursor', focus = false })
end
vim.keymap.set('n', '[d', function() vim.diagnostic.jump({ count = -1, on_jump = open_diagnostic }) end,
    { desc = 'Go to previous diagnostic message' })
vim.keymap.set('n', ']d', function() vim.diagnostic.jump({ count = 1, on_jump = open_diagnostic }) end,
    { desc = 'Go to next diagnostic message' })
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })

-- Clear search highlights and multicursors (the default key, <C-l>, moves between windows)
vim.keymap.set('n', '<Esc>', function()
    vim.cmd.nohlsearch()
    vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
end, { desc = 'Clear search highlights and multicursors' })

-- [[ Highlight on yank and paste ]]
-- See `:help vim.hl.hl_op()`
vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
    desc = 'Highlight yanked (copied) and pasted text',
    group = vim.api.nvim_create_augroup('highlight-yank-put', { clear = true }),
    callback = function()
        vim.hl.hl_op()
    end,
})

-- treesitter incremental selection. `:h treesitter-defaults` for more info
vim.keymap.set('n', '<C-space>', 'van', { desc = 'Start incremental selection', remap = true })
vim.keymap.set('v', '<C-space>', 'an', { desc = 'node incremental selection', remap = true })
vim.keymap.set('v', '<M-space>', 'in', { desc = 'node decrement selection', remap = true })

-- Highlighted paste doesn't overwrite buffer
vim.keymap.set("x", "<leader>p", [["_dP]], { desc = '[P]aste while putting deleted in void buffer' })

-- Extra git commands
vim.keymap.set("n", "<leader>Gc", ":Git switch -c ", { desc = "[G]it create new branch" })
