-- Counterpart of magic-wand's extedit extension: it opens text from another window as a file in a
-- dedicated nvim (started with `--cmd "let g:mw_extedit_dir='<dir>'"`) and sends it back on the
-- same hotkey. Active only in that instance. For buffers in that folder this sets the window title
-- "mw:edit <id>" (magic-wand reads the id from it), shows the target window in the winbar and
-- saves on every change, so the file always holds what is on screen.
local M = {}

local prefix = 'mw:edit'

-- "<id>.md" only, not "<id>.orig.md"; id = yyyyMMdd-HHmmss with an optional -2, -3 ...
local function session_id(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == '' then return nil end
  local file = vim.fs.normalize(name)
  if vim.fs.dirname(file):lower() ~= vim.fs.normalize(vim.g.mw_extedit_dir):lower() then return nil end
  local base = vim.fs.basename(file)
  return base:match '^(%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d)%.md$' or base:match '^(%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d%-%d+)%.md$'
end

local function read_meta(id)
  local path = vim.fs.joinpath(vim.g.mw_extedit_dir, id .. '.json')
  local ok, meta = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), '\n')) end)
  return ok and type(meta) == 'table' and meta or nil
end

local paste_hint = { cut = 'am Cursor', empty = 'am Cursor', whole = 'ersetzt alles', copy = 'Zwischenablage' }

local function winbar_text(id)
  local meta = read_meta(id)
  local text
  if not meta then
    text = '→ ? (' .. id .. '.json nicht lesbar)'
  elseif meta.mode == 'none' then
    text = '→ kein Ziel (Hotkey kopiert)'
  else
    text = ('→ %s · %s · %s'):format(meta.process or '?', meta.title or '?', paste_hint[meta.mode] or meta.mode or '?')
  end
  -- A literal % (e.g. in the window title) must not start a statusline item.
  return ' ' .. (text:gsub('%%', '%%%%'))
end

local function update(buf, win)
  local id = session_id(buf)
  vim.o.titlestring = id and (prefix .. ' ' .. id) or prefix
  if win and vim.api.nvim_win_get_buf(win) == buf then vim.wo[win].winbar = id and winbar_text(id) or '' end
end

function M.setup()
  if not vim.g.mw_extedit_dir or vim.g.mw_extedit_dir == '' then return end
  vim.o.title = true
  vim.o.titlestring = prefix

  local group = vim.api.nvim_create_augroup('mw_extedit', { clear = true })

  vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWinEnter', 'WinEnter' }, {
    group = group,
    callback = function(args) update(args.buf, vim.api.nvim_get_current_win()) end,
  })

  vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile' }, {
    group = group,
    callback = function(args)
      if not session_id(args.buf) then return end
      local bo = vim.bo[args.buf]
      bo.fileformat = 'unix'
      -- The text goes back as is: no newline added at the end, none taken away.
      bo.fixendofline = false
      if vim.fn.getfsize(args.file) <= 0 then bo.endofline = false end
      bo.modified = false
      -- The .md extension is for highlighting; the text is rarely a Markdown document, so the
      -- linter would complain about every buffer (MD041 first-line heading, MD047 final newline).
      vim.diagnostic.enable(false, { bufnr = args.buf })
    end,
  })

  vim.api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave' }, {
    group = group,
    callback = function(args)
      if session_id(args.buf) and vim.bo[args.buf].modified then
        vim.api.nvim_buf_call(args.buf, function() vim.cmd 'silent! write' end)
      end
    end,
  })
end

return M
