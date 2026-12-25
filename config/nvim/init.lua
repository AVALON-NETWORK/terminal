-- ~/.config/nvim/init.lua installé par terminal.sh (AVALON NETWORK)
-- Extensions : mini.nvim, épinglé et posé par terminal.sh dans
-- ~/.local/share/nvim/site/pack/terminal/start/ : rien n'est téléchargé ici.
-- Espace est la touche <Leader> ; appuie dessus et attends pour voir la liste.

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Réglages -------------------------------------------------------------------
local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = 'yes'
o.mouse = 'a'
o.ignorecase = true
o.smartcase = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.smartindent = true
o.scrolloff = 5
o.sidescrolloff = 5
o.splitbelow = true
o.splitright = true
o.undofile = true
o.updatetime = 250
o.timeoutlen = 400
o.showmode = false
o.list = true
o.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
if vim.env.COLORTERM == 'truecolor' or vim.env.COLORTERM == '24bit' then
  o.termguicolors = true
end

local groupe = vim.api.nvim_create_augroup('terminal', { clear = true })
vim.api.nvim_create_autocmd('FileType', {
  group = groupe,
  pattern = { 'yaml', 'json', 'html', 'css', 'javascript', 'typescript', 'lua' },
  callback = function() vim.opt_local.shiftwidth, vim.opt_local.tabstop, vim.opt_local.softtabstop = 2, 2, 2 end,
})
vim.api.nvim_create_autocmd('FileType', {
  group = groupe,
  pattern = 'make',
  callback = function() vim.opt_local.expandtab = false end,
})
-- Bref surlignage de ce qui vient d'être copié.
vim.api.nvim_create_autocmd('TextYankPost', {
  group = groupe,
  callback = function() (vim.hl or vim.highlight).on_yank({ timeout = 200 }) end,
})
-- Reprendre là où le fichier a été quitté.
vim.api.nvim_create_autocmd('BufReadPost', {
  group = groupe,
  callback = function(args)
    local marque = vim.api.nvim_buf_get_mark(args.buf, '"')
    if marque[1] > 1 and marque[1] <= vim.api.nvim_buf_line_count(args.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, marque)
    end
  end,
})

-- Le thème par défaut de Neovim 0.10 est soigné ; avant, habamax.
if vim.fn.has('nvim-0.10') == 0 then pcall(vim.cmd.colorscheme, 'habamax') end

local map = function(touches, action, description, modes)
  vim.keymap.set(modes or 'n', touches, action, { desc = description })
end
map('<Leader><Space>', '<Cmd>nohlsearch<CR>', 'Effacer la recherche')
map('<Leader>w', '<Cmd>write<CR>', 'Enregistrer')
map('<Leader>q', '<Cmd>quit<CR>', 'Fermer la fenêtre')

-- Extensions (mini.nvim) -----------------------------------------------------
if not pcall(require, 'mini.statusline') then return end

require('mini.statusline').setup({ use_icons = false })
-- Sans icônes : celles de mini.files et de mini.pick sont des glyphes « Nerd
-- Font », que la police du poste n'a pas forcément (des carrés à la place).
require('mini.files').setup({ content = { prefix = function() end } })
local pick = require('mini.pick')
pick.setup({ source = { show = pick.default_show } })
require('mini.extra').setup()
require('mini.diff').setup()
require('mini.git').setup()
require('mini.completion').setup()
require('mini.pairs').setup()
require('mini.surround').setup()
require('mini.comment').setup()
require('mini.cursorword').setup()
require('mini.trailspace').setup()
require('mini.notify').setup()
vim.notify = require('mini.notify').make_notify()

local extra = require('mini.extra')
map('<Leader>e', function() require('mini.files').open(vim.api.nvim_buf_get_name(0)) end, 'Explorateur de fichiers')
map('<Leader>E', function() require('mini.files').open() end, 'Explorateur (dossier courant)')
map('<Leader>f', pick.builtin.files, 'Chercher un fichier')
map('<Leader>/', pick.builtin.grep_live, 'Chercher dans les fichiers')
map('<Leader>b', pick.builtin.buffers, 'Tampons ouverts')
map('<Leader>h', pick.builtin.help, 'Aide')
map('<Leader>r', pick.builtin.resume, 'Reprendre la dernière recherche')
map('<Leader>o', extra.pickers.oldfiles, 'Fichiers récents')
map('<Leader>d', extra.pickers.diagnostic, 'Diagnostics')
map('<Leader>gd', require('mini.diff').toggle_overlay, 'git : différences en surimpression')
map('<Leader>gc', extra.pickers.git_commits, 'git : commits')
map('<Leader>gh', extra.pickers.git_hunks, 'git : modifications')
map('<Leader>t', require('mini.trailspace').trim, 'Retirer les espaces de fin de ligne')

-- Aide des raccourcis : la liste s'affiche après un temps d'arrêt.
local clue = require('mini.clue')
clue.setup({
  triggers = {
    { mode = 'n', keys = '<Leader>' }, { mode = 'x', keys = '<Leader>' },
    { mode = 'n', keys = 'g' }, { mode = 'x', keys = 'g' },
    { mode = 'n', keys = "'" }, { mode = 'n', keys = '`' },
    { mode = 'n', keys = '"' }, { mode = 'x', keys = '"' },
    { mode = 'i', keys = '<C-r>' }, { mode = 'c', keys = '<C-r>' },
    { mode = 'n', keys = '<C-w>' }, { mode = 'n', keys = 'z' }, { mode = 'x', keys = 'z' },
  },
  clues = {
    clue.gen_clues.builtin_completion(), clue.gen_clues.g(), clue.gen_clues.marks(),
    clue.gen_clues.registers(), clue.gen_clues.windows(), clue.gen_clues.z(),
    { mode = 'n', keys = '<Leader>g', desc = '+git' },
  },
  window = { delay = 300 },
})
