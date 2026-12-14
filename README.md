# claudinho

Claude Code on a switchable model provider. `claudinho` starts Claude Code
with `--dangerously-skip-permissions --chrome` on whichever provider is
active. `claudinho-switch` changes the provider.
Plain `claude` is never touched.

The shell aliases select a provider without changing the active selection:

```sh
codexinho                 # cx / Codex through OmniRoute
grokinho                 # Grok through OmniRoute
```

Both aliases accept the same arguments as `claudinho`.
The original `claudinho` command remains available.

```sh
claudinho-switch          # list providers, * marks the active one
claudinho-switch cx       # make cx active
claudinho                 # run Claude Code on cx
claudinho-switch <name>   # make another provider active
claudinho                 # same command, now on that provider
```

The repo ships two providers: `cx` and `grok`. Both use OmniRoute on Proxmox.
Add others with `claudinho-switch add`.

## Files

| Path | Purpose |
| --- | --- |
| `claudinho.zsh` | The `claudinho` and `claudinho-switch` functions. Sourced from `~/.zshrc`. |
| `providers/cx.env` | Provider for OmniRoute on Proxmox with the GPT-6, GPT-6.2 and GPT-6.3 models. |
| `providers/grok.env` | Provider for Grok 4.7 through OmniRoute. |
| `providers/template.env` | Starting point for a new provider. |
| `install.sh` | Adds the `source` line to `~/.zshrc` and seeds `~/.config/claudinho`. |
| `claudinho.ps1` | Windows port of `claudinho.zsh` for PowerShell 5.1 and 7. Dot-sourced from `$PROFILE`. |
| `install.ps1` | Windows port of `install.sh`. Adds the line to `$PROFILE` and seeds `~\.config\claudinho`. |

Runtime state lives outside the repo:

| Path | Purpose |
| --- | --- |
| `~/.config/claudinho/providers/<name>.env` | One file per provider, mode 600, with its API key. |
| `~/.config/claudinho/current` | Name of the active provider. |

`claudinho` reads only these installed files. An edit to
`providers/<name>.env` in the clone does not change an installed provider,
because the installer copies a provider only when it does not exist yet.
To change a model, edit the installed file.

## Install

1. Clone the repo and run `install.sh` from the clone. It appends one
   `source` line to `~/.zshrc`, copies each provider from `providers/` that
   does not exist yet, and makes the first one active.
2. Put the API key in `~/.config/claudinho/providers/cx.env` on the
   `ANTHROPIC_AUTH_TOKEN` line.
3. Open a new shell, or run `source ~/.zshrc`.
4. Run `claudinho-switch`. The active provider shows `key:ok`.

### Windows

`claudinho.ps1` has the same commands and reads the same provider files as
the zsh version. It runs in Windows PowerShell 5.1 and in PowerShell 7.

1. Clone the repo and run the installer from the clone:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```

   It adds one dot-source line to `$PROFILE`, copies each provider from
   `providers\` that does not exist yet into `~\.config\claudinho\providers`,
   and makes the first one active. Each provider file is readable only by
   the current user (the Windows form of mode 600).
2. Put the API key in `~\.config\claudinho\providers\cx.env` on the
   `ANTHROPIC_AUTH_TOKEN` line. A provider file copied from a Mac works
   with no change.
3. Open a new PowerShell window.
4. Run `claudinho-switch`. The active provider shows `key:ok`.

Differences from zsh:

- To run one provider once, use `codexinho`, `grokinho`, or
  `$env:CLAUDINHO_PROVIDER = '<name>'`. Remove the variable after the run.
- The PowerShell version reads the provider file and does not run it. Only
  lines of the form `export NAME=value` count. A quoted value is
  literal: `$VAR` in a value is not expanded.
- PowerShell cannot start a native command in a subshell. `claudinho`
  sets the variables in the current process, starts Claude Code, and
  restores the earlier values when Claude Code exits.
- Keep `claudinho.ps1` and `install.ps1` ASCII-only. Windows PowerShell 5.1
  reads a file without a BOM in the ANSI code page.

## Commands

| Command | Effect |
| --- | --- |
| `claudinho [args]` | Run Claude Code on the active provider. Arguments pass through. |
| `claudinho-switch` | List providers with key state, URL and default model. |
| `claudinho-switch <name>` | Make `<name>` active. Persists across shells. |
| `claudinho-switch show` | Print the active provider file with the token hidden. |
| `claudinho-switch add <name>` | Create `<name>.env` from the template, mode 600. |
| `claudinho-switch bin` | Path of the real `claude` binary. |
| `claudinho-switch dir` | Path of the config folder. |

To run one provider once without switching:

```sh
CLAUDINHO_PROVIDER=<name> claudinho
```

## Provider files

A provider file is a list of plain `export` lines. `claudinho` sources it
in a subshell right before it starts Claude Code, so the variables exist
only for that run and never reach your shell. The usual contents:

| Variable | Meaning |
| --- | --- |
| `ANTHROPIC_BASE_URL` | The service's Anthropic-compatible endpoint. |
| `ANTHROPIC_AUTH_TOKEN` | The API key. Required. |
| `ANTHROPIC_MODEL` | Session default model. |
| `ANTHROPIC_DEFAULT_OPUS_MODEL`, `_SONNET_MODEL`, `_HAIKU_MODEL`, `_FABLE_MODEL` | Model for each `/model` alias. Haiku also covers background calls. |
| `ANTHROPIC_SMALL_FAST_MODEL` | Fallback for older Claude Code builds. Set to the haiku value. |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS` | Real window of the model, for models above 200K. |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | Compact at this size, for cost or gateway limits. |
| `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | `1` stops telemetry, error reports, update and fast mode checks for the run. |
| `CLAUDINHO_FLAGS` | Replaces the default `--dangerously-skip-permissions --chrome`. Set to `""` for no flags. |

### Add a provider

```sh
claudinho-switch add <name>
$EDITOR ~/.config/claudinho/providers/<name>.env
claudinho-switch <name>
claudinho
```

Fill in the URL, key and models from the service's docs. Nothing else in
the repo changes.

### The cx provider

`cx` points to OmniRoute on Proxmox at `http://192.168.13.33:20128`.
It serves the OpenAI GPT-6, GPT-6.2 and GPT-6.3 Codex models through an
Anthropic-compatible endpoint. No local proxy is required. The base URL
has no `/v1` suffix because Claude Code appends `/v1/messages`.
Keep the gateway key in the installed provider file, not in this repo. A model id
is `cx/gpt-<version>-<tier>-<effort>`, for example `cx/gpt-6.2-sol-max`.
The tiers are Astra, Sol, Terra and Luna, from strongest to cheapest. The
effort suffix is `low`, `medium`, `high`, `xhigh` or `max`; the `cx` catalog has no `ultra`.
The proxy rejects an unknown suffix with a catalog error.

| Slot | Model |
| --- | --- |
| Session default | `cx/gpt-6.2-sol-max` |
| opus | `cx/gpt-6.2-sol-max` |
| fable | `cx/gpt-6.3-astra-max` |
| sonnet | `cx/gpt-6.2-sol-medium` |
| haiku and background | `cx/gpt-6-luna-low` |

Sol is the coding default at a fifth of Astra's price. So the session
default and the opus slot use Sol at `max`, and only the fable slot
escalates to Astra, also at `max`. Luna is 20 times cheaper than Sol and
handles background calls. The sonnet slot, which runs most subagents, uses
Sol at `medium`.

Each slot uses the newest version of its tier: Astra is 6.3 and Sol is 6.2.
Luna has no 6.2 version yet, so it stays on 6.

The file also sets the window to 1M tokens. All four models have about
1.05M, and the proxy accepted a 260K-token request in a test.
Auto-compact runs at 270K, because OpenAI bills input above 272K at a
higher rate. The `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` line is
commented out, so a GPT-6 session can send non-essential traffic to
Anthropic, such as telemetry, error reports and update checks. Remove the
`#` to stop that traffic.

### The Grok provider

`grok` uses the existing xAI OAuth connection in OmniRoute, not the Grok CLI.
The gateway catalog lists `xao/grok-4.7` with tool calling and a 500K-token window.

| Slot | Model |
| --- | --- |
| Session default | `xao/grok-4.7` |
| fable and opus | `xao/grok-4.7` |
| sonnet | `xao/grok-4.7` |
| haiku and background | `xao/grok-4.7` |

All slots use Grok 4.7. No slot uses an older model or a synthetic effort suffix.
The provider sets Claude Code effort to `high` and retains the wrapper's existing flags.
An explicit `claudinho --effort xhigh` selects another client effort level.
The gateway's imported metadata does not declare Grok 4.7 effort tiers.
Client effort selection does not prove that the gateway forwards the same upstream effort.
Per-alias effort differences remain unconfigured until that path passes a request-level check.

Auto-compact starts at 400K within the 500K context window, as requested.
Requests above 200K prompt tokens can use xAI's higher long-context rates.
The compaction threshold is not a hard request limit or a measured cost guarantee.
The provider disables non-essential traffic.
Catalog metadata does not prove inference or tool-call behavior.
See the [official model page](https://docs.x.ai/developers/models/grok-4.7)
and [reasoning documentation](https://docs.x.ai/developers/model-capabilities/text/reasoning).

Select Grok for one run without changing the active provider:

```sh
CLAUDINHO_PROVIDER=grok claudinho
```

Or select it for future runs:

```sh
claudinho-switch grok
claudinho
```

Put the OmniRoute gateway key in the installed `grok.env`, as with `cx.env`.
Do not put an xAI upstream token in this file.

## How it works

`claudinho` reads the active name from `~/.config/claudinho/current`, or
from `CLAUDINHO_PROVIDER` when set. It finds the real `claude` binary with
`whence -p`, which skips aliases and functions. Then it opens a subshell,
unsets `ANTHROPIC_API_KEY`, sources the provider file, and `exec`s Claude
Code with the flags. When Claude Code exits, the subshell ends and the
variables are gone.

## Troubleshooting

**`command not found: claudinho`**
The file is not sourced in this shell. Run `source ~/.zshrc`.
On Windows (`The term 'claudinho' is not recognized`), open a new
PowerShell window, or run `. $PROFILE`.

**`no active provider`**
Run `claudinho-switch <name>` with one of the listed names.

**`ANTHROPIC_AUTH_TOKEN is empty`**
Put the key in the provider file named in the message.

**`cannot find the claude binary in PATH`**
Claude Code is not installed, or its folder is not in `PATH`.

**Connection or authentication errors**
Check the URL and key in the provider file. `claudinho-switch show` prints
the active file with the token hidden.

## Check without spending tokens

Put a stub `claude` script first in `PATH` and run `claudinho`. The stub
prints the flags and environment it received:

```sh
mkdir -p /tmp/stub && cat > /tmp/stub/claude <<'STUB'
#!/bin/sh
echo "args: $*"; env | grep -E '^(ANTHROPIC_|CLAUDE_CODE_)' | sort
STUB
chmod +x /tmp/stub/claude
PATH=/tmp/stub:$PATH claudinho
```
