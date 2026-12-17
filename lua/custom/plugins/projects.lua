---@module 'lazy'
---@type LazySpec
return {
  -- Session management: auto-save and restore on open
  {
    'folke/persistence.nvim',
    event = 'BufReadPre',
    opts = {},
    init = function()
      -- Windows without a file (neo-tree, …) cannot be restored; with 'blank' a session saves them
      -- and brings them back as empty file buffers of the same name, which then get swap files.
      vim.opt.sessionoptions:remove 'blank'

      -- persistence saves only on VimLeavePre, which never runs when the terminal window is closed
      -- with nvim inside. Also save when nvim loses focus (switching to another pane or window)
      -- and after writing a file; rarer than BufEnter, so no stutter and fewer transient states.
      vim.api.nvim_create_autocmd({ 'FocusLost', 'BufWritePost' }, {
        group = vim.api.nvim_create_augroup('custom-persistence-autosave', { clear = true }),
        callback = function()
          local p = package.loaded['persistence']
          if not (p and p.active()) then
            return
          end
          -- Same rule as persistence on exit (need = 1): never replace a session with an empty one.
          local files = vim.tbl_filter(function(b)
            return vim.bo[b].buflisted and vim.bo[b].buftype == '' and vim.api.nvim_buf_get_name(b) ~= ''
          end, vim.api.nvim_list_bufs())
          if #files > 0 then
            p.save()
          end
        end,
      })
    end,
    keys = {
      { '<leader>qs', function() require('persistence').load() end, desc = '[Q]uit: restore [S]ession' },
      { '<leader>ql', function() require('persistence').load { last = true } end, desc = '[Q]uit: restore [L]ast session' },
      { '<leader>qd', function() require('persistence').stop() end, desc = "[Q]uit: [D]on't save session" },
    },
  },
}
