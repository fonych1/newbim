return { -- Parsers and queries for Neovim's built-in treesitter features
  'nvim-treesitter/nvim-treesitter',
  branch = 'main', -- `master` is frozen at Neovim 0.11 and breaks on 0.12
  lazy = false, -- the `main` branch does not support lazy-loading
  build = ':TSUpdate',
  config = function()
    -- [[ Configure Treesitter ]] See `:help nvim-treesitter`
    local ts = require 'nvim-treesitter'

    ts.setup {
      install_dir = vim.fn.stdpath 'data' .. '/site',
    }

    ts.install {
      'bash',
      'c',
      'html',
      'lua',
      'markdown',
      'markdown_inline',
      'vim',
      'vimdoc',
      'python',
      'javascript',
      'rust',
      'go',
      'gomod',
      'gowork',
      'gosum',
    }

    -- Highlighting and indentation are no longer plugin options: they are Neovim
    -- features that we enable per buffer. Installing a missing parser here also
    -- replaces the old `auto_install`.
    local function to_set(list)
      local set = {}
      for _, item in ipairs(list) do
        set[item] = true
      end
      return set
    end

    local installed, available ---@type table<string, true>?, table<string, true>?

    local function enable(buf)
      if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf) then
        return
      end
      -- treesitter indentation is still experimental; drop this line if it misbehaves
      vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end

    vim.api.nvim_create_autocmd('FileType', {
      desc = 'Enable treesitter highlighting and indentation',
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match)
        if not lang then
          return
        end

        installed = installed or to_set(ts.get_installed 'parsers')
        if installed[lang] then
          enable(args.buf)
          return
        end

        -- `get_lang` falls back to the filetype itself, so check before installing
        available = available or to_set(ts.get_available())
        if not available[lang] then
          return
        end

        ts.install(lang):await(function(err)
          if err then
            return
          end
          installed[lang] = true
          vim.schedule(function()
            enable(args.buf)
          end)
        end)
      end,
    })
  end,
}
