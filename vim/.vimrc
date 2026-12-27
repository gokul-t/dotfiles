set nocompatible
let mapleader=' '
let maplocalleader='\'
set cursorline
set number relativenumber
set noerrorbells
set visualbell
set laststatus=2
set showmode
set splitbelow splitright
if (has('clipboard') || has('clipboard_provider')) && !exists('$SSH_CONNECTION')
  set clipboard=unnamedplus
endif
set incsearch
set ignorecase
set smartcase
set showmatch
syntax on
set encoding=utf-8
set formatoptions=jcroqlnt
set hidden
set confirm
set smartindent
set tabstop=2
set shiftwidth=2
set softtabstop=2
set expandtab
set shiftround
set scrolloff=4
set sidescrolloff=8
set wrap linebreak breakindent
set noswapfile
set signcolumn=yes
set mouse=a
set timeoutlen=300
set wildmode=longest:full,full
set showcmd
set wildmenu
set background=dark
if has('termguicolors')
  set termguicolors
endif
silent! colorscheme catppuccin_mocha
highlight Normal guibg=NONE ctermbg=NONE
highlight NonText guibg=NONE ctermbg=NONE
highlight EndOfBuffer guibg=NONE ctermbg=NONE

" Shared LazyVim navigation and editing keys.
nnoremap <expr> j v:count == 0 ? 'gj' : 'j'
nnoremap <expr> k v:count == 0 ? 'gk' : 'k'
xnoremap <expr> j v:count == 0 ? 'gj' : 'j'
xnoremap <expr> k v:count == 0 ? 'gk' : 'k'
nnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
nnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
xnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
xnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
nnoremap <C-d> <C-d>zz
nnoremap <C-u> <C-u>zz
nnoremap n nzzzv
nnoremap N Nzzzv
nnoremap <silent> <Esc> :nohlsearch<CR><Esc>
xnoremap <leader>P "_dP
xnoremap > >gv
xnoremap < <gv

nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nnoremap <M-h> :vertical resize -2<CR>
nnoremap <M-j> :resize +2<CR>
nnoremap <M-k> :resize -2<CR>
nnoremap <M-l> :vertical resize +2<CR>
nnoremap <C-Up> :resize +2<CR>
nnoremap <C-Down> :resize -2<CR>
nnoremap <C-Left> :vertical resize -2<CR>
nnoremap <C-Right> :vertical resize +2<CR>
nnoremap <leader>- <C-w>s
nnoremap <leader><Bar> <C-w>v
nnoremap <leader>wd <C-w>c

nnoremap <S-h> :bprevious<CR>
nnoremap <S-l> :bnext<CR>
nnoremap [b :bprevious<CR>
nnoremap ]b :bnext<CR>
nnoremap <leader>bb :edit #<CR>
nnoremap <leader>` :edit #<CR>
nnoremap <leader>bD :bdelete<CR>
nnoremap <leader>fn :enew<CR>
nnoremap <leader>qq :qa<CR>
nnoremap [q :cprevious<CR>
nnoremap ]q :cnext<CR>
nnoremap <leader>us :setlocal spell!<CR>
nnoremap <leader>uw :setlocal wrap!<CR>
nnoremap <leader>uL :setlocal relativenumber!<CR>
nnoremap <leader><Tab>l :tablast<CR>
nnoremap <leader><Tab>o :tabonly<CR>
nnoremap <leader><Tab>f :tabfirst<CR>
nnoremap <leader><Tab><Tab> :tabnew<CR>
nnoremap <leader><Tab>] :tabnext<CR>
nnoremap <leader><Tab>d :tabclose<CR>
nnoremap <leader><Tab>[ :tabprevious<CR>
nnoremap <C-s> :update<CR><Esc>
inoremap <C-s> <C-o>:update<CR><Esc>
xnoremap <C-s> <C-c>:update<CR><Esc>

inoremap ( ()<ESC>hli
inoremap { {}<ESC>hli
inoremap [ []<ESC>hli
inoremap ' ''<ESC>hli
inoremap " ""<ESC>hli
inoremap ` ``<ESC>hli

filetype on
filetype plugin on
filetype plugin indent on

augroup UserJavaIndent
  autocmd!
  autocmd FileType java if empty(filter(copy(get(b:, 'editorconfig', {})), 'index(["indent_size", "indent_style", "tab_width"], v:key) >= 0')) | setlocal expandtab tabstop=4 shiftwidth=4 softtabstop=4 | endif
augroup END
