{
  pkgs,
  user,
  lib,
  config,
  ...
}:

let
  # dotfile を Nix ストアにコピーせず、リポジトリ実体を指す symlink を張ります。
  # これによりリポジトリ側を編集すると即反映され（nvim の lazy-lock.json 更新なども）、
  # 宣言的管理（home-manager）と編集しやすさを両立します。
  repo = "${config.home.homeDirectory}/dotfiles";

  # Claude Code / Codex のグローバル規約。共通本文 agents/common.md にハーネス別ヘッダ
  # (agents/{claude,codex}-header.md) を結合して生成する。symlink ではなく text 生成
  # なので、agents/ を編集したあとは switch が必要。
  readAgents = name: builtins.readFile (../../agents + "/${name}");
  claudeGlobalMd = readAgents "claude-header.md" + "\n" + readAgents "common.md";
  codexGlobalMd = readAgents "codex-header.md" + "\n" + readAgents "common.md";
in
{
  imports = [
    ./starship.nix
    ./fish.nix
    ./git.nix
  ];

  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = user;
  # ホームディレクトリはプラットフォーム毎に異なります（macOS は /Users、Linux は /home）。
  home.homeDirectory = lib.mkForce (
    if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${user}" else "/home/${user}"
  );

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.05"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  #
  # CLI ツールは原則ここ（Nix）で一元管理します。aqua / Homebrew は
  # nixpkgs に存在しないものだけを担当します（aqua: tracer/tfenv/lambroll、
  # Homebrew: git のブートストラップと python@3.9、および GUI casks）。
  # バージョンは aqua のような個別ピンではなく flake.lock（nixpkgs リビジョン）で固定され、
  # `nix flake update` でまとめて更新されます。
  home.packages = [
    # CLI（汎用）
    pkgs.eza
    pkgs.bat
    pkgs.aws-nuke
    pkgs.gh
    pkgs.jq
    pkgs.jnv
    pkgs.fd
    pkgs.ripgrep
    pkgs.repgrep
    pkgs.sd
    pkgs.ast-grep
    pkgs.ghq
    pkgs.grpcurl
    pkgs.circleci-cli
    pkgs.wget
    pkgs.rclone
    pkgs.git-crypt
    pkgs.gnupg
    pkgs.global
    pkgs.neovim
    # ngrok は Homebrew cask から移行（unfree のため allowUnfreePredicate に追加済み）。
    pkgs.ngrok
    # 履歴書き換え用ツール。従来は ad-hoc に brew install していました。
    pkgs.git-filter-repo
    # GitHub ダッシュボード TUI。設定は後続フェーズで管理します。
    pkgs.gh-dash
    # ターミナル常駐のエージェントマルチプレクサ（https://herdr.dev）。
    # nixpkgs 版ではなく公式 flake 版（flake.nix の herdrOverlay で差し替え。
    # https://herdr.dev/docs/install/#install-with-nix）。
    pkgs.herdr
    # レビュー志向のターミナル diff ビューア（https://www.hunk.dev）。
    pkgs.hunk

    # コンテナ / クラウド / インフラ
    pkgs.docker-client
    pkgs.docker-compose
    pkgs.docker-buildx
    pkgs.buildkit
    pkgs.awscli2
    pkgs.google-cloud-sdk
    pkgs.kubectl
    pkgs.packer
    pkgs.tflint
    pkgs.ecspresso

    # ビルド / proto / DB
    pkgs.protobuf
    pkgs.buf
    # protoc プラグイン群（go install から移行）
    pkgs.protoc-gen-doc
    pkgs.protoc-gen-go
    pkgs.protoc-gen-go-grpc
    pkgs.grpc-gateway
    # mysql80 は 2026-04-30 に EOL となり nixpkgs から削除されたため、8.4 LTS へ移行。
    pkgs.mysql84
    # postgresql_14 は EOL となり nixpkgs から削除されたため、18 へ移行。
    pkgs.postgresql_18
    pkgs.percona-toolkit
    pkgs.redis
    # DB マイグレーションツール（go install から移行）
    pkgs.sql-migrate

    # Python ツールチェイン
    pkgs.uv
    pkgs.ruff

    # 言語ランタイム
    # Go は Go1 互換性保証 + go.mod の toolchain 機構（GOTOOLCHAIN=auto）で
    # プロジェクト毎のバージョンを自動取得するため Nix の単一バージョンで足ります。
    # Deno も自己更新が不要なので Nix 管理にします。
    # Node / Python はバージョン切替のため mise を使います（programs.mise 参照）。
    pkgs.go
    pkgs.deno
    pkgs.zig

    # Go 補助ツール（go install から移行）
    pkgs.gow

    # JavaScript / Web
    pkgs.biome
    # corepack も pnpm 用のシム（bin/pnpm）を提供し pkgs.pnpm と衝突するため、
    # 明示的にインストールした pkgs.pnpm を優先させます。
    (lib.hiPrio pkgs.pnpm)
    # corepack（npm から移行）
    pkgs.corepack

    # Rust 補助ツール（cargo install から移行）
    pkgs.cargo-update
    pkgs.cargo-expand
    pkgs.cargo-generate
    pkgs.cargo-make
    pkgs.cargo-nextest
    pkgs.protoc-gen-prost-crate
    pkgs.tokio-console

    # Linter / Formatter
    pkgs.shellcheck
    pkgs.shfmt
    pkgs.actionlint
    pkgs.hadolint
    pkgs.stylua

    # Language Server
    pkgs.astro-language-server
    pkgs.bash-language-server
    pkgs.lua-language-server
    # terraform-ls は aqua で管理します（nixpkgs 版はプロバイダースキーマを埋め込んでいないため。aqua.yaml を参照）
    pkgs.yaml-language-server
    pkgs.kotlin-language-server
    # gopls（go install から移行）
    pkgs.gopls
    # python-lsp-server（uv から移行）
    pkgs.python3Packages.python-lsp-server

    # Nix
    pkgs.nixd
    pkgs.nixfmt
  ]
  ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    # GNU userland（macOS の BSD 版を置き換えます。Linux はネイティブに備えるため不要）
    pkgs.coreutils
    pkgs.gnused
    pkgs.gnugrep
    pkgs.gawk

    # lima は macOS で docker を動かすための VM です（Linux では不要）。
    pkgs.lima
  ];

  # Using Home Manager to manage these programs
  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  # Node / Python のバージョンマネージャ（asdf から移行）。
  # パッケージ導入と fish 統合のみ Nix に任せ、グローバル設定はリポジトリ実体
  # （mise/config.toml、下の xdg.configFile で symlink）に置きます。
  # 実体のインストールは script/install.sh の `mise install` が担います。
  programs.mise = {
    enable = true;
    enableFishIntegration = true;
  };

  # シェル履歴（fish 標準履歴の置き換え）。設定はリポジトリ実体（atuin/config.toml）。
  programs.atuin = {
    enable = true;
    # fish への init 注入（`atuin init fish`）は home-manager ではなく
    # リポジトリ実体（fish/interactive.fish）で行う。init に渡すフラグ
    # （例: --disable-up-arrow で上キーを fish 標準の履歴遡りにする）を
    # rebuild なしで編集・即時反映できるようにするため。
    enableFishIntegration = false;
  };

  # docker CLI プラグインを Nix 提供のバイナリで賄います（従来は cargo-make が
  # curl で ~/.docker/cli-plugins に取得していました）。docker はこのディレクトリを
  # 探索するため、Nix ストアのバイナリを symlink します。
  home.file.".docker/cli-plugins/docker-compose".source = "${pkgs.docker-compose}/bin/docker-compose";
  home.file.".docker/cli-plugins/docker-buildx".source = "${pkgs.docker-buildx}/bin/docker-buildx";

  # hunk 同梱の Agent Skill（hunk-review）を Agent ツール群へ配布します。
  # ソースは pkgs.hunk のパッケージ出力（switch のたび home-manager が張り直すため、
  # 生の store パスを直に指すのと違い hunk 更新後も dangling しません）。
  # ~/.agents/skills を一次配置とし、~/.claude/skills は既存スキル群と同じく
  # ~/.agents/skills 側を指すチェーンにします。~/.claude-retty/skills は
  # ~/.agents/skills を丸ごと指す symlink のため、追加設定なしで自動反映されます。
  home.file.".agents/skills/hunk-review".source = "${pkgs.hunk}/share/skills/hunk/hunk-review";
  home.file.".claude/skills/hunk-review".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.agents/skills/hunk-review";

  # 設定ファイル（リポジトリ実体を指す symlink）。従来 cargo-make の link_* が
  # 張っていた symlink を home-manager に移管します。
  # Codex CLI の設定（リポジトリ実体を指す symlink で即時反映）。config.toml は
  # Codex 自身も書き換える（marketplace の last_updated、hooks.state、projects の
  # trust_level 等）が、symlink 越しに書き込み symlink は壊さないことを確認済み。
  # そのため Codex 操作のたびにリポジトリ実体が更新され差分が出る（意図どおり）。
  # auth.json など秘密を含むファイルは対象外。既存の実ファイルは force で置き換える。
  home.file.".codex/config.toml" = {
    source = config.lib.file.mkOutOfStoreSymlink "${repo}/codex/config.toml";
    force = true;
  };
  # Claude Code / Codex のグローバル規約（let の claudeGlobalMd / codexGlobalMd 参照）。
  # ~/.claude-retty は Claude Code の別プロファイルで、同じ内容を配る。
  # 既存の実ファイル・手動 symlink は force で置き換える。
  home.file.".claude/CLAUDE.md" = {
    text = claudeGlobalMd;
    force = true;
  };
  home.file.".claude-retty/CLAUDE.md" = {
    text = claudeGlobalMd;
    force = true;
  };
  home.file.".codex/AGENTS.md" = {
    text = codexGlobalMd;
    force = true;
  };
  home.file.".profile".source = config.lib.file.mkOutOfStoreSymlink "${repo}/.profile";
  home.file.".vimrc".source = config.lib.file.mkOutOfStoreSymlink "${repo}/.vimrc";

  xdg.configFile = {
    "nvim".source = config.lib.file.mkOutOfStoreSymlink "${repo}/nvim";
    "wezterm".source = config.lib.file.mkOutOfStoreSymlink "${repo}/wezterm";
    # GitHub CLI 関連（gh / gh-dash）の設定はリポジトリの github-cli/ 配下にまとめています。
    # gh はディレクトリ単位ではなくファイル単位で symlink します。hosts.yml には
    # 認証情報が含まれるため、リポジトリには含めずローカルの実ファイルのままにします。
    "gh/config.yml".source = config.lib.file.mkOutOfStoreSymlink "${repo}/github-cli/gh/config.yml";
    "gh-dash".source = config.lib.file.mkOutOfStoreSymlink "${repo}/github-cli/gh-dash";
    # mise / atuin は programs.* でパッケージと fish 統合だけ有効化し、
    # 設定ファイルはリポジトリ実体への symlink にします（編集が即時反映される）。
    "mise/config.toml".source = config.lib.file.mkOutOfStoreSymlink "${repo}/mise/config.toml";
    "atuin/config.toml".source = config.lib.file.mkOutOfStoreSymlink "${repo}/atuin/config.toml";
    "herdr/config.toml".source = config.lib.file.mkOutOfStoreSymlink "${repo}/herdr/config.toml";
    # herdr-reviewr プラグイン(herdr plugin install で導入)の設定も symlink で即時反映。
    "herdr/plugins/config/persiyanov.reviewr/config.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${repo}/herdr/plugins/config/persiyanov.reviewr/config.toml";
    # hunk（ターミナル diff ビューア）の設定。リポジトリ実体を指す symlink で即時反映。
    "hunk/config.toml".source = config.lib.file.mkOutOfStoreSymlink "${repo}/hunk/config.toml";
    # revdiff (Homebrewで入れる差分レビューのTUI) の設定とテーマ。revdiffは~/.config/revdiff/へ
    # 内蔵テーマ (--init-themes) とレビュー履歴 (history/) を書き出すため、ディレクトリごとではなく
    # ファイル単位でsymlinkする。
    "revdiff/config".source = config.lib.file.mkOutOfStoreSymlink "${repo}/revdiff/config";
    "revdiff/themes/kanagawa-wave".source =
      config.lib.file.mkOutOfStoreSymlink "${repo}/revdiff/themes/kanagawa-wave";
    # textlint の設定と依存はリポジトリで管理します。
    "textlint".source = config.lib.file.mkOutOfStoreSymlink "${repo}/textlint";
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/takahiko-yamashita/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR = "emacs";
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
