" Base commune aux thèmes de vim/colors : fond transparent, marges, menus, barre
" d'état, onglets. Un thème ne donne que les couleurs du code.
"
"   call palette#appliquer('nom', {'Statement': 173, …})
"
" Une valeur est une couleur de texte (0 à 255), ou [texte, fond, attribut].

let s:base = {
      \ 'Normal': 188, 'Comment': 244, 'Todo': [251, 'NONE', 'bold'], 'Title': [71, 'NONE', 'bold'],
      \ 'Statement': 188, 'PreProc': 188, 'Function': 222, 'String': 107, 'Constant': 167,
      \ 'Structure': 188, 'Special': 143, 'Type': 180, 'StorageClass': 180, 'Identifier': 180,
      \ 'Delimiter': 246, 'Directory': 186, 'NonText': 237, 'SpecialKey': 238,
      \ 'LineNr': [59, 233], 'SignColumn': 243, 'VertSplit': 237, 'Folded': [145, 236], 'FoldColumn': [59, 234],
      \ 'Pmenu': [145, 236], 'PmenuSel': [232, 255], 'ColorColumn': ['NONE', 235], 'MatchParen': [222, 239, 'bold'],
      \ 'Search': [217, 16, 'underline'], 'Visual': ['NONE', 'NONE', 'reverse'],
      \ 'DiffAdd': [193, 22], 'DiffChange': ['NONE', 235], 'DiffDelete': 237, 'DiffText': [136, 233],
      \ 'Error': [15, 9], 'ErrorMsg': ['NONE', 88], 'WarningMsg': 224, 'ExtraWhitespace': ['NONE', 9],
      \ 'IndentImpair': ['NONE', 234], 'IndentPair': ['NONE', 235],
      \ 'TabLine': [246, 234], 'TabLineSel': [9, 234, 'bold'], 'TabLineFill': 'NONE',
      \ 'StatusLine': [249, 237], 'StatusLineNC': [243, 235], 'Branche': [249, 237], 'BrancheA': [237, 238]}

" Couleur de la barre d'état selon le mode : normal, insertion, visuel, remplacement
let s:modes = {'n': 150, 'i': 222, 'v': 180, 'r': 174}

function! palette#appliquer(nom, couleurs, ...) abort
  set background=dark
  highlight clear
  if exists('g:syntax_on') | syntax reset | endif
  let g:colors_name = a:nom
  for [groupe, valeur] in items(extend(copy(s:base), a:couleurs))
    let [texte, fond, attribut] = type(valeur) == v:t_list ? (valeur + ['NONE'])[:2] : [valeur, 'NONE', 'NONE']
    execute 'highlight' groupe 'term=NONE cterm=' . attribut 'ctermfg=' . texte 'ctermbg=' . fond
  endfor
  highlight! link Operator Structure
  " Le nom d'un décorateur Python prend la couleur de son @
  highlight! link pythonDecoratorName PreProc
  for [mode, couleur] in items(extend(copy(s:modes), a:0 ? a:1 : {}))
    execute 'highlight Mode_'  . mode 'cterm=bold ctermfg=236 ctermbg=' . couleur
    execute 'highlight ModeA_' . mode 'ctermfg=' . couleur 'ctermbg=237'
    execute 'highlight ModeC_' . mode 'ctermfg=' . couleur 'ctermbg=238'
  endfor
endfunction
