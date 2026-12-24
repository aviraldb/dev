-- Terminal related functionality

vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal to normal mode" })
vim.keymap.set('t', '<M-h>', [[<C-\><C-n><C-w>h]])
vim.keymap.set('t', '<M-j>', [[<C-\><C-n><C-w>j]])
vim.keymap.set('t', '<M-k>', [[<C-\><C-n><C-w>k]])
vim.keymap.set('t', '<M-l>', [[<C-\><C-n><C-w>l]])

vim.keymap.set("n", "<leader>ht", function()
    vim.cmd("botright split")
    vim.cmd("resize 10")
    vim.cmd("terminal")
    vim.cmd("startinsert")
end, { desc = "Open terminal in Horizontal Split" })

vim.keymap.set("n", "<leader>vt", ":vsplit | terminal<CR>", { desc = "Open terminal in Vertical Split" })

vim.keymap.set("n", "<leader>tt", ":tabnew | terminal<CR>", { desc = "Open terminal in New Tab" })

-- Start terminal in insert mode
vim.api.nvim_create_autocmd("TermOpen", {
    pattern = "*",
    command = "startinsert",
})
