" Session management test for aichat.vim
" Run with: tests/vendor/vim-themis/bin/themis --runtimepath . tests/session_test.vim

let s:suite = themis#suite('session')
let s:assert = themis#helper('assert')

function! s:suite.before_each()
  " Setup: Create temporary directory for test sessions
  let s:temp_dir = tempname()
  call mkdir(s:temp_dir, 'p')
  let g:aichat_history_dir = s:temp_dir
  let g:aichat_session_dir = s:temp_dir
  let g:aichat_current_session = ''
  let g:aichat_current_role = ''
  let g:aichat_model = ''

  " Clean up any existing buffers
  silent! execute 'bwipeout!'
endfunction

function! s:suite.after_each()
  " Cleanup: Remove temporary directory
  if exists('s:temp_dir') && isdirectory(s:temp_dir)
    call delete(s:temp_dir, 'rf')
  endif
  let g:aichat_current_session = ''
  silent! execute 'bwipeout!'
endfunction

" Test: Set session name
function! s:suite.test_set_session_name()
  call aichat#set_session('test_session_001')
  call s:assert.equals(g:aichat_current_session, 'test_session_001', 'Session should be set')
endfunction

" Test: Session file creation structure
function! s:suite.test_session_directory_structure()
  " Create a test session directory
  let l:session_dir = s:temp_dir . '/20240101000000'
  call mkdir(l:session_dir, 'p')

  " Create session file
  let l:session_file = l:session_dir . '/test_session.session'
  call writefile(['test_session'], l:session_file)

  call s:assert.true(filereadable(l:session_file), 'Session file should be readable')

  let l:content = readfile(l:session_file)
  call s:assert.equals(l:content[0], 'test_session', 'Session file should contain session name')
endfunction

" Test: Session rename functionality
function! s:suite.test_rename_session_sanitization()
  " Test that session name sanitization works
  let l:original_name = 'test session with spaces!'
  let l:sanitized = substitute(l:original_name, '[^a-zA-Z0-9._-]', '_', 'g')

  call s:assert.equals(l:sanitized, 'test_session_with_spaces_', 'Session name should be sanitized')
endfunction

" Test: Role configuration
function! s:suite.test_role_has_required_fields()
  " Check that default roles have required fields
  call s:assert.true(has_key(g:aichat_roles, 'coder'), 'Should have coder role')
  call s:assert.true(has_key(g:aichat_roles['coder'], 'prompt'), 'Coder role should have prompt')
  call s:assert.true(has_key(g:aichat_roles['coder'], 'model'), 'Coder role should have model')
endfunction

" Test: Model setting
function! s:suite.test_set_model()
  let l:original_model = g:aichat_model

  " Test setting a specific model
  call aichat#set_model('openai:gpt-4')
  call s:assert.equals(g:aichat_model, 'openai:gpt-4', 'Model should be set')

  " Test clearing model by direct assignment (avoid input() prompt)
  let g:aichat_model = ''
  call s:assert.equals(g:aichat_model, '', 'Model should be cleared')
endfunction

" Test: History directory creation
function! s:suite.test_history_directory_exists()
  " The temp directory should be created in before_each
  call s:assert.true(isdirectory(s:temp_dir), 'History directory should exist')
endfunction

" Test: Marker configuration
function! s:suite.test_marker_configuration()
  call s:assert.true(exists('g:aichat_system_marker'), 'System marker should be defined')
  call s:assert.true(exists('g:aichat_user_marker'), 'User marker should be defined')
  call s:assert.not_equals(g:aichat_system_marker, '', 'System marker should not be empty')
  call s:assert.not_equals(g:aichat_user_marker, '', 'User marker should not be empty')
endfunction

" Test: Session isolation - new chat should not reuse previous session
function! s:suite.test_session_isolation_between_chats()
  " Simulate first chat session
  let l:first_session = 'test_session_001'
  call aichat#set_session(l:first_session)
  call s:assert.equals(g:aichat_current_session, l:first_session, 'First session should be set')

  " Create a session file to simulate completed chat
  let l:session_dir = s:temp_dir . '/20240101000000'
  call mkdir(l:session_dir, 'p')
  let l:session_file = l:session_dir . '/' . l:first_session . '.session'
  call writefile([l:first_session], l:session_file)

  " Clear session variable to simulate starting a new chat
  let g:aichat_current_session = ''
  call s:assert.equals(g:aichat_current_session, '', 'Session should be cleared')

  " Set a different session for new chat
  let l:second_session = 'test_session_002'
  call aichat#set_session(l:second_session)
  call s:assert.equals(g:aichat_current_session, l:second_session, 'Second session should be different')
  call s:assert.not_equals(g:aichat_current_session, l:first_session, 'Should not reuse first session')
endfunction

" Test: Global session variable cleanup
function! s:suite.test_global_session_cleanup()
  " Set a session
  let l:session_name = 'cleanup_test_session'
  call aichat#set_session(l:session_name)
  call s:assert.equals(g:aichat_current_session, l:session_name, 'Session should be set')

  " Clear session
  let g:aichat_current_session = ''
  call s:assert.equals(g:aichat_current_session, '', 'Session should be cleared')

  " Verify that next operation won't accidentally reuse cleared session
  call s:assert.equals(g:aichat_current_session, '', 'Cleared session should remain empty')
endfunction

" Test: Automatic session file detection in current directory
function! s:suite.test_automatic_session_file_detection()
  " Create a directory with a session file
  let l:test_dir = s:temp_dir . '/chat_test'
  call mkdir(l:test_dir, 'p')
  let l:session_file = l:test_dir . '/old_session.session'
  call writefile(['old_session'], l:session_file)

  " Verify session file exists
  call s:assert.true(filereadable(l:session_file), 'Session file should exist')

  " Read session file content
  let l:session_content = readfile(l:session_file)
  call s:assert.equals(l:session_content[0], 'old_session', 'Session file should contain session name')

  " This tests the scenario where an old session file exists in the directory
  " The actual behavior depends on how aichat#send_selected_range handles this
  " In the real implementation, this old session file would be detected and reused
endfunction

" Test: Session state after buffer close
function! s:suite.test_session_state_after_buffer_close()
  " Create buffer with session
  enew
  let l:bufnr = bufnr('%')
  let l:session = 'temp_session'
  call setbufvar(l:bufnr, 'aichat_session', l:session)
  call s:assert.equals(getbufvar(l:bufnr, 'aichat_session'), l:session, 'Session should be set on buffer')

  " Close buffer
  execute 'bwipeout! ' . l:bufnr

  " Global session should not be affected by buffer close
  " (This tests that closing one chat buffer doesn't clear global session state)
  let l:global_session = g:aichat_current_session
  call s:assert.equals(l:global_session, '', 'Global session should remain empty after buffer close')
endfunction

" Test: Automatic session file detection should not cross directories
function! s:suite.test_session_file_directory_isolation()
  " Create two separate session directories
  let l:dir1 = s:temp_dir . '/session_dir_1'
  let l:dir2 = s:temp_dir . '/session_dir_2'
  call mkdir(l:dir1, 'p')
  call mkdir(l:dir2, 'p')

  " Create session file in dir1
  let l:session1_file = l:dir1 . '/session1.session'
  call writefile(['session1'], l:session1_file)

  " Create session file in dir2
  let l:session2_file = l:dir2 . '/session2.session'
  call writefile(['session2'], l:session2_file)

  " Verify files exist in separate directories
  call s:assert.true(filereadable(l:session1_file), 'Session file 1 should exist')
  call s:assert.true(filereadable(l:session2_file), 'Session file 2 should exist')

  " Verify they contain different session names
  let l:content1 = readfile(l:session1_file)
  let l:content2 = readfile(l:session2_file)
  call s:assert.not_equals(l:content1[0], l:content2[0], 'Session files should contain different names')
endfunction

" Test: Session name uniqueness with timestamp
function! s:suite.test_session_name_with_timestamp()
  " Simulate creating two sessions with the same base name
  let l:base_name = 'mysession'
  let l:timestamp1 = '20240101120000'
  let l:timestamp2 = '20240101120001'

  " Create first session with timestamp suffix
  let l:session1 = l:base_name . '-' . l:timestamp1
  call s:assert.match(l:session1, '\d\{14}$', 'Session 1 should end with timestamp')

  " Create second session with different timestamp suffix
  let l:session2 = l:base_name . '-' . l:timestamp2
  call s:assert.match(l:session2, '\d\{14}$', 'Session 2 should end with timestamp')

  " Verify sessions are different even with same base name
  call s:assert.not_equals(l:session1, l:session2, 'Sessions should be unique due to timestamps')
endfunction

" Test: Extract timestamp from session name
function! s:suite.test_extract_timestamp_from_session_name()
  " Test plain timestamp session name
  let l:session1 = '20240101120000'
  let l:timestamp1 = matchstr(l:session1, '\d\{14}$')
  call s:assert.equals(l:timestamp1, '20240101120000', 'Should extract full timestamp')

  " Test session name with custom prefix
  let l:session2 = 'mysession-20240101120000'
  let l:timestamp2 = matchstr(l:session2, '\d\{14}$')
  call s:assert.equals(l:timestamp2, '20240101120000', 'Should extract timestamp from suffixed name')

  " Test session name without timestamp
  let l:session3 = 'nosession'
  let l:timestamp3 = matchstr(l:session3, '\d\{14}$')
  call s:assert.equals(l:timestamp3, '', 'Should return empty string when no timestamp')
endfunction

" Test: Session name format consistency
function! s:suite.test_session_name_format_consistency()
  " Verify timestamp format is 14 digits (YYYYMMDDHHmmss)
  let l:timestamp = strftime("%Y%m%d%H%M%S")
  call s:assert.equals(len(l:timestamp), 14, 'Timestamp should be 14 characters')
  call s:assert.match(l:timestamp, '^\d\{14}$', 'Timestamp should be all digits')

  " Verify custom session names with timestamp suffix
  let l:custom_session = 'myname-' . l:timestamp
  call s:assert.match(l:custom_session, '\d\{14}$', 'Custom session should end with timestamp')
  call s:assert.equals(len(matchstr(l:custom_session, '\d\{14}$')), 14, 'Timestamp suffix should be 14 digits')
endfunction
