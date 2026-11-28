return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-frappe",
    },
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = {
      transparent_background = false,
      flavour = "frappe", -- latte, frappe, macchiato, mocha
      background = { -- :h background
        light = "latte",
        dark = "frappe",
      },
    },
  },
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        -- separator_style = "slant" | "slope" | "thick" | "thin" | { "any", "any" },
        separator_style = "thin",
      },
    },
  },
}
