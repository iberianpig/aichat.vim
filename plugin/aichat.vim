" AIChat Vim Plugin
" Wrapper for sigoden/aichat CLI tool
" Maintainer: iberianpig

if exists('g:loaded_aichat')
  finish
endif
let g:loaded_aichat = 1

" Set filetype for .aichat.md files
" Use composite filetype to inherit markdown syntax while adding aichat features
augroup aichat_filetype
  autocmd!
  " Set composite filetype: aichat.markdown
  " This allows both markdown and aichat ftplugins to load
  autocmd BufRead,BufNewFile *.aichat.md setfiletype aichat.markdown
  " Also trigger on FileType markdown to catch late detection
  autocmd FileType markdown if expand('%:t') =~# '\.aichat\.md$' | setlocal filetype=aichat.markdown | endif
augroup END

" Default configuration
let g:aichat_model = get(g:, 'aichat_model', '')
let g:aichat_system_prompt = get(g:, 'aichat_system_prompt', '')
let g:aichat_system_marker = get(g:, 'aichat_system_marker', '-----🤖-----')
let g:aichat_user_marker = get(g:, 'aichat_user_marker', '-----✍------')
let g:aichat_save_session = get(g:, 'aichat_save_session', 1)
let g:aichat_session_dir = get(g:, 'aichat_session_dir', expand('~/.config/aichat/sessions'))
let g:aichat_history_dir = get(g:, 'aichat_history_dir', expand('~/.aichat_history'))
let g:aichat_cli_command_paths = get(g:, 'aichat_cli_command_paths', expand('<sfile>:p:h:h') . '/commands')

" Default roles configuration
let g:aichat_roles = get(g:, 'aichat_roles', {
      \ 'coder': {
      \   'prompt': 'You are a helpful coding assistant. Provide clear, concise, and well-commented code solutions.',
      \   'model': ''
      \ },
      \ 'reviewer': {
      \   'prompt': 'You are a code reviewer. Analyze the code for potential issues, best practices, and provide constructive feedback.',
      \   'model': ''
      \ },
      \ 'committer': {
      \   'prompt': 'You are a git commit message writer. Create clear, concise commit messages following conventional commit standards.',
      \   'model': ''
      \ },
      \ 'summarizer': {
      \   'prompt': 'Please summarize the following.',
      \   'model': ''
      \ },
      \ 'translator': {
      \   'prompt': 'You are a language translator. Translate the following text accurately while preserving its meaning and tone.',
      \   'model': ''
      \ }
      \ })

" Current session and role state
let g:aichat_current_session = get(g:, 'aichat_current_session', '')
let g:aichat_current_role = get(g:, 'aichat_current_role', '')

" Append commands directory to PATH if not already included
if $PATH !~ g:aichat_cli_command_paths
  let $PATH .= ':' . g:aichat_cli_command_paths
endif

" Main commands
command! -range=% -nargs=? -complete=customlist,aichat#role_completion AIChat
      \ call aichat#send_selected_range(<line1>, <line2>, <q-args>)

command! -nargs=? -complete=customlist,aichat#role_completion AIChatRole
      \ call aichat#set_role(<q-args>)

command! -nargs=? -complete=customlist,aichat#session_completion AIChatSession
      \ call aichat#set_session(<q-args>)

command! -nargs=? -complete=customlist,aichat#model_completion AIChatModel
      \ call aichat#set_model(<q-args>)

command! -range=% AIChatExecute
      \ call aichat#execute_command(<line1>, <line2>)

command! -nargs=? AIChatRAG
      \ call aichat#use_rag(<q-args>)

command! -nargs=1 AIChatRebuildRAG
      \ call aichat#rebuild_rag(<q-args>)

command! -nargs=? AIChatAgent
      \ call aichat#use_agent(<q-args>)

" List commands
command! AIChatListModels call aichat#list_models()
command! AIChatListRoles call aichat#list_roles()
command! AIChatListSessions call aichat#list_sessions()
command! AIChatListRAGs call aichat#list_rags()
command! AIChatListAgents call aichat#list_agents()

" Utility commands
command! DiffWithinCodeBlock call aichat#diff_within_code_block()
command! AIChatInfo call aichat#show_info()
command! -nargs=? AIChatRenameSession call aichat#rename_session(<q-args>)

" Optional default key mappings (user can override in vimrc)
if !exists('g:aichat_no_default_keymaps')
  vnoremap <silent> <leader>a :AIChat<CR>
  nnoremap <silent> <leader>as :AIChatSession<CR>
  nnoremap <silent> <leader>ar :AIChatRole<CR>
  nnoremap <silent> <leader>am :AIChatModel<CR>
  nnoremap <silent> <leader>ai :AIChatInfo<CR>
endif
