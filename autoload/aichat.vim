" AIChat autoload functions

" Send selected range to aichat
function! aichat#send_selected_range(startline, endline, ...) abort
  let l:startline = a:startline
  let l:endline = a:endline
  let l:role = a:0 > 0 ? a:1 : ''

  " Get current file path for session management
  let l:current_file = expand('%:p')
  let l:session_file = ''
  let l:model = g:aichat_model
  let l:prompt = g:aichat_system_prompt

  " Check for existing session file (similar to chatgpt.vim's resume mechanism)
  let l:current_dir = fnamemodify(expand('%:p'), ':h')
  let l:session_files = glob(l:current_dir . '/*.session', 0, 1)
  let l:session_file = ''
  let l:session_name = ''

  " Look for existing session file
  if len(l:session_files) > 0
    let l:session_file = l:session_files[0]  " Use first found session file
    let l:session_data = readfile(l:session_file)
    if len(l:session_data) > 0
      let l:session_name = l:session_data[0]
      let g:aichat_current_session = l:session_name
    endif
  else
    " For backward compatibility, also check for .session file with current filename
    let l:fallback_session_file = expand('%:p') . '.session'
    if filereadable(l:fallback_session_file)
      let l:session_file = l:fallback_session_file
      let l:session_data = readfile(l:session_file)
      if len(l:session_data) > 0
        let l:session_name = l:session_data[0]
        let g:aichat_current_session = l:session_name
      endif
    endif
  endif

  " Check if we have a session (resume conversation or start new one)
  if l:session_name != ''
    " Resume existing session - check for user marker
    let l:save_pos = getpos('.')
    call cursor(1, 1)
    let l:markerline = search('^' . g:aichat_user_marker . '$', 'bnw')
    call setpos('.', l:save_pos)

    if l:markerline == a:endline
      echomsg 'AIChat canceled: Write something to send after ' . g:aichat_user_marker
      return
    endif

    if l:markerline > 0
      let l:startline = l:markerline + 1
    endif
  else
    " New conversation - prompt for role or custom prompt
    if l:role == ''
      try
        cnoremap <buffer> <silent> <Esc> __CANCELED__<CR>
        let l:input = input('System prompt (or role: ' . join(keys(g:aichat_roles), '/') . '): ', '', 'customlist,aichat#role_completion')
        let l:input = l:input =~# '__CANCELED__$' ? 0 : l:input
      catch /^Vim:Interrupt$/
        let l:input = -1
      finally
        silent! cnoremap <buffer> <Esc>

        if l:input ==# '0' || l:input ==# '-1'
          echomsg 'AIChat canceled'
          return
        endif
      endtry

      let l:role = l:input
    endif

    " Apply role settings if specified
    if l:role != '' && has_key(g:aichat_roles, l:role)
      let l:prompt = g:aichat_roles[l:role]['prompt']
      if has_key(g:aichat_roles[l:role], 'model') && g:aichat_roles[l:role]['model'] != ''
        let l:model = g:aichat_roles[l:role]['model']
      endif
      let g:aichat_current_role = l:role
    elseif l:role != ''
      " Use custom prompt directly
      let l:prompt = l:role
    endif

    " Create new session name if not set
    " Generate timestamp for both directory and default session name
    let l:timestamp = strftime("%Y%m%d%H%M%S")

    if g:aichat_current_session == ''
      " Prompt for session name
      try
        let l:session_input = input('Session name (default: ' . l:timestamp . '): ')
        if l:session_input != ''
          " User provided custom session name - append timestamp to make it unique
          let g:aichat_current_session = l:session_input . '-' . l:timestamp
        else
          " Use timestamp as session name to ensure uniqueness
          let g:aichat_current_session = l:timestamp
        endif
      catch /^Vim:Interrupt$/
        let g:aichat_current_session = l:timestamp
      endtry
    endif
    let l:session_name = g:aichat_current_session
  endif

  " Build aichat command
  let l:command = ['aichat']

  " Add model if specified
  if l:model != ''
    call extend(l:command, ['-m', l:model])
  endif

  " Add session (always use session for conversation continuity)
  if l:session_name != ''
    call extend(l:command, ['--session', l:session_name])
    if g:aichat_save_session
      call add(l:command, '--save-session')
    endif
  endif

  " Add prompt only for new conversations
  if !filereadable(l:session_file) && l:prompt != ''
    call extend(l:command, ['--prompt', l:prompt])
  endif

  " Determine output location
  if l:current_file =~# '\.aichat\.md$' && filereadable(l:session_file)
    " Reuse existing conversation file
    let l:outputfile = l:current_file
    call append(line('$'), ["", g:aichat_system_marker, ""])
  else
    " Create new conversation file
    let l:git_root = trim(system('git rev-parse --show-toplevel 2> /dev/null'))
    if v:shell_error == 0 && l:git_root != ''
      let l:base_directory = l:git_root . '/.aichat_history'
    else
      let l:base_directory = g:aichat_history_dir
    endif

    " Use the session name as the directory timestamp to ensure consistency
    " Extract timestamp from session name (handle both plain timestamp and name-timestamp format)
    let l:timestamp = matchstr(l:session_name, '\d\{14}$')
    if l:timestamp == ''
      " Fallback if no timestamp in session name (shouldn't happen with new code)
      let l:timestamp = strftime("%Y%m%d%H%M%S")
    endif
    let l:new_dir = l:base_directory . '/' . l:timestamp
    call mkdir(l:new_dir, "p")

    let l:outputfile = l:new_dir . '/' . l:session_name . '.aichat.md'

    exec 'vsplit ' . l:outputfile

    " Write initial content
    let l:header = []
    if l:prompt != ''
      call add(l:header, '# System: ' . l:prompt)
    endif
    if l:model != ''
      call add(l:header, '# Model: ' . l:model)
    endif
    if l:session_name != ''
      call add(l:header, '# Session: ' . l:session_name)
    endif
    call add(l:header, "")
    call add(l:header, g:aichat_system_marker)
    call add(l:header, "")

    call setline(1, l:header)
    exec 'wincmd p'
  endif

  " Debug: log the command being executed
  call writefile(['Debug command: ' . string(l:command)], '/tmp/vim-aichat-debug.log', 'a')

  " Start async job to execute aichat
  call job_start(l:command, {
        \ 'in_io': 'buffer',
        \ 'in_buf': bufnr('%'),
        \ 'in_top': l:startline,
        \ 'in_bot': l:endline,
        \ 'out_io': 'buffer',
        \ 'out_buf': bufnr(l:outputfile),
        \ 'err_io': 'file',
        \ 'err_name': '/tmp/vim-aichat-err.log',
        \ 'exit_cb': function('aichat#job_callback', [l:outputfile])
        \ })
endfunction

" Callback when aichat job completes
function! aichat#job_callback(outputfile, job, status) abort
  echomsg 'AIChat request finished. status: ' . a:status . ' outputfile: ' . a:outputfile

  if a:status != 0
    call setbufline(bufnr(a:outputfile), '$', ['', 'AIChat request failed', '', 'see /tmp/vim-aichat-err.log for details'])
    return
  endif

  " Add user marker for next input
  call appendbufline(bufnr(a:outputfile), '$', ['', g:aichat_user_marker, ''])

  " Move cursor to appropriate position
  if bufnr('%') == bufnr(a:outputfile)
    call cursor(1, 1)
    let l:markerline = search('^' . g:aichat_system_marker . '$', 'bnw')
    if l:markerline > 0
      call cursor(l:markerline, 1)
    endif
  endif

  " Save session file for conversation continuity
  if g:aichat_current_session != ''
    let l:output_dir = fnamemodify(a:outputfile, ':h')
    let l:session_file = l:output_dir . '/' . g:aichat_current_session . '.session'
    call writefile([g:aichat_current_session], l:session_file)
  endif

  echomsg 'AIChat response received'
endfunction

" Set current role
function! aichat#set_role(role) abort
  if a:role == ''
    let g:aichat_current_role = ''
    echo 'AIChat role cleared'
    return
  endif

  if has_key(g:aichat_roles, a:role)
    let g:aichat_current_role = a:role
    echo 'AIChat role set to: ' . a:role
  else
    echoerr 'Unknown role: ' . a:role
  endif
endfunction

" Set current session
function! aichat#set_session(session) abort
  if a:session == ''
    " Prompt for session name
    try
      let l:session = input('Session name: ', '', 'customlist,aichat#session_completion')
    catch /^Vim:Interrupt$/
      return
    endtry
  else
    let l:session = a:session
  endif

  let g:aichat_current_session = l:session

  if l:session == ''
    echo 'AIChat session cleared'
  else
    echo 'AIChat session set to: ' . l:session
  endif
endfunction

" Set model
function! aichat#set_model(model) abort
  if a:model == ''
    " Prompt for model
    try
      let l:model = input('Model: ', '', 'customlist,aichat#model_completion')
    catch /^Vim:Interrupt$/
      return
    endtry
  else
    let l:model = a:model
  endif

  let g:aichat_model = l:model

  if l:model == ''
    echo 'AIChat model cleared (using default)'
  else
    echo 'AIChat model set to: ' . l:model
  endif
endfunction

" Execute natural language command
function! aichat#execute_command(startline, endline) abort
  let l:command = ['aichat', '--execute']

  if g:aichat_model != ''
    call extend(l:command, ['-m', g:aichat_model])
  endif

  " Create temporary file for output
  let l:outputfile = tempname()

  call job_start(l:command, {
        \ 'in_io': 'buffer',
        \ 'in_buf': bufnr('%'),
        \ 'in_top': a:startline,
        \ 'in_bot': a:endline,
        \ 'out_io': 'file',
        \ 'out_name': l:outputfile,
        \ 'err_io': 'file',
        \ 'err_name': '/tmp/vim-aichat-err.log',
        \ 'exit_cb': function('aichat#execute_callback', [l:outputfile])
        \ })
endfunction

" Callback for execute command
function! aichat#execute_callback(outputfile, job, status) abort
  if a:status != 0
    echoerr 'AIChat execute failed. Check /tmp/vim-aichat-err.log'
    return
  endif

  " Read and display the command
  let l:lines = readfile(a:outputfile)
  if len(l:lines) > 0
    echo 'Command to execute: ' . join(l:lines, ' ')
    let l:confirm = input('Execute? (y/n): ')
    if l:confirm ==? 'y'
      for l:line in l:lines
        execute '!' . l:line
      endfor
    endif
  endif

  " Clean up temp file
  call delete(a:outputfile)
endfunction

" Use RAG
function! aichat#use_rag(rag) abort
  if a:rag == ''
    echoerr 'Please specify a RAG name'
    return
  endif

  echo 'Using RAG: ' . a:rag . ' (Note: Start conversation with :AIChat to use it)'
  let g:aichat_current_rag = a:rag
endfunction

" Rebuild RAG
function! aichat#rebuild_rag(rag) abort
  echo 'Rebuilding RAG: ' . a:rag . '...'
  let l:output = system('aichat --rag ' . shellescape(a:rag) . ' --rebuild-rag')
  echo l:output
endfunction

" Use agent
function! aichat#use_agent(agent) abort
  if a:agent == ''
    echoerr 'Please specify an agent name'
    return
  endif

  echo 'Using agent: ' . a:agent . ' (Note: Start conversation with :AIChat to use it)'
  let g:aichat_current_agent = a:agent
endfunction

" List available models
function! aichat#list_models() abort
  echo "Fetching available models..."
  let l:models = system('aichat --list-models')
  echo l:models
endfunction

" List configured roles
function! aichat#list_roles() abort
  echo "Configured roles:"
  for [l:key, l:value] in items(g:aichat_roles)
    echo "  " . l:key . ": " . l:value['prompt'][:50] . "..."
  endfor
endfunction

" List sessions
function! aichat#list_sessions() abort
  echo "Fetching sessions..."
  let l:sessions = system('aichat --list-sessions')
  echo l:sessions
endfunction

" List RAGs
function! aichat#list_rags() abort
  echo "Fetching RAGs..."
  let l:rags = system('aichat --list-rags')
  echo l:rags
endfunction

" List agents
function! aichat#list_agents() abort
  echo "Fetching agents..."
  let l:agents = system('aichat --list-agents')
  echo l:agents
endfunction

" Show aichat info
function! aichat#show_info() abort
  echo "AIChat Configuration:"
  let l:info = system('aichat --info')
  echo l:info
  echo "\nVim Plugin Settings:"
  echo "  Current model: " . (g:aichat_model != '' ? g:aichat_model : '(default)')
  echo "  Current session: " . (g:aichat_current_session != '' ? g:aichat_current_session : '(none)')
  echo "  Current role: " . (g:aichat_current_role != '' ? g:aichat_current_role : '(none)')
endfunction

" Diff within code block
function! aichat#diff_within_code_block() abort
  let l:startline = search('^```', 'bnW')
  let l:endline = search('^```', 'nW')

  if l:startline == 0 || l:endline == 0
    echoerr "No code block found. Please check your cursor position."
    return
  endif

  let l:code_block = getline(l:startline + 1, l:endline - 1)
  let l:buffer_name = 'aichat_code_block'
  let l:buffer_number = bufnr(l:buffer_name)

  if l:buffer_number != -1
    execute 'bdelete ' . l:buffer_number
  endif

  enew
  setlocal buftype=nofile
  setlocal bufhidden=hide
  setlocal noswapfile

  echomsg "Creating a new buffer named " . l:buffer_name
  execute "file " . l:buffer_name

  call setline(1, l:code_block)
  setlocal filetype=diff
  windo diffthis
endfunction

" Completion functions
function! aichat#role_completion(ArgLead, CmdLine, CursorPos) abort
  let l:roles = keys(g:aichat_roles)
  if a:ArgLead == ''
    return l:roles
  endif
  return filter(l:roles, 'v:val =~ "^" . a:ArgLead')
endfunction

function! aichat#session_completion(ArgLead, CmdLine, CursorPos) abort
  " Get sessions from aichat
  let l:sessions_output = system('aichat --list-sessions 2>/dev/null')
  let l:sessions = split(l:sessions_output, '\n')

  if a:ArgLead == ''
    return l:sessions
  endif
  return filter(l:sessions, 'v:val =~ "^" . a:ArgLead')
endfunction

function! aichat#model_completion(ArgLead, CmdLine, CursorPos) abort
  " Get models from aichat
  let l:models_output = system('aichat --list-models 2>/dev/null')
  let l:models = split(l:models_output, '\n')

  if a:ArgLead == ''
    return l:models
  endif
  return filter(l:models, 'v:val =~ "^" . a:ArgLead')
endfunction

" Rename current session
function! aichat#rename_session(new_name) abort
  let l:current_file = expand('%:p')

  " Check if current file is an aichat file
  if l:current_file !~# '\.aichat\.md$'
    echoerr 'Current file is not an AIChat session file'
    return
  endif

  " Find session file in the same directory
  let l:current_dir = fnamemodify(l:current_file, ':h')
  let l:session_files = glob(l:current_dir . '/*.session', 0, 1)

  if len(l:session_files) == 0
    echoerr 'No session file found in current directory'
    return
  endif

  let l:session_file = l:session_files[0]
  let l:current_session_name = fnamemodify(l:session_file, ':t:r')

  " Get new name
  let l:new_name = a:new_name
  if l:new_name == ''
    try
      let l:new_name = input('New session name (current: ' . l:current_session_name . '): ')
      if l:new_name == ''
        echomsg 'Rename canceled'
        return
      endif
    catch /^Vim:Interrupt$/
      echomsg 'Rename canceled'
      return
    endtry
  endif

  " Sanitize new name (remove unsafe characters)
  let l:new_name = substitute(l:new_name, '[^a-zA-Z0-9._-]', '_', 'g')

  " Check if new name already exists
  let l:new_md_file = l:current_dir . '/' . l:new_name . '.aichat.md'
  let l:new_session_file = l:current_dir . '/' . l:new_name . '.session'

  if filereadable(l:new_md_file) || filereadable(l:new_session_file)
    let l:confirm = input('Session "' . l:new_name . '" already exists. Overwrite? (y/n): ')
    if l:confirm !=? 'y'
      echomsg 'Rename canceled'
      return
    endif
  endif

  " Perform rename
  try
    " Rename .aichat.md file
    if rename(l:current_file, l:new_md_file) == 0
      echo 'Renamed ' . fnamemodify(l:current_file, ':t') . ' to ' . l:new_name . '.aichat.md'

      " Rename .session file
      if rename(l:session_file, l:new_session_file) == 0
        echo 'Renamed session file to ' . l:new_name . '.session'

        " Update session content
        call writefile([l:new_name], l:new_session_file)

        " Update global session variable
        let g:aichat_current_session = l:new_name

        " Switch to renamed file
        execute 'edit ' . l:new_md_file

        echomsg 'Session successfully renamed to: ' . l:new_name
      else
        echoerr 'Failed to rename session file'
        " Try to restore original .md file
        call rename(l:new_md_file, l:current_file)
      endif
    else
      echoerr 'Failed to rename .aichat.md file'
    endif
  catch
    echoerr 'Error during rename: ' . v:exception
  endtry
endfunction
