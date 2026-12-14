# starter

omni-stove の共通設定をリポジトリに入れる 1 行。設定そのものは持たず、各 kit のインストーラを順に呼ぶ。

| 順 | 呼ぶもの | 入るもの |
| --- | --- | --- |
| 1 | [skill-kit](https://github.com/omni-stove/skill-kit) の `install.sh` と `skill-kit <domain> sync` | スキル・hook・refs (`.claude/` `.agents/`) |
| 2 | skill-kit の `init` スキルのスクリプト | `Makefile` `mise.toml` `.mise/tasks.toml`、`AGENTS.md` のルール、hook の登録 |
| 3 | [omni-stove/.github](https://github.com/omni-stove/.github) の `install.sh` | 共通 workflow の呼び出し、ラベル、ruleset |

## 使い方

入れたいリポジトリ (空のディレクトリでもよい) で実行する。`git` と `curl` が要り、workflow を入れるなら `bash` も要る。

```sh
curl -fsSL https://raw.githubusercontent.com/omni-stove/starter/main/install.sh | sh -s -- code --review --fix --ruleset
```

- 最初の引数は skill-kit のドメイン (`code` | `game` | `story` | `music`)。省くと前回のドメイン、初回は `code`。
- `--no-workflows` を付けると 3 を飛ばす。
- それ以外のオプションはそのまま omni-stove/.github の `install.sh` に渡る (`--review` `--fix` `--auto-merge` `--issue-worker` `--unblock` `--proposer` `--ruleset` など)。

出力の `todo` `target` `tool` の行が残りの手作業。片付けたら `make setup` を実行してコミットする。
エージェントがいるなら、`init` スキルが mise 側を、`automation` スキルが workflow 側を仕上げる。

同じコマンドをもう一度実行すると、各 kit が自分の生成物を最新の形に更新する。人が書いた部分は各 kit が残す。

## 開発

```sh
make setup   # mise のツールと skill-kit を入れる
make lint    # shellcheck + actionlint
make test    # bats (install.bats)
```
