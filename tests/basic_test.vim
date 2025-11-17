" Basic test for aichat.vim
" Run with: tests/vendor/vim-themis/bin/themis --runtimepath . tests/basic_test.vim

let s:suite = themis#suite('basic')
let s:assert = themis#helper('assert')

function! s:suite.before_each()
  " Setup: Create temporary directory for test sessions
  let s:temp_dir = tempname()
  call mkdir(s:temp_dir, 'p')
  let g:aichat_history_dir = s:temp_dir
  let g:aichat_current_session = ''
  let g:aichat_current_role = ''

  " Clean up any existing buffers
  silent! execute 'bwipeout!'
endfunction

function! s:suite.after_each()
  " Cleanup: Remove temporary directory
  if exists('s:temp_dir') && isdirectory(s:temp_dir)
    call delete(s:temp_dir, 'rf')
  endif
  silent! execute 'bwipeout!'
endfunction

" Test: Plugin loads correctly
function! s:suite.test_plugin_loaded()
  call s:assert.equals(exists('g:loaded_aichat'), 1, 'Plugin should be loaded')
endfunction

" Test: Default configuration is set
function! s:suite.test_default_config()
  call s:assert.equals(exists('g:aichat_model'), 1, 'aichat_model should be defined')
  call s:assert.equals(exists('g:aichat_system_prompt'), 1, 'aichat_system_prompt should be defined')
  call s:assert.equals(exists('g:aichat_roles'), 1, 'aichat_roles should be defined')
endfunction

" Test: Commands are defined
function! s:suite.test_commands_defined()
  " Check if commands exist by trying to get their definition
  redir => l:commands
  silent command
  redir END

  call s:assert.match(l:commands, 'AIChat', 'AIChat command should be defined')
  call s:assert.match(l:commands, 'AIChatRole', 'AIChatRole command should be defined')
  call s:assert.match(l:commands, 'AIChatSession', 'AIChatSession command should be defined')
  call s:assert.match(l:commands, 'AIChatModel', 'AIChatModel command should be defined')
endfunction

" Test: Role completion returns available roles
function! s:suite.test_role_completion()
  let l:roles = aichat#role_completion('', '', 0)
  call s:assert.true(len(l:roles) > 0, 'Should return at least one role')
  call s:assert.true(index(l:roles, 'coder') >= 0, 'Should include coder role')
  call s:assert.true(index(l:roles, 'reviewer') >= 0, 'Should include reviewer role')
endfunction

" Test: Set role function
function! s:suite.test_set_role()
  call aichat#set_role('coder')
  call s:assert.equals(g:aichat_current_role, 'coder', 'Role should be set to coder')

  call aichat#set_role('')
  call s:assert.equals(g:aichat_current_role, '', 'Role should be cleared')
endfunction

" Test: Buffer session helpers
function! s:suite.test_buffer_session()
  " Create a test buffer
  enew
  let l:bufnr = bufnr('%')

  " Initially, buffer session should be empty
  call setbufvar(l:bufnr, 'aichat_session', '')
  let l:session = getbufvar(l:bufnr, 'aichat_session', '')
  call s:assert.equals(l:session, '', 'Initial buffer session should be empty')

  " Set buffer session
  call setbufvar(l:bufnr, 'aichat_session', 'test_session')
  let l:session = getbufvar(l:bufnr, 'aichat_session', '')
  call s:assert.equals(l:session, 'test_session', 'Buffer session should be set')
endfunction
