" vimrc minimal : aucun greffon n'est nécessaire, Vim 8.2 suffit.
"
" Pensé pour Python : linter, tests, mise en forme. Chaque réglage porte un numéro ;
" entre parenthèses, le greffon dont il reprend l'idée.

set nocompatible encoding=utf-8
scriptencoding utf-8
filetype plugin indent on
syntax enable
let mapleader = ' '
let s:depot = fnamemodify(resolve(expand('<sfile>:p')), ':h')

augroup vimrc
  autocmd!
augroup END

" =============================================================================
" A. BASE
" =============================================================================

" 1. Aucun fichier de sauvegarde ou d'échange (.swp) à côté du code
set nobackup nowritebackup noswapfile

" 2. Recherche au fil de la frappe
set incsearch

" 3. Ligne de commande : menu des choix, commande en cours visible
set wildmenu showcmd history=50

" 4. Indentation de 2 espaces, jamais de tabulation (4 en Python, voir 20)
set tabstop=2 shiftwidth=2 expandtab autoindent backspace=2

" 5. Souris, y compris au-delà de la colonne 223
set mouse=nicr
if !has('nvim') | set ttymouse=sgr | endif

" 6. Relit un fichier modifié hors de Vim, par git par exemple (vim-autoread)
set autoread
autocmd vimrc FocusGained,BufEnter * if empty(getcmdwintype()) | silent! checktime | endif

" 7. Crée le dossier manquant à l'enregistrement (vim-mkdir)
autocmd vimrc BufWritePre * if expand('<afile>') !~# '://' | call mkdir(expand('<afile>:p:h'), 'p') | endif

" 8. % saute aussi entre les balises et les mots qui vont par paire (matchit)
silent! packadd! matchit

" 9. Plis ouverts à l'ouverture ; index de symboles dans .git/tags
set foldlevelstart=9 tags+=.git/tags

" 10. Markdown : 80 colonnes, sans coloration
autocmd vimrc FileType markdown setlocal textwidth=80 syntax=

" =============================================================================
" B. APPARENCE
" =============================================================================

" 11. Couleurs : un fichier par thème dans vim/colors. Pour en essayer un autre :
"     :colorscheme puis Tab
" 12. Fond transparent : l'image de Ghostty reste visible (vim/autoload/palette.vim)
" 13. Sélection, menus, différences et onglets : au même endroit, communs aux thèmes
set t_Co=256
if stridx(&runtimepath, s:depot . '/vim,') < 0 | let &runtimepath = s:depot . '/vim,' . &runtimepath | endif
colorscheme braise

" 14. Numéros de ligne ; bords de fenêtre discrets
set number numberwidth=4 fillchars=vert:.

" 15. Bandes d'indentation alternées sur deux gris (vim-indent-guides), et
"     tabulations visibles
set list listchars=tab:»·,trail:·
function! s:Indentation() abort
  for bande in get(w:, 'bandes', []) | silent! call matchdelete(bande) | endfor
  let w:bandes = []
  if !empty(&buftype) || &diff | return | endif
  for niveau in range(20)
    let debut = niveau * shiftwidth() + 1
    call add(w:bandes, matchadd(niveau % 2 ? 'IndentPair' : 'IndentImpair',
          \ '^\s*\%' . debut . 'v\zs\s*\%' . (debut + shiftwidth()) . 'v', -1))
  endfor
endfunction
autocmd vimrc FileType,BufWinEnter,WinEnter * call s:Indentation()

" 16. Espaces de fin de ligne en rouge, sauf pendant la frappe
autocmd vimrc BufWinEnter,InsertLeave * execute 'match' empty(&buftype) ? 'ExtraWhitespace /\s\+$/' : 'none'
autocmd vimrc InsertEnter * match ExtraWhitespace /\s\+\%#\@<!$/
autocmd vimrc TerminalWinOpen * setlocal nolist nonumber | match none

" 17. Barre d'état aux couleurs de bubblegum (vim-airline) :
"     mode, branche git, fichier, défauts Python, type, position
"     (les flèches et l'icône de git viennent de la police : install_font.sh)
set laststatus=2 noshowmode

function! BarreEtat() abort
  if g:statusline_winid != win_getid() | return ' %f %m%=%l:%c ' | endif
  let m = mode()
  let [lettre, nom] = m =~# '[iR]' ? (m ==# 'R' ? ['r', 'REMPLACE'] : ['i', 'INSERTION'])
        \ : m =~# "[vV\<C-v>]" ? ['v', 'VISUEL'] : m ==# 'c' ? ['n', 'COMMANDE'] : ['n', 'NORMAL']
  let branche = get(b:, 'branche', '')
  let [droite, gauche, git] = ["\ue0b0", "\ue0b2", "\ue0a0"]
  return '%#Mode_' . lettre . '# ' . nom . (&paste ? ' COLLER' : '') . ' %#ModeA_' . lettre . '#' . droite
        \ . '%#Branche#' . (empty(branche) ? '' : ' ' . git . ' ' . branche) . ' %#BrancheA#' . droite
        \ . '%#ModeC_' . lettre . '# %f %m%r%=' . get(b:, 'lint_bilan', '') . ' %{&filetype} '
        \ . '%#BrancheA#' . gauche . '%#Branche# %p%% %#ModeA_' . lettre . '#' . gauche . '%#Mode_' . lettre . '# %l:%c '
endfunction
set statusline=%!BarreEtat()
autocmd vimrc BufEnter,FocusGained * let b:branche = get(systemlist(
      \ 'git -C ' . shellescape(expand('%:p:h')) . ' branch --show-current 2>/dev/null'), 0, '')

" 18. Onglets toujours visibles et numérotés : +[1]fichier (taboo)
set showtabline=2
function! BarreOnglets() abort
  let s = ''
  for i in range(1, tabpagenr('$'))
    let tampon = tabpagebuflist(i)[tabpagewinnr(i) - 1]
    let nom = fnamemodify(bufname(tampon), ':t')
    let s .= (i == tabpagenr() ? '%#TabLineSel#' : '%#TabLine#') . '%' . i . 'T'
          \ . (getbufvar(tampon, '&modified') ? '+' : '') . '[' . i . ']' . (empty(nom) ? 'sans nom' : nom) . ' '
  endfor
  return s . '%#TabLineFill#%T'
endfunction
set tabline=%!BarreOnglets()

" =============================================================================
" C. PYTHON
" =============================================================================

" 19. Enlève les espaces de fin de ligne à l'enregistrement (comme en Ruby)
autocmd vimrc BufWritePre *.py call s:SansBouger('silent! %s/\s\+$//e')

" 20. Indentation de 4 espaces, repère à 88 colonnes (limite de black et ruff)
autocmd vimrc FileType python setlocal tabstop=4 shiftwidth=4 expandtab colorcolumn=89

" 21. Linter à l'ouverture et à l'enregistrement, sans bloquer Vim (ALE) : le
"     premier trouvé parmi ruff, flake8 et pylint ; sinon Python vérifie au moins
"     la syntaxe. 🔴 erreur, 🟠 avertissement ; le message s'affiche en bas.
"     (🟠 et non ⚠️, qui décale l'affichage dans tmux.)
" 22. <espace>l : liste des défauts du fichier
let s:linters = [
      \ ['ruff', 'check', '--quiet', '--output-format=concise'],
      \ ['flake8'],
      \ ['pylint', '--score=n', '--msg-template={path}:{line}:{column}: {msg_id} {msg}'],
      \ ['python3', '-c', join(['import ast, sys', 'f = sys.argv[1]',
      \   'try: ast.parse(open(f, encoding="utf-8").read(), f)',
      \   'except SyntaxError as e: print("%s:%d:%d: E999 %s" % (f, e.lineno or 1, e.offset or 1, e.msg))'], "\n")]]
call sign_define([{'name': 'LintErreur', 'text': '🔴'}, {'name': 'LintAlerte', 'text': '🟠'}])

function! s:Linter() abort
  let linters = filter(copy(s:linters), 'executable(v:val[0])')
  if !exists('*job_start') || empty(linters) || !filereadable(expand('%:p')) | return | endif
  call job_start(linters[0] + [expand('%:p')],
        \ {'err_io': 'null', 'close_cb': function('s:LinterFini', [bufnr('%')])})
endfunction

function! s:LinterFini(tampon, canal) abort
  let lignes = []
  while ch_status(a:canal, {'part': 'out'}) ==# 'buffered' | call add(lignes, ch_read(a:canal)) | endwhile
  if !bufexists(a:tampon) | return | endif
  let defauts = filter(getqflist({'lines': lignes, 'efm': '%f:%l:%c: %m,%-G%.%#'}).items, 'v:val.valid')
  let [messages, erreurs] = [{}, 0]
  call sign_unplace('lint', {'buffer': a:tampon})
  for d in defauts
    let d.type = d.text =~# '\v^(E9\d\d|E\d{4}|F[78]\d\d|F\d{4}|SyntaxError|invalid-syntax)' ? 'E' : 'W'
    let erreurs += d.type ==# 'E'
    let messages[d.lnum] = get(messages, d.lnum, '') . (has_key(messages, d.lnum) ? ' | ' : '') . d.text
    call sign_place(0, 'lint', d.type ==# 'E' ? 'LintErreur' : 'LintAlerte', a:tampon,
          \ {'lnum': d.lnum, 'priority': d.type ==# 'E' ? 20 : 10})
  endfor
  let alertes = len(defauts) - erreurs
  call setbufvar(a:tampon, 'lint', messages)
  call setbufvar(a:tampon, 'lint_bilan', (erreurs ? '🔴' . erreurs . ' ' : '') . (alertes ? '🟠' . alertes . ' ' : ''))
  if bufwinid(a:tampon) > 0 | call setloclist(bufwinid(a:tampon), defauts) | endif
  redrawstatus!
endfunction

function! s:LinterMessage() abort
  let message = get(get(b:, 'lint', {}), line('.'), '')
  if !empty(message) | echo strcharpart(message, 0, &columns - 15)
  elseif get(b:, 'lint_affiche', 0) | echo '' | endif
  let b:lint_affiche = !empty(message)
endfunction

autocmd vimrc BufWinEnter,BufWritePost *.py call s:Linter()
autocmd vimrc CursorMoved *.py call s:LinterMessage()
nnoremap <silent> <leader>l :call <SID>Basculer('l')<CR>

" 23. <espace>g : remet le fichier en forme, avec ruff ou black en Python
function! s:Formater() abort
  let outil = &filetype !=# 'python' ? '' : executable('ruff') ? 'ruff format -' : executable('black') ? 'black -q -' : 'aucun'
  if outil ==# 'aucun' | echo 'Ni ruff ni black : fichier inchangé' | return | endif
  if empty(outil) | call s:SansBouger('normal! gg=G') | return | endif
  let lignes = systemlist(outil, getline(1, '$'))
  if v:shell_error | echo 'Mise en forme impossible : corrigez d''abord la syntaxe' | return | endif
  let vue = winsaveview()
  silent! call deletebufline('%', len(lignes) + 1, '$')
  call setline(1, lignes)
  call winrestview(vue)
endfunction
nnoremap <silent> <leader>g :call <SID>Formater()<CR>

" 24. <espace>e : teste le fichier avec pytest, en bas de l'écran ;
"     <espace>ef : seulement le test sous le curseur
" 25. <espace>r : exécute le fichier
function! s:Lancer(...) abort
  update
  let fichier = expand('%:p')
  botright call term_start(['python3'] + (a:1 ==# 'fichier' ? [] : ['-m', 'pytest']) + [fichier]
        \ + (a:1 ==# 'un test' ? ['-k', matchstr(getline(search('^\s*\(async \)\?def test', 'bcnW')), 'def \zs\w\+')] : []),
        \ {'term_rows': 15, 'term_name': a:1 . ' : ' . fnamemodify(fichier, ':t')})
endfunction
autocmd vimrc FileType python nnoremap <buffer> <silent> <leader>e  :call <SID>Lancer('tests')<CR>
autocmd vimrc FileType python nnoremap <buffer> <silent> <leader>ef :call <SID>Lancer('un test')<CR>
autocmd vimrc FileType python nnoremap <buffer> <silent> <leader>r  :call <SID>Lancer('fichier')<CR>

" 26. Ctrl+N et Ctrl+U : méthode suivante, précédente
map <C-n> ]m
map <C-u> [m

" 27. Déjà dans Vim, rien à régler : K affiche la documentation Python du mot,
"     Ctrl+X Ctrl+O complète les modules importés

" =============================================================================
" D. RACCOURCIS
" =============================================================================

" 28. ♥ ou F12 : enregistrer, même pendant la frappe. <espace>q : quitter
noremap  ♥     <Esc>:w<CR>
inoremap ♥     <Esc>:w<CR>
noremap  <F12> <Esc>:w<CR>
inoremap <F12> <Esc>:w<CR>
noremap  <leader>q <Esc>:q<CR>

" 29. é : fin de ligne. à : sélection de lignes. ù ou † : changer le mot
noremap  é $
noremap  à V
nnoremap ù cw
nnoremap † cw

" 30. Pendant la frappe : † et ù parcourent les complétions, ii ouvre une ligne
inoremap † <C-n>
inoremap ù <C-p>
inoremap ii <Esc>o

" 31. ✔ ou ✓ : explorateur de fichiers à gauche (NERDTree, ici celui de Vim).
"     <espace>w : l'ouvrir sur le dossier du fichier
let g:netrw_banner = 0
let g:netrw_liststyle = 3
let g:netrw_winsize = 25
let g:netrw_browse_split = 4
let g:netrw_altv = 1
noremap  <silent> ✔ :Lexplore<CR>
noremap  <silent> ✓ :Lexplore<CR>
inoremap <silent> ✔ <Esc>:Lexplore<CR>
inoremap <silent> ✓ <Esc>:Lexplore<CR>
nnoremap <silent> <leader>w :Lexplore %:p:h<CR>

" 32. <espace>a : ouvrir un fichier avec fzf et un aperçu ; <espace>s : dans une
"     fenêtre à côté ; <espace>é : dans un onglet. Sans fzf : complétion de Vim
for s:f in ['/usr/share/doc/fzf/examples/fzf.vim', '/usr/share/vim/vimfiles/plugin/fzf.vim',
      \ expand('~/.fzf/plugin/fzf.vim'), '/opt/homebrew/opt/fzf/plugin/fzf.vim']
  if filereadable(s:f) | execute 'source' s:f | break | endif
endfor
let s:ignores = ['.git', '__pycache__', '.venv', 'venv', 'node_modules', 'tmp', 'coverage',
      \ '.pytest_cache', '.ruff_cache', '.mypy_cache']
function! s:Fichiers(ouvrir) abort
  if exists(':FZF') != 2 || !executable('fzf')
    set path=.,**
    return feedkeys(':' . get({'vsplit': 'vert sfind ', 'tabedit': 'tabfind '}, a:ouvrir, 'find '), 'n')
  endif
  let apercu = executable('bat') ? 'bat --color=always --style=numbers {}'
        \ : executable('batcat') ? 'batcat --color=always --style=numbers {}' : 'cat {}'
  call fzf#run(fzf#wrap({'sink': a:ouvrir, 'options': ['--preview', apercu],
        \ 'source': 'find . -type d \( -name ' . join(s:ignores, ' -o -name ') . ' \) -prune -o -type f -print | sed "s|^\./||"'}))
endfunction
nnoremap <silent> <leader>a :call <SID>Fichiers('edit')<CR>
nnoremap <silent> <leader>s :call <SID>Fichiers('vsplit')<CR>
nnoremap <silent> <leader>é :call <SID>Fichiers('tabedit')<CR>

" 33. <espace>i : cherche le mot, ou la sélection, dans tout le projet (CtrlSF)
" 34. è : affiche ou masque la liste des résultats
function! s:Chercher(texte) abort
  let commande = executable('rg') ? 'rg --vimgrep --smart-case --fixed-strings -- '
        \ : 'grep -rnIF ' . join(map(copy(s:ignores), '"--exclude-dir=" . v:val')) . ' -- '
  let lignes = systemlist(commande . shellescape(a:texte) . ' .')
  call setqflist([], ' ', {'title': 'Recherche : ' . a:texte, 'lines': lignes, 'efm': '%f:%l:%c:%m,%f:%l:%m'})
  if empty(lignes) | cclose | echo 'Aucun résultat pour « ' . a:texte . ' »' | else | botright copen | endif
endfunction
function! s:Basculer(liste) abort
  let ouverte = filter(getwininfo(), a:liste ==# 'l' ? 'v:val.loclist' : 'v:val.quickfix && !v:val.loclist')
  if !empty(ouverte) | execute a:liste . 'close'
  elseif a:liste ==# 'l' && empty(getloclist(0)) | echo 'Aucun défaut'
  else | execute 'botright' a:liste . 'open' | endif
endfunction
nnoremap <silent> <leader>i :call <SID>Chercher(expand('<cword>'))<CR>
xnoremap <silent> <leader>i y:call <SID>Chercher(@")<CR>
nnoremap <silent> è :call <SID>Basculer('c')<CR>

" 35. // : chercher la sélection. <espace>sr : la remplacer partout, en confirmant
xnoremap // y/\V<C-r>=escape(@", '/\')<CR><CR>
xnoremap <leader>sr y:%s/\V<C-r>=escape(@", '/\')<CR>//gc<Left><Left><Left>

" 36. gc : commenter la sélection ou un mouvement, gcc : la ligne (vim-commentary)
function! s:Commenter(type) abort
  let [debut, fin] = a:type ==# 'visuel' ? [line("'<"), line("'>")] : [line("'["), line("']")]
  let signe = trim(split(empty(&commentstring) ? '# %s' : &commentstring, '%s')[0])
  let lignes = filter(getline(debut, fin), 'v:val =~# "\\S"')
  let commentees = empty(filter(copy(lignes), {_, l -> stridx(trim(l), signe) != 0}))
  let marge = min(map(copy(lignes), {_, l -> len(matchstr(l, '^\s*'))}))
  for n in range(debut, fin)
    let l = getline(n)
    if l !~# '\S' | continue | endif
    call setline(n, commentees ? substitute(l, '\V' . escape(signe, '\') . '\m \?', '', '')
          \ : strpart(l, 0, marge) . signe . ' ' . strpart(l, marge))
  endfor
endfunction
nnoremap <silent> gc  :set operatorfunc=<SID>Commenter<CR>g@
nnoremap <silent> gcc :set operatorfunc=<SID>Commenter<CR>g@_
xnoremap <silent> gc  :<C-u>call <SID>Commenter('visuel')<CR>

" 37. <espace>y : envoie la dernière copie dans le presse-papiers
function! s:PressePapiers() abort
  for outil in [['wl-copy', ''], ['xclip', ' -selection clipboard'], ['xsel', ' -ib'], ['pbcopy', '']]
    if executable(outil[0]) && (outil[0] !=# 'wl-copy' || !empty($WAYLAND_DISPLAY))
      call system(join(outil, ''), @") | echo 'Copié' | return
    endif
  endfor
  echo 'Aucun outil de presse-papiers : installez xclip'
endfunction
nnoremap <silent> <leader>y :call <SID>PressePapiers()<CR>

" 38. <espace>1 à <espace>9 : onglets. <espace>st : la fenêtre devient un onglet.
"     <espace>n et <espace>p : fenêtre suivante, précédente
for s:i in range(1, 9) | execute 'nnoremap <leader>' . s:i s:i . 'gt' | endfor
nnoremap <leader>st <C-w>T
nnoremap <leader>n  <C-w>w
nnoremap <leader>p  <C-w>p

" 39. Noms à rallonge : <espace>o va après le _ suivant, <espace>x change jusqu'au _
noremap <leader>o f_l
noremap <leader>x ct_

" 40. <espace>cp : changer ce qui est entre parenthèses. <espace>dl : mode collage
nnoremap <leader>cp ci)
nnoremap <leader>dl :set paste!<CR>

" 41. <espace>b : aller à une marque. <espace>tt : aller à la définition (tags)
nnoremap <leader>b  `
nnoremap <leader>tt <C-]>

" 42. <espace>ev : ouvrir ce fichier. <espace>sv : le recharger
nnoremap <leader>ev :vsplit $MYVIMRC<CR>
nnoremap <leader>sv :source $MYVIMRC<CR>

" Exécute une commande sans déplacer le curseur ni perdre la recherche en cours
function! s:SansBouger(commande) abort
  let vue = winsaveview()
  execute 'keeppatterns' a:commande
  call winrestview(vue)
endfunction

" =============================================================================
" E. GREFFONS FACULTATIFS ET RÉGLAGES PRIVÉS
" =============================================================================

" 43. Un greffon autorisé se range dans ~/.vim/pack/greffons/start/ : Vim le charge
"     seul. Si vim-gitgutter est là, il prend ces symboles.
let g:gitgutter_sign_added = '🌱'
let g:gitgutter_sign_modified = '🔸'
let g:gitgutter_sign_removed = '🔺'
let g:gitgutter_sign_modified_removed = '💥'

" 44. custom/after_vimrc : réglages de cette machine, ignorés par git
if filereadable(s:depot . '/custom/after_vimrc') | execute 'source' fnameescape(s:depot . '/custom/after_vimrc') | endif
