-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.g.lazyvim_picker = "fzf"
-- vim.opt.foldmethod = "expr"
-- vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldcolumn = "0"
vim.opt.foldtext = ""

-- LSP Server to use for Ruby.
-- Set to "solargraph" to use solargraph instead of ruby_lsp.
vim.g.lazyvim_ruby_lsp = "ruby_lsp"
vim.g.lazyvim_ruby_formatter = "rubocop"

vim.g.root_spec = { "cwd" }

-- Clipboard Configuration
-- =======================
-- OSC 52 enables clipboard sync over SSH to your local terminal (WezTerm, iTerm2, etc.)
-- Without this, yanking on a remote server only copies to the server's clipboard.
--
-- Registers:
--   "+" = System clipboard (Cmd+C/Cmd+V on macOS, Ctrl+C/Ctrl+V elsewhere)
--   "*" = X11 primary selection (highlight-to-copy, middle-click-to-paste on Linux)
--   On macOS both registers are equivalent.
--
-- With "unnamedplus", regular y/p uses the "+" register automatically.
-- No need for "+y or "+p - just yank and paste normally.

vim.opt.clipboard = "unnamedplus"

if os.getenv("SSH_TTY") then
  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
      ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
    },
    paste = {
      ["+"] = { "pbpaste" },
      ["*"] = { "pbpaste" },
    },
  }
end
