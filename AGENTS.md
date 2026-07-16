AGENTS - Neovim Configuration Repository Guide

Purpose: Guidance for automated agents working in this Neovim configuration repository.
Stack: Nix (nixCats builder) + Lua (Neovim config), plugin management via lazy.nvim
Size: ~900 lines of Lua across 16 files + 3 Nix files
Version: Neovim 0.12+ (nightly), using modern APIs (vim.lsp.config, vim.lsp.enable)

═══════════════════════════════════════════════════════════════════════════════

1. BUILD / VALIDATE COMMANDS

  # Nix — hermetic build with all system deps
  nix build .#nvim
  nix build .#nvim-cc               # Alternative build with codecompanion

  # Flake checks (evaluates without full build)
  nix flake check --no-build

  # Lua formatting
  stylua --check lua/               # Check formatting (tabs by convention)
  stylua lua/                       # Apply formatting

  # Headless dry-run (inside a Nix shell or with nix)
  nix develop --command nvim --headless -c 'qa!'

  # Test a single module loads without error
  nvim --headless -u init.lua -c "lua require('lsp.capabilities'); print('ok')" -c 'qa!'

  # Run checkhealth
  nvim --headless -u init.lua \
    -c 'redir! > /tmp/health.txt | silent checkhealth | redir END' -c 'qa!'

No automated test suite exists. Use the module-load pattern above to validate
individual files after changes.

═══════════════════════════════════════════════════════════════════════════════

2. ARCHITECTURE — Nix/Lua Separation of Concerns

This config uses a hybrid architecture:

  Nix layer (nixCats):
    Responsible for: building Neovim, LSP server binaries, formatter binaries,
    runtime tools (ripgrep/fd/node), DAP adapters, treesitter grammar .so files.
    Configures system-level dependencies only — NO plugins managed in Nix.

  Lua layer (lazy.nvim):
    Responsible for: all Neovim plugin specs, plugin configuration (setup()),
    lazy-loading triggers, keymaps, autocommands, LSP server configs.
    EVERY plugin is managed by lazy.nvim — Mason is not used.

  ┌──────────────────────────────────────────────────┐
  │  nix build .#nvim                                │
  │    ┌────────────────┐  ┌──────────────────────┐  │
  │    │  flake.nix      │  │  nix/                │  │
  │    │  + flake.lock   │  │  ├─ categoryDefinitions.nix  │
  │    │                 │  │  └─ packageDefinitions.nix   │
  │    └────────────────┘  └──────────────────────┘  │
  │          │ nixCats Lua module injection            │
  │          ▼                                        │
  │    Lua config via lazy.nvim                       │
  │    init.lua → lua/config/ → lua/plugins/          │
  └──────────────────────────────────────────────────┘

═══════════════════════════════════════════════════════════════════════════════

3. DIRECTORY STRUCTURE

nix/                       # Nix (nixCats) — system dependencies only
├── categoryDefinitions.nix  # All LSP server binaries, formatters, runtime tools
└── packageDefinitions.nix   # Package definitions (nvim, nvim-cc)

lua/
├── config/                  # Core Neovim settings
│   ├── options.lua          # vim.opt settings
│   └── keymaps.lua          # Global key remaps
├── lsp/                     # LSP infrastructure (framework-agnostic)
│   ├── capabilities.lua     # Client capabilities + blink.cmp integration
│   ├── diagnostics.lua      # Diagnostic signs and display config
│   ├── on_attach.lua        # LSP keybindings, inlay hints, codelens
│   └── util.lua             # Python venv path detection (cached)
└── plugins/                 # Plugin specs loaded by lazy.nvim
    ├── ai.lua               # avante.nvim (Copilot AI chat)
    ├── completions.lua      # blink.cmp + LuaSnip
    ├── copilot.lua          # GitHub Copilot suggestions
    ├── editor.lua           # nvim-surround, undotree, markdown-preview
    ├── format.lua           # conform.nvim + format-on-save
    ├── git.lua              # gitsigns.nvim
    ├── lazygit.lua          # Lazygit floating terminal
    ├── lsp.lua              # nvim-lspconfig + all LSP server configs
    ├── oil.lua              # File explorer (replaces netrw)
    ├── telescope.lua        # Fuzzy finder + extensions
    ├── theme.lua            # tokyonight, lualine, which-key
    ├── treesitter.lua       # Syntax highlighting + textobjects
    └── ui.lua               # nvim-notify, fidget.nvim, trouble.nvim

init.lua                     # Entry point: bootstraps lazy.nvim, loads config + plugins
lazy-lock.json               # Locked plugin versions
flake.nix                    # Nix flake entry: nixCats builder
flake.lock                   # Nix dependency lockfile

═══════════════════════════════════════════════════════════════════════════════

4. NIX CATEGORY SYSTEM

nix/categoryDefinitions.nix defines categories of system binaries that are
added to Neovim's PATH at build time. nix/packageDefinitions.nix selects
which categories are enabled for each package variant.

Categories:
  general       → universal-ctags, ripgrep, fd, nodejs, prettier, taplo
  lsps.go       → go-tools, gofumpt, gopls, gotools
  lsps.lua      → lua-language-server, stylua
  lsps.nix      → alejandra, nix-doc, nixd
  lsps.bash     → bash-language-server
  lsps.python   → basedpyright, ruff, django-stubs
  lsps.rust     → rust-analyzer
  lsps.javascript → typescript-language-server
  lsps.yaml     → yaml-language-server
  lsps.zig      → zls
  lsps.qml      → kdePackages.qtdeclarative (qmlls)
  dap           → python3Packages.debugpy, delve
  treesitter    → nvim-treesitter.withAllGrammars (runtimepath only)
  avante        → flag only — Lua gates avante.nvim via nixCats.get("avante")

Package variants:
  nvim (default)   → categories = { general, lsps, dap, treesitter, avante }
  nvim-cc          → categories = { general, lsps, dap, treesitter, codecompanion }

Opt-in features (nixCats category flags):
  avante        → nixCats.get("avante") in lua/plugins/ai.lua
  codecompanion → nixCats.get("codecompanion") (for nvim-cc variant)

Adding a new system dependency:
  1. Add the binary to the appropriate category in nix/categoryDefinitions.nix
  2. The binary is automatically on PATH when nix build is used

═══════════════════════════════════════════════════════════════════════════════

5. LSP ARCHITECTURE

All LSP server configuration lives in lua/plugins/lsp.lua.

LSP server binaries are NOT installed by Mason — they are provided by Nix
(nix/categoryDefinitions.nix). The Lua config checks for bin availability
on PATH via:

  local function has(bin) return vim.fn.executable(bin) == 1 end

Neovim 0.12+ LSP APIs (do not revert to lspconfig-style setup()):
  vim.lsp.config("server", cfg)    -- configure a server
  vim.lsp.enable("server")         -- enable a server
  vim.lsp.config("*", { ... })     -- global defaults for all servers

Adding a new server:
  1. Add its binary to nix/categoryDefinitions.nix (Nix side)
  2. Add an `if has("binary-name") then ... end` block in lua/plugins/lsp.lua

Support modules: capabilities.lua (blink.cmp), diagnostics.lua (signs/virtual text),
on_attach.lua (keymaps/hints/codelens), util.lua (Python venv detection).

lazydev.nvim: loaded for ft=lua, provides Neovim API type stubs for lua_ls.

Notification / progress UI (lua/plugins/ui.lua):
  nvim-notify  →  replaces vim.notify; loads with priority=900 (before LSP)
  fidget.nvim  →  LSP progress spinner; loads with priority=800 in ui.lua (not a dep of lsp.lua)
  trouble.nvim →  structured diagnostics panel (<leader>x* keys)

═══════════════════════════════════════════════════════════════════════════════

6. CODING STYLE (LUA)

Formatting:
  - Indentation: TABS (no .stylua.toml; tabs are the established convention)
  - Line length: 100 columns soft limit
  - Trailing whitespace: none
  - Run stylua before committing

Naming:
  - snake_case          local variables and functions
  - PascalCase          module-level singletons / constructors
  - UPPER_SNAKE_CASE    exported constants

Imports:
  - Top-level:  local mod = require("path.to.module")
  - Optional:   local ok, mod = pcall(require, "optional.dep")
  - Binaries:   vim.fn.executable("tool") == 1
  - One responsibility per file; local M = {} … return M for API modules
  - Internal helpers stay local; never leak into the module table

Error handling:
  - pcall for any external require that may fail at the call site:
      pcall(function() require("mod").method() end)   -- correct
      pcall(require("mod").method)                    -- WRONG (require runs before pcall)
  - vim.notify(msg, vim.log.levels.WARN) for user-visible warnings; no noisy
    logging in hot paths (on_attach, autocmds)

═══════════════════════════════════════════════════════════════════════════════

7. COMMON PATTERNS AND ANTI-PATTERNS

DO:
  - pcall(function() require("mod").method() end)       safe optional call
  - local ok, mod = pcall(require, "mod")               safe optional require
  - client.server_capabilities.X                        check before using LSP feature
  - vim.lsp.codelens.enable(true, { bufnr = bufnr })    codelens (nightly API)
  - vim.diagnostic.config({ signs = { text = { ... } } })  modern sign API
  - lsp_format = "fallback"  in conform opts            current conform API
  - vim.fn.expand("~")                                  safe home dir expansion
  - has("binary-name")                                  check system deps provided by Nix
  - nixCats.get("category")                             check opt-in category flag from Nix

DO NOT:
  - pcall(require("mod").method, arg)       require() evaluates before pcall catches it
  - vim.lsp.codelens.refresh()              deprecated, removed in 0.13
  - vim.fn.sign_define for diagnostic signs deprecated in Neovim 0.10+
  - lsp_fallback = true    deprecated conform API; use lsp_format = "fallback" instead
  - os.getenv("HOME") without nil check     use vim.fn.expand("~") instead
  - Mason LSP auto-install                  Nix provides all LSP binaries
  - nixCats for plugin management           lazy.nvim manages all plugins
  - Commit without being explicitly asked

═══════════════════════════════════════════════════════════════════════════════

8. KEY MAPPINGS REFERENCE

Global (lua/config/keymaps.lua):
  <leader>pv        Open Oil file explorer (vim.cmd.Oil)
  -                 Oil: open parent directory
  <leader>-         Oil: open nvim root directory
  <leader>u         Toggle undotree
  <leader>y / Y     Yank to system clipboard
  <leader>D         Delete to void register (n/v) — NOTE: shadowed buffer-locally
                    by LSP "Type definition" when an LSP client is attached
  <leader>p         Paste from void register (x mode, preserves clipboard)
  <leader>sr        Search/replace word under cursor
  <leader>x         chmod +x current file
  <leader><leader>  Source current file (:so)
  ]q / [q           Quickfix next/prev
  <leader>k / j     Loclist next/prev
  <C-f>             Open tmux sessionizer

Telescope (lua/plugins/telescope.lua, <leader>p* prefix):
  <leader>pf        Find files             <leader>pg   Live grep
  <leader>pp        Live grep (git root)   <leader>ps   Grep word under cursor
  <leader>p.        Recent files           <leader>pr   Resume last search
  <leader>pd        Search diagnostics     <leader>pw   Select picker
  <leader><leader>s Find open buffers      <leader>/    Fuzzy search buffer
  <leader>vh        Help tags

LSP (lua/lsp/on_attach.lua, buffer-local):
  gd                Go to definition       gD   Declaration
  gr                References (telescope) gI   Implementations (telescope)
  K                 Hover docs             <C-k> Signature help
  <leader>vrn       Rename                 <leader>vca  Code action
  <leader>ds        Document symbols       <leader>ws   Workspace symbols
  <leader>D         Type definition        <leader>ih   Toggle inlay hints
  <leader>cl        Run codelens           <leader>vd   View line diagnostics
  <leader>vrr       LSP references (native)
  [d / ]d           Prev/next diagnostic

Gitsigns (lua/plugins/git.lua, buffer-local):
  ]c / [c           Next/prev hunk         <leader>gs/gr  Stage/reset hunk
  <leader>gb        Blame line             <leader>gp     Preview hunk
  <leader>gd / gD   Diff index / last commit
  <leader>gtb       Toggle blame           <leader>gtd    Toggle deleted

Trouble (lua/plugins/ui.lua, global):
  <leader>xx        Workspace diagnostics  <leader>xX   Buffer diagnostics
  <leader>xl        Location list          <leader>xq   Quickfix list
