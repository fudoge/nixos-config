{
  config,
  pkgs,
  lib,
  ...
}: {
  # zsh configuration
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;

    shellAliases =
      {
        ls = "eza --icons";
        k = "kubectl";
        kubectl = "kubecolor";
        tf = "terraform";
        cl = "clear";
        cd = "z";
        cdr = "z $(git rev-parse --show-toplevel)";
        cat = "bat";
        sk = "sk --preview='bat {} --color=always'";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        pokefetch = "pokeget random --hide-name | fastfetch --file-raw -";
        tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
        activate_conda = "source /opt/anaconda3/etc/profile.d/conda.sh && conda activate";
      };

    history.size = 10000;
    history.path = "$HOME/.zsh_history";
    history.ignoreAllDups = true;

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "zoxide"
      ];
    };

    initContent = lib.mkMerge [
      (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (lib.mkBefore ''
        # Restore Home Manager and the Nix CLI in shells inheriting a stale PATH.
        typeset -U path
        path=("/etc/profiles/per-user/$USER/bin" /nix/var/nix/profiles/default/bin $path /opt/homebrew/bin /opt/homebrew/sbin)
      ''))
      ''
        # kubecolor 0.7.1 does not register completion for its own command name.
        # Use kubectl's completion for both aliases as well as the real command.
        compdef _kubectl kubectl kubecolor k

        source ${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
        export PATH=$PATH:~/.local/bin
      ''
    ];
  };
}
