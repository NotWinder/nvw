{
  pkgs,
  settings,
  categories,
  extra,
  name,
  mkPlugin,
  ...
} @ packageDef: {
  lspsAndRuntimeDeps = {
    general = with pkgs; [universal-ctags ripgrep fd nodejs_24 prettier taplo];
    lsps = {
      go = with pkgs; [go-tools gofumpt gopls gotools];
      lua = with pkgs; [lua-language-server stylua];
      nix = with pkgs; [alejandra nix-doc nixd];
      bash = with pkgs; [bash-language-server];
      python = with pkgs; [basedpyright ruff python313Packages.django-stubs];
      rust = with pkgs; [rust-analyzer];
      qml = with pkgs; [kdePackages.qtdeclarative];
      javascript = with pkgs; [typescript-language-server];
      yaml = with pkgs; [yaml-language-server];
      zig = with pkgs; [zls];
    };
    dap = with pkgs; [python3Packages.debugpy delve];
    avante = with pkgs; []; # flag only — no extra binaries needed
    codecompanion = with pkgs; []; # flag only — for nvim-cc variant
  };

  # Only infrastructure that MUST be on Neovim's runtimepath at startup.
  # All plugins are managed by lazy.nvim.
  startupPlugins.general.treesitter = with pkgs.vimPlugins; [
    nvim-treesitter.withAllGrammars
  ];
}
