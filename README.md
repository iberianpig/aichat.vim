# AIChat.vim

A Vim plugin that provides seamless integration with [sigoden/aichat](https://github.com/sigoden/aichat), enabling AI-powered conversations directly within your Vim editor. This plugin supports over 20 LLM providers through aichat's unified interface.

## Features

- **Multi-Provider Support:** Access 20+ LLM providers including OpenAI, Claude, Gemini, Ollama, and more through aichat's unified interface
- **Asynchronous Operations:** Non-blocking interaction with AI models preserves editor responsiveness
- **Role Management:** Quickly switch between different AI personas (coder, reviewer, etc.) with tab completion
- **Session Support:** Maintain context across conversations with session management
- **RAG Integration:** Connect external documents for context-aware responses
- **Agent Support:** Use AI agents for specialized tasks
- **Code Block Handling:** Smart formatting and diffing capabilities for code blocks
- **Command Expansion:** Use `%!{ command }` to expand content before sending to AI
- **Smart Folding:** Automatically fold `<think>...</think>` blocks for cleaner conversation views

## Requirements

- Vim with job-control support (`+job`)
- [sigoden/aichat](https://github.com/sigoden/aichat) installed and accessible in PATH
- Configured LLM provider (API keys, etc.) for aichat

## Installation

### Install aichat

Follow the installation instructions from the [aichat repository](https://github.com/sigoden/aichat):

```bash
# Using cargo
cargo install aichat

# Or using Homebrew
brew install aichat

# Or download pre-built binary
# See: https://github.com/sigoden/aichat/releases
```

Configure aichat with your preferred LLM provider(s). See [aichat documentation](https://github.com/sigoden/aichat) for details.

### Install the Plugin

Using [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'iberianpig/aichat.vim'
```

Using [Vundle](https://github.com/VundleVim/Vundle.vim):

```vim
Plugin 'iberianpig/aichat.vim'
```

Using native Vim packages:

```bash
git clone https://github.com/iberianpig/aichat.vim.git \
  ~/.vim/pack/plugins/start/aichat.vim
```

## Configuration

Add these settings to your `.vimrc`:

```vim
" Default model (optional, uses aichat's default if not set)
let g:aichat_model = 'openai:gpt-4'

" Default system prompt
let g:aichat_system_prompt = 'You are a helpful assistant.'

" Markers for conversation flow
let g:aichat_system_marker = '-----🤖-----'
let g:aichat_user_marker = '-----✍------'

" Define custom roles
let g:aichat_roles = {
      \ 'coder': {
      \   'prompt': 'You are a helpful coding assistant. Provide clear, concise, and well-commented code solutions.',
      \   'model': 'openai:gpt-4'
      \ },
      \ 'reviewer': {
      \   'prompt': 'You are a code reviewer. Analyze the code for potential issues, best practices, and provide constructive feedback.',
      \   'model': 'openai:gpt-4'
      \ },
      \ 'committer': {
      \   'prompt': 'You are a git commit message writer. Create clear, concise commit messages following conventional commit standards.',
      \   'model': 'openai:gpt-3.5-turbo'
      \ },
      \ 'summarizer': {
      \   'prompt': 'Please summarize the following.',
      \   'model': 'openai:gpt-3.5-turbo'
      \ },
      \ 'translator': {
      \   'prompt': 'You are a language translator. Translate the following text accurately while preserving its meaning and tone.',
      \   'model': 'openai:gpt-3.5-turbo'
      \ }
      \ }

" Session settings
let g:aichat_save_session = 1  " Auto-save sessions
let g:aichat_session_dir = '~/.config/aichat/sessions'

" Key mappings (optional)
vnoremap <leader>a :AIChat<CR>
nnoremap <leader>as :AIChatSession<CR>
nnoremap <leader>ar :AIChatRole<CR>
nnoremap <leader>am :AIChatModel<CR>
nnoremap <leader>ai :AIChatInfo<CR>
```

## Usage

### Basic Commands

- `:AIChat` - Send selected text/code to aichat
- `:'<,'>AIChat` - Send visual selection to aichat
- `:AIChat [role]` - Send with a specific role (e.g., `:AIChat coder`)
- `:AIChatRole [role]` - Set the default role for subsequent messages
- `:AIChatSession [name]` - Start or resume a session
- `:AIChatModel [model]` - Change the AI model
- `:AIChatExecute` - Execute natural language commands
- `:AIChatRAG [name]` - Use a RAG context
- `:AIChatListModels` - Show available models
- `:AIChatListRoles` - Show configured roles
- `:AIChatListSessions` - Show existing sessions
- `:AIChatListRAGs` - Show configured RAG contexts
- `:AIChatListAgents` - Show available agents
- `:AIChatInfo` - Display current configuration and status
- `:AIChatRenameSession [name]` - Rename current session files
- `:DiffWithinCodeBlock` - Create a diff view for code blocks

### Visual Mode

1. Select text in visual mode
2. Type `:AIChat` or use your configured keybinding
3. Optionally provide a role or system message when prompted
4. View the response in a split window

### Session Management

Sessions maintain conversation context:

```vim
" Start a new session
:AIChatSession mysession

" Resume an existing session
:AIChatSession mysession

" List all sessions
:AIChatListSessions

" Rename current session
:AIChatRenameSession new-session-name
```

### Using Roles

Roles provide quick access to different AI personas:

```vim
" Use a role for a single query
:'<,'>AIChat coder

" Set default role
:AIChatRole reviewer

" List available roles
:AIChatListRoles
```

### Command Expansion

Use `%!{ command }` syntax to expand shell command output:

```vim
" In your buffer, write:
Analyze this git diff:
%!git diff HEAD~1

" Then select all and run :AIChat
```

### Code Folding

The plugin automatically enables folding for `<think>...</think>` blocks in `.aichat.md` files. These blocks contain AI reasoning that may be verbose.

Fold commands:
- `za` - Toggle fold at cursor
- `zc` - Close fold at cursor
- `zo` - Open fold at cursor
- `zR` - Open all folds
- `zM` - Close all folds

Folds are displayed as:
```
--- <think> block (N lines) --- [press za to toggle]
```

### Utility Commands

The plugin includes helper commands in the `commands/` directory:

- `cat-repo` - Display repository structure and files
- `gh-issue` - Fetch GitHub issue details
- `gh-pr` - Fetch GitHub pull request details

Use them with command expansion:

```vim
%!cat-repo /path/to/repo
%!gh-issue 123
%!gh-pr 456
```

## Advanced Features

### RAG (Retrieval-Augmented Generation)

Connect external documents for context-aware responses:

```vim
" Use a configured RAG
:AIChatRAG mydocs

" Rebuild RAG index
:AIChatRebuildRAG mydocs
```

### Agent Support

Use specialized AI agents:

```vim
:AIChatAgent coder
```

### Multi-Provider Models

Access models from different providers:

```vim
:AIChatModel openai:gpt-4
:AIChatModel anthropic:claude-3-opus
:AIChatModel google:gemini-pro
:AIChatModel ollama:llama2
```

## Troubleshooting

### Check aichat installation

```bash
which aichat
aichat --version
```

### Verify aichat configuration

```bash
aichat --info
aichat --list-models
```

### Check Vim job support

```vim
:echo has('job')  " Should return 1
```

### View error logs

Check `/tmp/vim-aichat-err.log` for error messages.

### Common Issues

1. **"Unknown model" error**: Ensure the model is configured in aichat
2. **No response**: Check API keys and network connectivity
3. **Session not found**: Verify session directory exists and has proper permissions

## Testing

This plugin uses [Themis](https://github.com/thinca/vim-themis) as the testing framework.

### Setup Test Environment

Install Themis:

```bash
git clone --depth 1 https://github.com/thinca/vim-themis.git tests/vendor/vim-themis
```

### Run Tests

Run all tests:

```bash
./test.sh
```

Or run tests manually:

```bash
tests/vendor/vim-themis/bin/themis --runtimepath . tests/*.vim
```

Run a specific test file:

```bash
tests/vendor/vim-themis/bin/themis --runtimepath . tests/basic_test.vim
tests/vendor/vim-themis/bin/themis --runtimepath . tests/session_test.vim
```

### Test Coverage

Current test suites:

- **Basic Tests** (`tests/basic_test.vim`): Plugin loading, configuration, commands, and role management
- **Session Tests** (`tests/session_test.vim`): Session management, file operations, and model settings
- **Folding Tests** (`tests/folding_test.vim`): Fold functionality for `<think>` blocks in `.aichat.md` files

### Writing Tests

Tests are written using Themis syntax. Example:

```vim
let s:suite = themis#suite('my_test')
let s:assert = themis#helper('assert')

function! s:suite.test_example()
  call s:assert.equals(1 + 1, 2, 'Basic math should work')
endfunction
```

For more details on testing, see the [Themis documentation](https://github.com/thinca/vim-themis).

### Continuous Integration

Tests are automatically run on GitHub Actions for every push and pull request. The CI pipeline tests across:

- **Operating Systems**: Ubuntu, macOS, Windows
- **Editors**: Vim and Neovim

See `.github/workflows/test.yml` for the complete CI configuration.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

When contributing, please:
- Add tests for new features
- Ensure all tests pass before submitting a pull request
- Follow the existing code style

## Acknowledgments

- Inspired by [iberianpig/chatgpt.vim](https://github.com/iberianpig/chatgpt.vim)
- Built on top of [sigoden/aichat](https://github.com/sigoden/aichat)

## Related Projects

- [sigoden/aichat](https://github.com/sigoden/aichat) - The powerful CLI tool this plugin wraps
- [iberianpig/chatgpt.vim](https://github.com/iberianpig/chatgpt.vim) - Similar plugin for ChatGPT
- [kojix2/chatgpt-cli](https://github.com/kojix2/chatgpt-cli) - ChatGPT CLI tool
