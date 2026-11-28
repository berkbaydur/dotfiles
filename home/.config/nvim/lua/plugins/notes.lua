return {
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "<leader>o", group = "Obsidian", icon = { icon = "󱞂 ", color = "purple" } },
        -- { "<leader>Cc", "<cmd>ChatGPT<CR>", desc = "ChatGPT" },
        {
          mode = { "n", "v" },
          { "<leader>ob", "<cmd>ObsidianBacklinks<CR>", desc = "Backlinks", icon = { icon = " " } },
          { "<leader>oc", "<cmd>ObsidianCheck<CR>", desc = "Check", icon = { icon = "󱞀 " } },
          { "<leader>oi", "<cmd>ObsidianDebug<CR>", desc = "Debug", icon = { icon = " " } },
          { "<leader>ox", "<cmd>ObsidianExtractNote<CR>", desc = "Extract Note" },
          { "<leader>of", "<cmd>ObsidianFollowLink<CR>", desc = "Follow Link", icon = { icon = " " } },
          { "<leader>ol", group = "Link", icon = { icon = "󰌷 " } },
          { "<leader>ols", "<cmd>ObsidianLinks<CR>", desc = "Links", icon = { icon = "󰌷 " } },
          { "<leader>oln", "<cmd>ObsidianLinkNew<CR>", desc = "Link New", icon = { icon = "󰌷 " } },
          { "<leader>on", group = "New", icon = { icon = "󰎝 " } },
          { "<leader>onn", "<cmd>ObsidianNew<CR>", desc = "Note", icon = { icon = "󰎝 " } },
          { "<leader>onp", "<cmd>ObsidianNewFromTemplate<CR>", desc = "Note From Template", icon = { icon = "󰎝 " } },
          { "<leader>oo", "<cmd>ObsidianOpen<CR>", desc = "Open", icon = { icon = " " } },
          { "<leader>op", "<cmd>ObsidianPreview<CR>", desc = "Preview", icon = { icon = " " } },
          { "<leader>oS", "<cmd>ObsidianQuickSwitch<CR>", desc = "Quick Switch", icon = { icon = " " } },
          { "<leader>or", "<cmd>ObsidianRename<CR>", desc = "Rename", icon = { icon = " " } },
          { "<leader>os", "<cmd>ObsidianSearch<CR>", desc = "Search", icon = { icon = "󱙔 " } },
          { "<leader>ot", "<cmd>ObsidianTags<CR>", desc = "Tags", icon = { icon = " " } },
          { "<leader>ow", "<cmd>ObsidianWorkspace<CR>", desc = "Workspace", icon = { icon = "󰚹 " } },
          { "<leader>oi", "<cmd>ObsidianTOC<CR>", desc = "TOC", icon = { icon = "󰆒 " } },
          { "<leader>op", "<cmd>ObsidianTemplate<CR>", desc = "Template", icon = { icon = " " } },
          { "<leader>od", "<cmd>ObsidianDaily<CR>", desc = "Daily", group = "Daily" },
          { "<leader>odt", "<cmd>ObsidianToday<CR>", desc = "Today" },
          { "<leader>odw", "<cmd>ObsidianTomorrow<CR>", desc = "Tomorrow" },
          { "<leader>ody", "<cmd>ObsidianYesterday<CR>", desc = "Yesterday" },
        },
      },
    },
  },
  {
    "epwalsh/obsidian.nvim",
    version = "*", -- recommended, use latest release instead of latest commit
    lazy = true,
    ft = "markdown",
    -- event = {
    --   -- If you want to use the home shortcut '~' here you need to call 'vim.fn.expand'.
    --   -- E.g. "BufReadPre " .. vim.fn.expand "~" .. "/my-vault/**.md"
    --   "BufReadPre ~/notes/**.md",
    --   "BufNewFile ~/notes/**.md",
    --   "BufReadPre ~/notes/docs/**.md",
    --   "BufNewFile ~/notes/docs/**.md",
    -- },
    dependencies = {
      -- Required.
      "nvim-lua/plenary.nvim",

      -- see below for full list of optional dependencies 👇
    },
    opts = {
      workspaces = {
        {
          name = "personal",
          path = "~/notes",
        },
        {
          name = "infra-docs",
          path = "~/notes/docs",
        },
      },
      ui = {
        enable = false, -- set to false to disable all additional syntax features
      },
      picker = {
        -- Set your preferred picker. Can be one of 'telescope.nvim', 'fzf-lua', or 'mini.pick'.
        name = "fzf-lua",
        -- Optional, configure key mappings for the picker. These are the defaults.
        -- Not all pickers support all mappings.
        note_mappings = {
          -- Create a new note from your query.
          new = "<C-x>",
          -- Insert a link to the selected note.
          insert_link = "<C-l>",
        },
        tag_mappings = {
          -- Add tag(s) to current note.
          tag_note = "<C-x>",
          -- Insert a tag at the current location.
          insert_tag = "<C-l>",
        },
      },
      templates = {
        folder = "_templates",
        date_format = "%Y-%m-%d-%a",
        time_format = "%H:%M",
      },
      daily_notes = {
        -- Optional, if you keep daily notes in a separate directory.
        folder = "Daily",
        -- Optional, if you want to change the date format for the ID of daily notes.
        date_format = "%Y-%m-%d",
        -- Optional, if you want to change the date format of the default alias of daily notes.
        alias_format = "%B %-d, %Y",
        -- Optional, default tags to add to each new daily note created.
        default_tags = { "daily-notes" },
        -- Optional, if you want to automatically insert a template from your template directory like 'daily.md'
        template = "daily-note.md",
      },
      -- Optional, customize how note IDs are generated given an optional title.
      ---@param title string|?
      ---@return string
      note_id_func = function(title)
        -- vim.notify("note_id_func title is " .. title, vim.log.levels.INFO)
        -- Create note IDs in a Zettelkasten format with a timestamp and a suffix.
        -- In this case a note with the title 'My new note' will be given an ID that looks
        -- like '1657296016-my-new-note', and therefore the file name '1657296016-my-new-note.md'
        local suffix = ""
        if title ~= nil then
          -- If title is given, transform it into valid file name.
          suffix = title:gsub(" ", "-"):gsub("[^A-Za-z0-9-]", ""):lower()
        else
          -- If title is nil, just add 4 random uppercase letters to the suffix.
          for _ = 1, 4 do
            suffix = suffix .. string.char(math.random(65, 90))
          end
        end
        -- vim.notify("note_id_func suffix is " .. suffix, vim.log.levels.INFO)
        return suffix
        -- return tostring(os.time()) .. "-" .. suffix
      end,
      new_notes_location = "current_dir",
      -- Either 'wiki' or 'markdown'.
      preferred_link_style = "wiki",
      -- completion.prepend_note_id
      wiki_link_func = function(opts)
        if opts.id == nil then
          return string.format("[[%s]]", opts.label)
        elseif opts.label ~= opts.id then
          return string.format("[[%s|%s]]", opts.id, opts.label)
        else
          return string.format("[[%s]]", opts.id)
        end
      end,
      -- completion.prepend_note_path
      -- wiki_link_func = function(opts)
      --   if opts.label ~= opts.path then
      --     return string.format("[[%s|%s]]", opts.path, opts.label)
      --   else
      --     return string.format("[[%s]]", opts.path)
      --   end
      -- end,
      -- completion.use_path_only
      --wiki_link_func = function(opts)
      --   return string.format("[[%s]]", opts.path)
      -- end,
      -- Optional, sort search results by "path", "modified", "accessed", or "created".
      -- The recommend value is "modified" and `true` for `sort_reversed`, which means, for example,
      -- that `:ObsidianQuickSwitch` will show the notes sorted by latest modified time
      sort_by = "modified",
      sort_reversed = true,
      -- Set the maximum number of lines to read from notes on disk when performing certain searches.
      search_max_lines = 1000,
      -- Optional, determines how certain commands open notes. The valid options are:
      -- 1. "current" (the default) - to always open in the current window
      -- 2. "vsplit" - to open in a vertical split if there's not already a vertical split
      -- 3. "hsplit" - to open in a horizontal split if there's not already a horizontal split
      open_notes_in = "current",
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    -- dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.nvim" }, -- if you use the mini.nvim suite
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' },        -- if you use standalone mini plugins
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      code = {
        sign = true,
        width = "block",
        right_pad = 10,
      },
      heading = {
        sign = true, -- Enable heading signs
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " }, -- Restore icons
      },
      checkbox = {
        enabled = true,
      },
    },
  },
  -- {
  --   "MeanderingProgrammer/markdown.nvim",
  --   name = "render-markdown", -- Only needed if you have another plugin named markdown.nvim
  --   -- dependencies = { "nvim-treesitter/nvim-treesitter", "echasnovski/mini.nvim" }, -- if you use the mini.nvim suite
  --   dependencies = { "nvim-treesitter/nvim-treesitter", "echasnovski/mini.icons" }, -- if you use standalone mini plugins
  --   -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
  --   config = function()
  --     require("render-markdown").setup({
  --       bullet = {
  --         -- Turn on / off list bullet rendering
  --         enabled = false,
  --       },
  --       checkbox = {
  --         -- Turn on / off checkbox state rendering
  --         enabled = false,
  --       },
  --     })
  --   end,
  -- },

  -- {
  --   "nvim-treesitter/nvim-treesitter",
  --   opts = { ensure_installed = { "norg" } },
  -- },
  -- {
  --   "nvim-neorg/neorg",
  --   lazy = false, -- Disable lazy loading as some `lazy.nvim` distributions set `lazy = true` by default
  --   version = "*", -- Pin Neorg to the latest stable release
  --   config = function()
  --     require("neorg").setup({
  --       load = {
  --         ["core.defaults"] = {},
  --         ["core.concealer"] = {},
  --         ["core.dirman"] = {
  --           config = {
  --             workspaces = {
  --               notes = "~/notes",
  --             },
  --             default_workspace = "notes",
  --             autodetect = true,
  --             autochdir = true,
  --           },
  --         },
  --         -- ["core.norg.completion"] = {
  --         --   config = {
  --         --     engine = "nvim-cmp",
  --         --   },
  --         -- },
  --       },
  --     })
  --
  --     vim.wo.foldlevel = 99
  --     vim.wo.conceallevel = 2
  --   end,
  -- },
}
