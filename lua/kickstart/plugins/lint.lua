---@module 'lazy'
---@type LazySpec
return {

  { -- Linting
    'mfussenegger/nvim-lint',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local lint = require 'lint'
      lint.linters_by_ft = {
        markdown = { 'markdownlint' },
        python = { 'ruff' },
        sh = { 'shellcheck' },
        bash = { 'shellcheck' },
        sql = { 'sqlfluff' },
      }

      -- Disabled markdownlint rules:
      --   MD013 line length: rendered Markdown ignores single line breaks, and hard wrapping
      --         makes diffs noisy. Long lines are soft-wrapped via 'linebreak'.
      --   MD022 blank lines around headings
      --   MD032 blank lines around lists
      --   MD040 language tag on fenced code blocks
      lint.linters.markdownlint.args = { '--disable', 'MD013', 'MD022', 'MD032', 'MD040', '--stdin' }

      -- To allow other plugins to add linters to require('lint').linters_by_ft,
      -- instead set linters_by_ft like this:
      -- lint.linters_by_ft = lint.linters_by_ft or {}
      -- lint.linters_by_ft['markdown'] = { 'markdownlint' }
      --
      -- However, note that this will enable a set of default linters,
      -- which will cause errors unless these tools are available:
      -- {
      --   clojure = { "clj-kondo" },
      --   dockerfile = { "hadolint" },
      --   inko = { "inko" },
      --   janet = { "janet" },
      --   json = { "jsonlint" },
      --   markdown = { "vale" },
      --   rst = { "vale" },
      --   ruby = { "ruby" },
      --   terraform = { "tflint" },
      --   text = { "vale" }
      -- }
      --
      -- You can disable the default linters by setting their filetypes to nil:
      -- lint.linters_by_ft['clojure'] = nil
      -- lint.linters_by_ft['dockerfile'] = nil
      -- lint.linters_by_ft['inko'] = nil
      -- lint.linters_by_ft['janet'] = nil
      -- lint.linters_by_ft['json'] = nil
      -- lint.linters_by_ft['markdown'] = nil
      -- lint.linters_by_ft['rst'] = nil
      -- lint.linters_by_ft['ruby'] = nil
      -- lint.linters_by_ft['terraform'] = nil
      -- lint.linters_by_ft['text'] = nil

      -- Create autocommand which carries out the actual linting
      -- on the specified events.
      -- NOTE: markdownlint is off by default; toggle it globally with <leader>tl.
      vim.g.markdownlint_enabled = false

      local function should_lint()
        -- Only run the linter in buffers that you can modify in order to
        -- avoid superfluous noise, notably within the handy LSP pop-ups that
        -- describe the hovered symbol using Markdown.
        if not vim.bo.modifiable then return false end
        if vim.bo.filetype == 'markdown' and not vim.g.markdownlint_enabled then return false end
        return true
      end

      local lint_augroup = vim.api.nvim_create_augroup('lint', { clear = true })
      vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
        group = lint_augroup,
        callback = function()
          if should_lint() then lint.try_lint() end
        end,
      })

      vim.keymap.set('n', '<leader>tl', function()
        vim.g.markdownlint_enabled = not vim.g.markdownlint_enabled
        if vim.g.markdownlint_enabled then
          if should_lint() then lint.try_lint() end
        else
          -- Clear existing markdownlint diagnostics in all buffers
          vim.diagnostic.reset(lint.get_namespace 'markdownlint')
        end
        vim.notify('markdownlint ' .. (vim.g.markdownlint_enabled and 'enabled' or 'disabled'))
      end, { desc = '[T]oggle markdown [L]int' })
    end,
  },
}
