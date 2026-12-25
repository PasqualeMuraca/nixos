# Neovim con LazyVim, configurato tramite Home Manager.
#
# LazyVim non e' un pacchetto unico in nixpkgs: e' una configurazione di
# Neovim gestita dal plugin manager lazy.nvim. Qui installiamo Neovim e
# lazy.nvim tramite Nix; al primo avvio di `nvim`, lazy.nvim scarica LazyVim
# e i suoi plugin in `~/.local/share/nvim/lazy/`.
# Per aggiornarli si usa `:Lazy update` dentro Neovim (restano fuori da Nix).
{ pkgs, ... }:
{
  programs.neovim = {
    enable = true;

    # Usa `nvim` come editor predefinito (EDITOR/VISUAL) per i programmi CLI.
    defaultEditor = true;

    # Crea anche i comandi `vi`, `vim` e `vimdiff` puntando a Neovim.
    viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;

    # Unico plugin gestito da Nix: lazy.nvim (il plugin manager di LazyVim).
    # Il plugin LazyVim e il resto verranno installati da lazy.nvim al primo avvio.
    plugins = [ pkgs.vimPlugins.lazy-nvim ];

    # init.lua generato da Home Manager.
    initLua = ''
      -- Leader: spazio come leader globale, backslash come leader locale.
      -- Va impostato PRIMA di require("lazy").setup, perche' LazyVim lo legge
      -- quando costruisce le scorciatoie.
      vim.g.mapleader = " "
      vim.g.maplocalleader = "\\"

      -- Avvia lazy.nvim con la specifica ufficiale di LazyVim.
      -- `import = "lazyvim.plugins"` fa caricare a LazyVim i suoi plugin di base.
      require("lazy").setup({
        spec = {
          { "LazyVim/LazyVim", import = "lazyvim.plugins" },
        },
      })
    '';

    # Programmi che devono essere nel PATH di Neovim (dentro il wrapper).
    # LazyVim li cerca con `:checkhealth`:
    # - git: clone dei plugin gestiti da lazy.nvim;
    # - ripgrep (rg) e fd: ricerca file/testo;
    # - lazygit: interfaccia Git richiamata da LazyVim;
    # - gcc, gnumake, tree-sitter: compilazione parser Treesitter;
    # - unzip, curl, wget: download di plugin/parser;
    # - nodejs: utile per alcuni server LSP/extra di LazyVim.
    extraPackages = with pkgs; [
      git
      ripgrep
      fd
      lazygit
      gcc
      gnumake
      unzip
      curl
      wget
      tree-sitter
      nodejs
    ];
  };
}
