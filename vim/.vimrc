set nocompatible
let mapleader=' '
autocmd InsertEnter,InsertLeave * set cul!
set number relativenumber
set noerrorbells
set visualbell
set laststatus=2
set showmode
set splitbelow splitright
set clipboard=unnamedplus
set incsearch
set ignorecase
set smartcase
set showmatch
syntax on
set encoding=utf-8
set formatoptions=tcqrn1
set hidden
set smartindent
set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
set noshiftround
set scrolloff=3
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

imap JJ <ESC>
inoremap ( ()<ESC>hli
inoremap { {}<ESC>hli
inoremap [ []<ESC>hli
inoremap ' ''<ESC>hli
inoremap " ""<ESC>hli
inoremap ` ``<ESC>hli
vnoremap > >gv
vnoremap < <gv

filetype on
filetype plugin on
filetype plugin indent on
