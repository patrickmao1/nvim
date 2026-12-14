vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Disable netrw: it opens a directory browser for `nvim <dir>` before session restore runs (see Sessions).
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Make line numbers default
vim.opt.number = true

-- Enable mouse mode, can be useful for resizing splits for example!
vim.opt.mouse = 'a'

-- Sync clipboard between OS and Neovim.
vim.opt.clipboard = 'unnamedplus'

-- Enable break indent
vim.opt.breakindent = true

-- Save undo history
vim.opt.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Completion menu: show even for one match, don't preselect, show docs in a popup
vim.opt.completeopt = { 'menu', 'menuone', 'noselect', 'popup' }

-- Rounded border on every popup: floating windows (docs, diagnostics, ...) and the completion menu
vim.opt.winborder = 'rounded'
vim.opt.pumborder = 'rounded'

-- Idle time (ms) before CursorHold fires; drives the LSP reference highlight (default 4000 is sluggish)
vim.opt.updatetime = 250

-- Show which line your cursor is on
vim.opt.cursorline = true

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 15

-- Set highlight on search; <Esc> in normal mode clears it and closes popups (hover docs, hunk
-- preview) that would otherwise only close on cursor movement. The window you're in is left alone.
vim.opt.hlsearch = true
vim.keymap.set('n', '<Esc>', function()
  vim.cmd.nohlsearch()
  local current = vim.api.nvim_get_current_win()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if win ~= current and vim.api.nvim_win_get_config(win).relative ~= '' then
      pcall(vim.api.nvim_win_close, win, false)
    end
  end
end, { desc = 'clear search highlight and close popups' })

-- Diagnostic keymaps
vim.keymap.set('n', '[d', vim.diagnostic.goto_prev, { desc = 'Go to previous [D]iagnostic message' })
vim.keymap.set('n', ']d', vim.diagnostic.goto_next, { desc = 'Go to next [D]iagnostic message' })
vim.keymap.set('n', '<leader>ld', vim.diagnostic.open_float, { desc = 'Show diagnostic [E]rror messages' })
vim.keymap.set('n', '<leader>lf', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

--=========================================================================================================
-- Plugin List
-----------------------------------------------------------------------------------------------------------
vim.pack.add({
  { src = "https://github.com/tpope/vim-sleuth" }, -- auto tab width detection
  { src = "https://github.com/neovim/nvim-lspconfig" },
  { src = 'https://github.com/nvim-neo-tree/neo-tree.nvim', version = vim.version.range('3') },
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/MunifTanjim/nui.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
  "https://github.com/shortcuts/no-neck-pain.nvim",
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/rmagatti/auto-session",
  { src = "https://github.com/akinsho/bufferline.nvim",         version = vim.version.range('4') },
  "https://github.com/Mofiqul/vscode.nvim",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/lewis6991/gitsigns.nvim",
  "https://github.com/folke/which-key.nvim",
})
-----------------------------------------------------------------------------------------------------------

-- Dim borders: the background color nudged toward white. Split lines (e.g. around the no-neck-pain
-- panes) 5%, barely visible; popup borders 10%, a touch more. Re-applied on ColorScheme since a
-- colorscheme resets them.
local function lighten(color, amount)
  local out = 0
  for shift = 0, 16, 8 do
    local c = bit.band(bit.rshift(color, shift), 0xFF)
    out = out + bit.lshift(math.floor(c + (0xFF - c) * amount + 0.5), shift)
  end
  return out
end
local function dim_borders()
  local normal_bg = vim.api.nvim_get_hl(0, { name = 'Normal' }).bg or 0
  vim.api.nvim_set_hl(0, 'WinSeparator', { fg = lighten(normal_bg, 0.05) })
  -- FloatBorder: hover docs, diagnostics, hunk preview; PmenuBorder: completion menu
  for _, group in ipairs({ 'FloatBorder', 'PmenuBorder', 'WhichKeyBorder', 'NeoTreeFloatBorder' }) do
    local bg = vim.api.nvim_get_hl(0, { name = group, link = false }).bg -- keep the popup's own bg
    vim.api.nvim_set_hl(0, group, { fg = lighten(normal_bg, 0.10), bg = bg })
  end
end
vim.api.nvim_create_autocmd('ColorScheme', { callback = dim_borders })

-- VS Code Dark Modern look (Dark+ syntax colors)
require('vscode').setup({ style = 'dark' })
vim.cmd.colorscheme('vscode')

--=========================================================================================================
-- Mason: installs the LSP servers and the tree-sitter CLI into ~/.local/share/nvim/mason and puts its
-- bin dir on PATH. Set up before Treesitter, which needs that CLI to build parsers.
-----------------------------------------------------------------------------------------------------------
require("mason").setup()

-- Anything missing is installed in the background at startup (:Mason shows progress).
-- System prerequisites: unzip, a C compiler, python3-venv (basedpyright), go (gopls).
local mason_tools = {
  'tree-sitter-cli',
  'basedpyright',
  'ruff',
  'lua-language-server',
  'typescript-language-server',
  'rust-analyzer',
}
if vim.fn.executable('go') == 1 then
  table.insert(mason_tools, 'gopls') -- built with `go install`, so it needs Go itself
end
local registry = require('mason-registry')
registry.refresh(function()
  for _, name in ipairs(mason_tools) do
    local ok, pkg = pcall(registry.get_package, name)
    if ok and not pkg:is_installed() and not pkg:is_installing() then
      pkg:install()
    end
  end
end)
-----------------------------------------------------------------------------------------------------------

--=========================================================================================================
-- Treesitter: syntax highlighting (parsers are built with the tree-sitter CLI from Mason)
-----------------------------------------------------------------------------------------------------------
require('nvim-treesitter').install({
  'python', 'lua', 'go', 'rust', 'typescript', 'tsx', 'javascript',
  'json', 'toml', 'yaml', 'bash', 'markdown', 'markdown_inline',
})
-- Highlighting isn't automatic; start it for any filetype that has a parser, else keep regex syntax.
vim.api.nvim_create_autocmd('FileType', {
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
-----------------------------------------------------------------------------------------------------------

require('no-neck-pain').setup({
  width = 140,
  autocmds = {
    skipEnteringNoNeckPainBuffer = true, -- side panes are dead space: the cursor can't land in them
  },
  buffers = {
    scratchPad = { enabled = false },
    bo = {
      modifiable = false,
    },
    wo = {
      fillchars = "eob: ",
    }
  },
})

--=========================================================================================================
-- Bufferline: open files as tabs along the top
-----------------------------------------------------------------------------------------------------------
require('bufferline').setup({
  options = {
    always_show_bufferline = true,
  },
})
-- iTerm2 only sends these with Profiles > Keys > "Report keys using CSI u" turned on
vim.keymap.set('n', '<C-,>', '<cmd>BufferLineCyclePrev<cr>', { desc = 'previous buffer tab' })
vim.keymap.set('n', '<C-.>', '<cmd>BufferLineCycleNext<cr>', { desc = 'next buffer tab' })
-----------------------------------------------------------------------------------------------------------

--=========================================================================================================
-- Gitsigns: added/changed/deleted lines marked in the left gutter
-----------------------------------------------------------------------------------------------------------
-- Always reserve the sign column so text doesn't shift when the first sign appears
vim.opt.signcolumn = 'yes'
require('gitsigns').setup({
  preview_config = { border = 'rounded' }, -- match the hover docs and which-key floats
})
vim.keymap.set('n', '<leader>gh', '<cmd>Gitsigns preview_hunk<cr>', { desc = 'preview hunk' })
-----------------------------------------------------------------------------------------------------------

--=========================================================================================================
-- Which-key: popup listing the possible next keys after a prefix (e.g. <leader>, g, [)
-----------------------------------------------------------------------------------------------------------
require('which-key').setup({
  win = { border = 'rounded' }, -- match the hover docs and neo-tree floats
  spec = {
    { '<leader>l', group = 'diagnostics' },
    { '<leader>g', group = 'git' },
  },
})
-----------------------------------------------------------------------------------------------------------

--=========================================================================================================
-- NeoTree
-----------------------------------------------------------------------------------------------------------
require('neo-tree').setup({
  window = {
    position = 'float',
    popup = {
      size = { height = '70%', width = '40%' }, -- default 80% x 50%
    },
    mappings = {
      ['l'] = 'open',
      ['h'] = 'close_node',
    }
  },
  popup_border_style = 'rounded',
  filesystem = {
    -- don't take over `nvim <dir>`; it fights with session restore (see Sessions)
    hijack_netrw_behavior = 'disabled',
  },
})
vim.keymap.set('n', '<leader>o', ':Neotree<cr>', { desc = 'open file tree' })
-----------------------------------------------------------------------------------------------------------


-- Highlight when yanking (copying) text
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.highlight.on_yank()
  end,
})

-- Yank to local clipboard via sending OSC 52 to terminal
vim.g.clipboard = {
  name = "OSC 52",
  copy = {
    ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
    ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
  },
  paste = {
    ["+"] = require("vim.ui.clipboard.osc52").paste("+"),
    ["*"] = require("vim.ui.clipboard.osc52").paste("*"),
  },
}

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      diagnostics = { globals = { "vim" } },
    },
  },
})

vim.lsp.enable({
  "gopls",
  "rust_analyzer",
  "basedpyright",
  "ruff",
  "lua_ls",
  "ts_ls",
})

-- uv workspace: services/* share one .venv at the workspace root, so root on uv.lock/.git
-- rather than the nearest pyproject.toml.
vim.lsp.config("basedpyright", {
  root_markers = { "uv.lock", ".git" },
  before_init = function(_, config)
    local python = (config.root_dir or vim.fn.getcwd()) .. "/.venv/bin/python"
    if vim.uv.fs_stat(python) then
      config.settings.python = { pythonPath = python }
    end
  end,
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff handles imports
      analysis = {
        typeCheckingMode = "basic",
      },
    },
  },
})

vim.lsp.config("ruff", {
  root_markers = { "uv.lock", ".git" },              -- pick up the workspace-root [tool.ruff] config
  on_attach = function(client)
    client.server_capabilities.hoverProvider = false -- basedpyright owns hover
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      -- Autotrigger only fires on the server's trigger characters (e.g. "."), so add letters
      -- to get a menu while typing identifiers.
      local chars = {}
      for c in ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_"):gmatch(".") do
        table.insert(chars, c)
      end
      local provider = client.server_capabilities.completionProvider
      provider.triggerCharacters = vim.list_extend(chars, provider.triggerCharacters or {})
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
    if client and client:supports_method("textDocument/documentHighlight") then
      -- Highlight every reference to the symbol under the cursor (resolved by the server, not text
      -- match) once the cursor rests for 'updatetime'. One group per buffer so clients don't stack.
      local group = vim.api.nvim_create_augroup("lsp_document_highlight_" .. args.buf, { clear = true })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        group = group, buffer = args.buf, callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
        group = group, buffer = args.buf, callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

-- Docs in a bordered float at the cursor. Mapped globally so K never falls back to 'keywordprg'
-- (pydoc for Python), which opens a whole new buffer when no LSP is attached yet.
vim.keymap.set('n', 'K', function()
  vim.lsp.buf.hover({ border = 'rounded', max_width = 100, max_height = 25 })
end, { desc = 'hover docs' })

vim.diagnostic.config({
  virtual_text = true,
  underline = true,
  signs = true,
  update_in_insert = false,
})

-- Auto-format on save using whichever attached LSP supports it.
-- For ruff, apply lint autofixes and import sorting first (matches the select list in pyproject).
local function ruff_code_action(bufnr, kind)
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = "ruff" })[1]
  if not client then
    return
  end
  local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
  params.context = { only = { kind }, diagnostics = {} }
  local res = client:request_sync("textDocument/codeAction", params, 1000, bufnr)
  for _, action in ipairs(res and res.result or {}) do
    if not action.edit then -- ruff returns actions lazily; resolve to get the edit
      local resolved = client:request_sync("codeAction/resolve", action, 1000, bufnr)
      action = resolved and resolved.result or action
    end
    if action.edit then
      vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
    end
  end
end

vim.api.nvim_create_autocmd("BufWritePre", {
  callback = function(args)
    if vim.bo[args.buf].filetype == "python" then
      ruff_code_action(args.buf, "source.fixAll.ruff")
      ruff_code_action(args.buf, "source.organizeImports.ruff")
    end
    vim.lsp.buf.format({ bufnr = args.buf })
  end,
})

--=========================================================================================================
-- Sessions (auto-session): one per directory, restored for `nvim` or `nvim <dir>`, saved on exit
-----------------------------------------------------------------------------------------------------------
vim.opt.sessionoptions = { 'buffers', 'curdir', 'tabpages', 'winsize', 'folds', 'localoptions' }

-- auto-session won't autosave a `nvim <dir>` session unless <dir> is also the cwd, so `vvim` from
-- elsewhere would never create one. cd into it first.
if vim.fn.argc() == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1 then
  vim.cmd.cd(vim.fn.fnameescape(vim.fn.argv(0)))
end

local function enable_no_neck_pain()
  require('no-neck-pain').enable()
end

require('auto-session').setup({
  pre_save_cmds = {
    function()
      -- `:q` on the main window makes no-neck-pain quit nvim, leaving only its side panes.
      -- close_unsupported_windows never closes the last window, so the session would restore an
      -- empty pane; put the last-used file back first and let auto-session close the side panes.
      local wins = vim.api.nvim_list_wins()
      local only_side_panes = vim.iter(wins):all(function(w)
        return vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'no-neck-pain'
      end)
      local files = vim.tbl_filter(function(info)
        return info.listed == 1 and vim.fn.filereadable(info.name) == 1
      end, vim.fn.getbufinfo())
      if only_side_panes and #files > 0 then
        table.sort(files, function(a, b) return a.lastused > b.lastused end)
        vim.api.nvim_open_win(files[1].bufnr, true, { split = 'right', win = wins[1] })
      end
    end,
  },
  -- restoring runs `:only`, which strands no-neck-pain's state, so turn it off first and back on after
  -- (only when enabled: its disable() is async and errors if it was never enabled, e.g. at startup)
  pre_restore_cmds = {
    function()
      if _G.NoNeckPain and _G.NoNeckPain.state and _G.NoNeckPain.state.enabled then
        require('no-neck-pain').disable()
      end
    end,
  },
  post_restore_cmds = { enable_no_neck_pain },
  no_restore_cmds = { enable_no_neck_pain },
})
-----------------------------------------------------------------------------------------------------------
