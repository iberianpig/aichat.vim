" AIChat filetype plugin
" Enable folding for <think>...</think> blocks

if exists('b:did_ftplugin')
  finish
endif
let b:did_ftplugin = 1

" Set fold method to expression-based folding
setlocal foldmethod=expr
setlocal foldexpr=GetAIChatFold(v:lnum)
setlocal foldtext=GetAIChatFoldText()
setlocal foldenable

" Start with all folds open
setlocal foldlevelstart=99

" Function to determine fold level for each line
function! GetAIChatFold(lnum) abort
  let line = getline(a:lnum)

  " Opening <think> tag starts a fold
  if line =~# '^<think>\s*$'
    return 'a1'
  " Closing </think> tag ends a fold
  elseif line =~# '^</think>\s*$'
    return 's1'
  else
    " Continue current fold level
    return '='
  endif
endfunction

" Function to customize the fold text display
function! GetAIChatFoldText() abort
  let foldsize = (v:foldend - v:foldstart)
  return '--- <think> block (' . foldsize . ' lines) --- [press za to toggle]'
endfunction
