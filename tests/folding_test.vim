" Tests for AIChat folding functionality
let s:suite = themis#suite('folding')
let s:assert = themis#helper('assert')

function! s:suite.before()
  " Enable filetype plugin detection
  filetype plugin on
endfunction

function! s:suite.before_each()
  " Create a temporary .aichat.md file for testing
  let s:test_file = tempname() . '.aichat.md'
  let s:test_content = [
        \ '# Session: test',
        \ '',
        \ '-----🤖-----',
        \ '',
        \ '<think>',
        \ '',
        \ 'This is thinking content line 1',
        \ 'This is thinking content line 2',
        \ 'This is thinking content line 3',
        \ '',
        \ '</think>',
        \ '',
        \ 'This is regular content',
        \ '',
        \ '<think>',
        \ 'Another think block',
        \ '</think>',
        \ ]
  call writefile(s:test_content, s:test_file)
endfunction

function! s:suite.after_each()
  " Clean up test file
  if bufexists(s:test_file)
    execute 'bwipeout! ' . bufnr(s:test_file)
  endif
  if filereadable(s:test_file)
    call delete(s:test_file)
  endif
endfunction

function! s:suite.test_filetype_detection()
  " Test that .aichat.md files get the correct filetype
  execute 'edit ' . s:test_file
  " Wait a moment for autocmds to fire
  sleep 10m
  call s:assert.equals(&filetype, 'aichat.markdown', 'Filetype should be aichat.markdown')
endfunction

function! s:suite.test_foldmethod_is_expr()
  " Test that fold method is set to expr
  execute 'edit ' . s:test_file
  " Wait for filetype plugin to load
  sleep 10m
  call s:assert.equals(&foldmethod, 'expr', 'Foldmethod should be expr')
endfunction

function! s:suite.test_foldexpr_exists()
  " Test that foldexpr is defined
  execute 'edit ' . s:test_file
  sleep 10m
  call s:assert.not_equals(&foldexpr, '', 'Foldexpr should be defined')
  call s:assert.match(&foldexpr, 'GetAIChatFold', 'Foldexpr should use GetAIChatFold')
endfunction

function! s:suite.test_think_block_creates_fold()
  " Test that <think> blocks create folds
  execute 'edit ' . s:test_file
  sleep 10m

  " Find the first <think> line (line 5)
  call cursor(5, 1)
  let think_line = line('.')

  " Check fold level
  let fold_level = foldlevel(think_line)
  call s:assert.true(fold_level > 0, 'Think block should have fold level > 0')
endfunction

function! s:suite.test_fold_closes_correctly()
  " Test that fold can be closed
  execute 'edit ' . s:test_file
  sleep 10m

  " Go to <think> line
  call cursor(5, 1)

  " Close fold
  normal! zc

  " Check if fold is closed
  let fold_closed = foldclosed(line('.'))
  call s:assert.true(fold_closed > 0, 'Fold should be closed at <think> line')
endfunction

function! s:suite.test_fold_text_format()
  " Test that fold text is formatted correctly
  execute 'edit ' . s:test_file
  sleep 10m

  " Go to <think> line and close fold
  call cursor(5, 1)
  normal! zc

  " Get fold text
  let fold_start = foldclosed(line('.'))
  if fold_start > 0
    let fold_text = foldtextresult(fold_start)
    call s:assert.match(fold_text, '<think> block', 'Fold text should contain "<think> block"')
    call s:assert.match(fold_text, 'lines', 'Fold text should show number of lines')
  else
    call s:assert.fail('Fold should be closed')
  endif
endfunction

function! s:suite.test_multiple_think_blocks()
  " Test that multiple think blocks are handled
  execute 'edit ' . s:test_file
  sleep 10m

  " First think block at line 5
  call cursor(5, 1)
  let first_fold = foldlevel(line('.'))

  " Second think block at line 15
  call cursor(15, 1)
  let second_fold = foldlevel(line('.'))

  call s:assert.true(first_fold > 0, 'First think block should have fold')
  call s:assert.true(second_fold > 0, 'Second think block should have fold')
endfunction

function! s:suite.test_regular_content_not_folded()
  " Test that regular content outside think blocks is not folded
  execute 'edit ' . s:test_file
  sleep 10m

  " Line 13 is regular content
  call cursor(13, 1)
  let fold_level = foldlevel(line('.'))

  call s:assert.equals(fold_level, 0, 'Regular content should have fold level 0')
endfunction

function! s:suite.test_fold_commands_work()
  " Test various fold commands
  execute 'edit ' . s:test_file
  sleep 10m

  " Test zM (close all folds)
  normal! zM
  call cursor(5, 1)
  call s:assert.true(foldclosed(line('.')) > 0, 'zM should close all folds')

  " Test zR (open all folds)
  normal! zR
  call cursor(5, 1)
  call s:assert.equals(foldclosed(line('.')), -1, 'zR should open all folds')
endfunction

function! s:suite.test_fold_contains_entire_think_block()
  " Test that fold spans from <think> to </think>
  execute 'edit ' . s:test_file
  sleep 10m

  " Close fold at <think>
  call cursor(5, 1)
  normal! zc

  let fold_start = foldclosed(5)
  let fold_end = foldclosedend(5)

  " Fold should start at line 5 (<think>)
  call s:assert.equals(fold_start, 5, 'Fold should start at <think> line')

  " Fold should end at line 11 (</think>)
  call s:assert.equals(fold_end, 11, 'Fold should end at </think> line')
endfunction
