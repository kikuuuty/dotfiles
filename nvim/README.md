# Neovim 設定 (Windows)

このフォルダは Windows 環境向けの Neovim 設定です。`nvim/install.bat` を実行すると、`nvim/nvim` を `%LOCALAPPDATA%\nvim` にシンボリックリンクします。

## 前提ツール

| 用途 | winget コマンド |
| ---- | --------------- |
| Neovim 本体 | `winget install -e --id Neovim.Neovim` |
| Git | `winget install -e --id Git.Git` |
| LLVM / Clang / clangd | `winget install -e --id LLVM.LLVM` |
| tree-sitter CLI | `winget install -e --id tree-sitter.tree-sitter-cli` |
| .NET 10 SDK (C# LSP 用) | `winget install -e --id Microsoft.DotNet.SDK.10` |
| CMake | `winget install -e --id Kitware.CMake` |
| ripgrep | `winget install -e --id BurntSushi.ripgrep.MSVC` |

Treesitter には Neovim 0.12 以降を使います。parser のビルドには `tree-sitter` CLI 0.26.1 以降、`tar`、`curl`、C compiler が必要です。C/C++ LSP と native plugin build のため、`clangd` と `cmake` も PATH から使える状態にしてください。lualine のアイコン表示には Nerd Font があると見やすくなります。

`telescope-fzf-native.nvim` を MSVC でビルドするには、Visual Studio Build Tools の「C++ によるデスクトップ開発」（MSVC、Windows SDK）をインストールします。Visual Studio に同じワークロードが入っていれば、Build Tools の追加は不要です。

## インストール

権限のある Command Prompt で `nvim/install.bat` を実行します。

```bat
nvim\install.bat
```

初回起動時に `nvim/nvim/lua/config/lazy.lua` が lazy.nvim を取得し、`nvim/nvim/lua/plugins/*.lua` の plugin spec を読み込みます。

## 構成

- `nvim/nvim/init.lua`: エントリポイント。`config.options`、`config.lazy`、`config.keymaps` を読み込みます。
- `nvim/nvim/lua/config/options.lua`: Windows/Japanese 前提の基本オプション。UTF-8、DOS 改行、BOM、`autochdir`、永続アンドゥなどを設定します。
- `nvim/nvim/lua/config/lazy.lua`: lazy.nvim の bootstrap と plugin 読み込み設定。
- `nvim/nvim/lua/config/keymaps.lua`: ウィンドウ移動、検索移動、Diagnostic、LSP、Visual sort など Neovim 標準機能のキーマップ。
- `nvim/nvim/lua/plugins/*.lua`: lazy.nvim で読み込む plugin 設定。Telescope と LuaSnip のキーマップはそれぞれの spec の `init` で登録し、プラグイン本体は従来どおり遅延読み込みします。
- `nvim/nvim/after/ftplugin/lua.lua`: Lua ファイルだけ indent 幅を 2 にします。
- `nvim/nvim/after/ftplugin/cpp.lua`: C++ で標準 `cindent` と `cinoptions` を設定し、`[[nodiscard]]` などの属性や `template <...>` の直後、指定初期化子、コンストラクタの初期化リストと本体、ラムダ式のインデントを補正します。

## UI

- colorscheme は `catppuccin-macchiato` です。colorscheme 側の italic は無効化しています。
- statusline は `lualine.nvim` です。起動後の `VeryLazy` でアイコンの依存プラグインと一緒に読み込み、filename、Git branch、diff、diagnostics、LSP status、encoding、fileformat、location、progress を表示します。
- Git ブランチはファイルのディレクトリ（無名バッファでは作業ディレクトリ）を基準に非同期で取得します。detached HEAD は `detached@短縮SHA`、Git 管理外は `untracked` と表示します。
- GUI 向けのフォントと行間は `config.options` で設定します。`guifont` には `Cascadia Mono,Yu Gothic:h11` を指定しています。

## 補完

- 補完は `blink.cmp` と LuaSnip を使います。
- `blink.cmp` は挿入モードかコマンドラインに入ったとき、LuaSnip は挿入モードに入ったときに読み込みます。各プラグインのコマンドも直接実行できます。
- `blink.cmp` は入力中に補完メニューを自動表示します。`<C-Space>` でも手動表示できます。
- 候補移動は `<Tab>` / `<C-n>` / `<Down>` と `<S-Tab>` / `<C-p>` / `<Up>`、候補確定は `<CR>` です。
- `preselect = false`、`auto_insert = true` です。最初の候補は事前選択せず、候補選択中は選択候補を本文へ反映します。
- ghost text は無効です。
- documentation は候補選択中に 200ms 後に自動表示します。
- 補完 source は `lsp`、`buffer`、`snippets`、`path` です。fuzzy sort は完全一致を優先します。

## LSP

- C、C++、Lua、C# のファイルを開くと LSP と Mason を読み込みます。`:Mason` などの管理コマンドも直接実行できます。
- Mason は `lua_ls` と `csharp_ls` を自動インストールします。
- `mason-lspconfig.nvim` は `automatic_enable = false`。LSP は `nvim-lspconfig.lua` で `clangd`、`lua_ls`、`csharp_ls` を手動有効化しています。
- `clangd` は `--background-index`、`--clang-tidy`、`--header-insertion=iwyu`、`--completion-style=detailed`、`--function-arg-placeholders`、`--fallback-style=llvm`、`--query-driver=**/cl.exe,**/cl.EXE,**/clang*.exe,**/clang*.EXE` を指定しています。
- `clangd` の root marker は `.clangd` と `compile_commands.json`、対象 filetype は `c` / `cpp` です。
- `lua_ls` は `vim` global を diagnostic の既知 symbol として扱います。
- C# は `.sln`、`.slnx`、または `.csproj` のあるプロジェクト内で `.cs` を開くと `csharp_ls` が起動します。初回は `:Mason` で `csharp-language-server` のインストール完了を確認し、必要なら `.cs` を開き直してください。接続は `:checkhealth vim.lsp` で確認できます。
- LSP rename の入力欄は既存名を初期値にせず、空欄から入力します。

## Treesitter

- `nvim-treesitter` の `main` を使います。旧 `master` からの移行時は `:Lazy update nvim-treesitter` を実行して Neovim を再起動します。
- 起動時に `c`、`cpp`、`c_sharp`、`lua`、`python`、`json` の不足分を非同期でインストールします。プラグイン更新時は `:TSUpdate` が走り、手動でも実行できます。
- 6言語のハイライトには Neovim の Tree-sitter を使います。C# (`.cs`) のインデントには Neovim 標準の `GetCSIndent`、Lua、Python、JSON のインデントには `nvim-treesitter` を使います。
- C と C++ のインデントには標準の `cindent` を使います。C++ では `after/ftplugin/cpp.lua` で既存の補正を適用します。

## Telescope

- Telescope は検索キーを押すか、`:Telescope` を実行したときに fzf 拡張と一緒に読み込みます。
- `<leader>/`（現在のバッファ内検索）と `<leader>f`（リポジトリ内検索）は Insert モードで開きます。その他は Normal モードで開きます。Telescope の Normal モードで `/` を押すと検索語の末尾から、`i` を押すとカーソル位置から入力できます。
- 通常の編集画面では `<C-p>` で Git 管理ファイル検索を開きます。Git 管理外ではメッセージのみ表示します。quickfix では上へ移動します。
  - 画面中央（幅 75%、高さ 60%）にプレビューなしで、アイコン、ファイル名（30 桁、長い場合は中央を省略）、薄い色のディレクトリを表示します。検索と並び順には省略前のパスを使います。
- `<leader>o` は `<C-p>` と同じレイアウトで、存在するファイルを最近開いた順に表示します。現在の Git ルート（Git 管理外では作業ディレクトリ）からの相対パスを使い、範囲外はホームを `~` に短縮するか、ドライブ名を含むパスで表示します。
- Git 管理ファイル検索、最近開いたファイル、バッファ一覧、grep の入力欄は下部にあります。
- 入力欄の右端には「現在の選択位置 / 絞り込み後の候補数」を表示します。候補がないときは `0 / 0` です。
- Telescope の候補は Insert / Normal モードともに `<C-n>` で次へ、`<C-p>` で前へ移動します。
- 両モードで `<C-e>` / `<C-y>` は候補一覧を1行下 / 上にスクロールします。選択中の候補が画面外に出るときだけ選択も移動します。全候補が1画面に収まるときや、スクロール方向の端に達したときは動きません。
- 両モードで `<C-d>` / `<C-u>` は選択を半ページ下 / 上に移動し、先頭・末尾で止まります。全候補が1画面に収まるときは一覧を固定します。`<PageDown>` / `<PageUp>` はプレビューを半ページ下 / 上にスクロールします。
- `<leader>f` は Git repository root 全体を live grep します。`autochdir` 有効時に、開いているファイルの子ディレクトリだけを検索しないためです。
- `<leader>g` はカーソル下の単語を repository root 全体で grep します。
- `<leader>gy` は無名レジスタ（`"`）の内容を grep します。yank 後に削除や変更をすると、その内容が検索対象になります。
- `<leader>g*` はクリップボードのテキストを grep します。
- `<leader>/` は現在のバッファを fuzzy 検索します。一覧には行番号と行頭の空白を除いたコードだけを表示します。
- `<leader>b` はプレビューなしでバッファを最近使った順に表示します。直前のバッファがあれば最初に選択され、Enter で戻れます。
  - `●` は現在、`○` は直前、`+` は未保存、`=` は読み取り専用です。ファイル名の右に Git ルートからの相対ディレクトリを表示し、リポジトリ外のバッファも一覧に残します。
- `<leader>q` は診断一覧です。先頭の `E`（エラー）、`W`（警告）、`I`（情報）、`H`（ヒント）を色分けし、ファイル名、行番号、診断メッセージを表示します。
- `<leader>h` はヘルプを検索します。
- `<leader>k` は `<C-p>` と同じレイアウトでキーマップを検索します。モード（N / I / V / C）、キー（16 桁）、説明、カテゴリを表示し、バッファローカルの割り当てには `@` を付けます。
  - 先頭のスペースは `<leader>` と表示し、`<Plug>` は一覧から除外します。キー、説明、カテゴリで絞り込み、Enter で選択したキーを実行できます。
- LSP の `<leader>gd`（定義）、`<leader>gr`（参照）、`<leader>gt`（型定義）、`<leader>gi`（実装）は、候補が1件なら直接移動します。`<leader>gI` は呼び出し元の使用箇所、`<leader>go` は呼び出し先のシンボル位置を一覧にします。
- grep と LSP の一覧では、ファイル名（24 桁、長い場合は中央を省略）、行番号（5 桁右揃え）、行頭の空白を除いたコードを表示します。選択中のファイルのパスはプレビューのタイトルで確認できます。
- その他の一覧では標準の `path_display` 設定で `filename.ext (path/to/parent/)` 形式にし、括弧内を薄く表示します。
- `telescope-fzf-native.nvim` は smart case の fuzzy sorter として使います。
- `telescope-fzf-native.nvim` は Windows 用の独自 build 関数を持ち、CMake configure/build 後に `libfzf.dll` を期待位置へ移します。

## よく使う Keymap

- `<C-p>` は通常の編集画面で Git 管理ファイル検索を開き、Telescope と quickfix では前の候補に移動します。
- `<leader>f`: repository 全体を live grep。
- `<leader>g`: カーソル下の単語を repository 全体で grep。
- `<leader>gy`: 無名レジスタの内容を grep。
- `<leader>g*`: クリップボードのテキストを grep。
- `<leader>/`: 現在 buffer 内を fuzzy 検索。
- `<leader>b`: buffer 一覧。
- `<leader>o`: 最近開いたファイル。
- `<leader>q`: Telescope で diagnostic 一覧。
- `<leader>h`: help 検索。
- `<leader>k`: keymap 一覧。
- Visual mode の `<leader>s`: 選択範囲をアルファベット順にソート。`#include` 行の整理に使います。
- `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>`: window 移動。
- `n` / `N`: 検索結果へ移動して画面中央に表示。
- `[d` / `]d`: 前後の diagnostic へ移動。
- `<leader>e`: 現在位置の diagnostic を表示。
- `<leader>rn`: LSP rename。
- Insert mode の `<C-K>`: LuaSnip snippet を展開。
- Insert / Select mode の `<C-l>` / `<C-h>`: LuaSnip の次 / 前の位置へ jump。
- Insert / Select mode の `<C-e>`: LuaSnip の choice を切り替え。

### LSP の移動と検索

| LSP | Telescope | 機能 | 用途 |
|---|---|---|---|
| `gd` | `<leader>gd` | 定義へ移動 | 関数の中身を読む |
| `gD` | — | 宣言へ移動 | ヘッダーの宣言を確認する |
| — | `<leader>gr` | 参照一覧 | 使用箇所を調べる |
| `gt` | `<leader>gt` | 型定義へ移動 | 変数の型を調べる |
| — | `<leader>gi` | 実装へ移動 | オーバーライド先を調べる |
| — | `<leader>gI` | 呼び出し元一覧 | この関数をどこから呼ぶか調べる |
| — | `<leader>go` | 呼び出し先一覧 | この関数が何を呼ぶか調べる |

## 確認

設定の読み込み確認は repo root から実行します。

```bat
nvim --headless -u nvim/nvim/init.lua "+qa"
```

実行時依存の確認には `:Lazy`、`:Mason`、`:TSUpdate` を使います。
