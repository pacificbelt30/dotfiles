-- indentLine (旧 plugins/indentLine.rc.vim)
local g = vim.g

g.indentLine_enabled = 1
g.indentLine_defaultGroup = 'SpecialKey' -- tab文字と同じ色
g.indentLine_char = '¦'
g.indentLine_color_dark = 1 -- (default: 2)
-- indentLine raises conceallevel to 2.  Treesitter uses conceal for Markdown
-- code fences, which makes the opening/closing backticks disappear.
g.indentLine_fileTypeExclude = { 'leaderf', 'markdown' }

-- When Neovim is started with a file argument, conceallevel=2 from the initial
-- empty buffer is inherited by the new window before indentLine can exclude
-- Markdown.  Reset it explicitly for both `nvim file.md` and a later `:edit`.
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('markdown_no_conceal', { clear = true }),
  pattern = 'markdown',
  callback = function()
    vim.opt_local.conceallevel = 0
    vim.opt_local.concealcursor = ''
  end,
})
