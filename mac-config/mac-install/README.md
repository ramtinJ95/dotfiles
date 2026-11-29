# macOS setup with Macarchy

Macarchy owns the managed desktop, terminal/editor configuration, selected
packages and themes. Dotfiles owns portable inputs and unrelated personal assets.
Requires Apple Silicon, macOS 26, Homebrew and Xcode Command Line Tools.

## Fresh installation

Install Command Line Tools (`xcode-select --install`) and Homebrew using its
official instructions at https://brew.sh first. Then:

```sh
git clone git@github.com:ramtinJ95/dotfiles.git ~/dotfiles
cd ~/dotfiles
mac-config/mac-install/install.sh
```

The saved Macarchy profile resolves its standard native paths relative to its
physical source in `~/dotfiles`. If you choose a deeper/different clone layout,
review those relative paths before setup; Stow links do not change their base.

The script:

1. Offers to install missing bootstrap formulae: Stow and Macarchy. Homebrew
   still enforces its own tap/formula trust requirements.
2. Runs `scripts/dotfiles stow mac` using the ownership rules below.
3. Displays `macarchy setup plan` and stops without claiming setup is complete.

Resolve the plan’s manual prerequisites, review its package/configuration/native
preference changes, then use its exact approval flags:

```sh
macarchy setup apply  # add the approval flags and digests from your reviewed plan
macarchy setup doctor
```

Alternatively, `install.sh --apply <approval options>` prepares the inputs,
shows a fresh plan, and forwards your supplied options to `macarchy setup apply`.
It never extracts approval digests and approves them for you. Missing, stale or
insufficient approvals are rejected by Macarchy. Do not save approval digests
or adoption files in dotfiles; they describe one machine’s current state.

The saved profile uses Macarchy’s curated package set and personal opt-outs.
The old `Brewfile` is **not** applied in addition. Selected presets can still
require separate setup: run `scripts/pi-setup` for Pi (see the
[shared setup guide](../../common-config/README.md#pi-setup)) and
`scripts/agy-setup` for Antigravity CLI plugins (see
[Antigravity CLI setup](../../common-config/README.md#antigravity-cli-agy-setup)); Spotify’s first launch and Spicetify
initialization, and Accessibility grants are not bypassed by this script.
Spicetify’s saved machine-specific config/backup metadata is deliberately not
seeded; initialize its native configuration and follow Macarchy’s diagnostics.
Tmux plugin installation remains separate from Macarchy setup.

## What Stow owns

- `mac-config/mac-dotfiles/macarchy/.config/macarchy/profile.toml` is the portable
  profile. It includes the media-free bar layout.
- Intentional native inputs may live under the adjacent `overrides/` directory
  and be referenced from the profile. Relative paths resolve beside the actual
  profile source file, including when the profile is symlinked.
- Shared agent code/assets, Git, tmux and other selected personal packages remain
  Stow-managed.
- Herdr, Antigravity CLI (`agy`), Pi and Codex native config files are copied from their existing dotfile
  sources **only when absent**. They are regular local files, not symlinks.
  Restow preserves local changes. To propagate a personal change, deliberately
  update the seed and review the corresponding local config edit; do not copy
  generated theme colours back into the seed. Review machine-specific paths in
  these existing personal seeds when using a different username or directory.
  Pi's conversion and notes settings are also local seeds. `scripts/pi-setup`
  explicitly syncs these Pi seeds with backups; ordinary restow still preserves them.
  Pi custom-tool TOMLs are also real local files because the adapter ignores
  file symlinks; their scripts remain linked. `node scripts/pi-tools.mjs --sync`
  repairs tool discovery and retires checkout-owned old Herdr TUI adapters
  without running Stow. Pi agent control now uses Core's `agents` tool.

Neovim is the deliberate personal-tree exception: the helper links
`~/.config/nvim` to `mac-config/mac-dotfiles/nvim/.config/nvim` as a whole,
so new Lua files and writable `lazy-lock.json` edits remain in dotfiles.
An existing tree or different link blocks setup for explicit migration; it is
never adopted or overwritten. Four exact Macarchy theme links are Git-ignored,
not portable configuration. After cloning, use Macarchy's Configure → Neovim
flow to review preparation of the missing theme seams and connection before
normal startup. Theme generations stay in local Macarchy state.

Otherwise macOS Stow uses `--no-folding`: directories stay real and only individual input
files/assets become symlinks. This is load-bearing, not a cosmetic layout choice.
Pi credentials/runtime caches and generated Macarchy consumer palettes are
excluded from this Stow operation.

Package selection is explicit:

- `packages/common.txt`: shared packages, with macOS-specific writable-config exclusions.
- `packages/mac.txt`: active personal macOS packages and the Macarchy profile.
- `packages/mac-legacy.txt`: retained standalone provider sources, never automatically stowed.

Do not directly stow Kitty, SketchyBar, yabai, skhd, zsh or other legacy
provider packages over Macarchy. Their configuration is generated by Macarchy.
The old `set-defaults.sh`, Brewfile, Lua bar helpers and direct service startup
path are no longer run by `install.sh`. Arch’s Stow selection remains unchanged.

## Optional isolated home Tailscale

`mac-dotfiles/tailscale-home` is listed in `packages/mac.txt`. It links only
`~/.local/bin/ts-home` and the user LaunchAgent
`com.ramtin.tailscaled-home`; no credentials or home-machine inventory belong
in this package. The plist currently uses `/Users/ramtin` absolute paths.

Activation and personal-tailnet login are manual. Install the Homebrew
`tailscale` formula without starting its service. Create
`~/.local/state/tailscale-home` with mode 700, then explicitly link this package:

```sh
stow --no-folding -d mac-config/mac-dotfiles -t "$HOME" tailscale-home
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.ramtin.tailscaled-home.plist"
ts-home up --accept-dns=false --hostname=work-mac-home
```

Sign in with the personal account, not the work account. The daemon uses
userspace networking, its own socket/state, and loopback-only SOCKS5 (1055) and
HTTP (1056) proxies. Do not enable subnet routes, exit nodes, or sharing. Leave
the work Mac app and `/usr/local/bin/tailscale` untouched. Authentication state
and logs stay under `~/.local/state/tailscale-home`, outside this repository.
Keep personal SSH aliases in local `~/.config/ssh-home/config`, included at the
top of `~/.ssh/config`, with each ProxyCommand using the home daemon's socket.

## What stays outside dotfiles

`~/.config/macarchy` itself must be a **real local directory**, not a Stow
directory symlink. In particular, keep all of these local:

- `themes/`: packages installed by `macarchy theme install`, including imported assets;
- `generations/` and `current`: normalized themes and generated consumer output;
- `state/`, `run/`, `desktop/`, `environment/`, `keybindings/`, `screensaver/`;
- `machine.toml`, adoption approvals, backups and other machine-specific state.

Git and the Macarchy package’s Stow ignore rules allow only `profile.toml` and
intentional `overrides/` inputs. Merely ignoring generated files in Git would
not be enough: a folded directory link could still send writes into the repo.
Do not use plain directory-folding Stow or `--adopt` on the entire state tree.

Stow does not reinstall your imported themes or restore your active theme.
Install desired themes separately with `macarchy theme install`; their packages
and generated files remain local. Do not point Macarchy’s state root into dotfiles.

## Existing machines

Do not rerun the legacy installer, blindly unstow managed providers, or delete
owned symlinks. The new helper refuses runtime-bearing directory links and
conflicting files instead of guessing whether it can take ownership.

For the profile alone, first inspect the narrow nonmutating operation:

```sh
stow --no-folding --simulate -d mac-config/mac-dotfiles -t "$HOME" macarchy
```

If an ordinary local profile conflicts, compare it with the saved profile and
deliberately migrate that one input. Never use broad Stow adoption to resolve
conflicts with generated files. Once linked, editing the dotfile changes the
portable input; run Macarchy’s plan/apply to activate relevant changes.

### Existing Herdr directory links

Older Macarchy setups may own Herdr through a Stow directory link into dotfiles.
The ownership record pins that topology and resolved config path. Replacing the
link manually would invalidate the record; disabling the preset does not remove
that retained path ownership. Do not hand-edit the ownership ledger or tear down
all managed apps as an incidental Stow step.

Such a machine must defer the Herdr relocation until a supported scoped
migration is available. Its current Herdr theme updates can still affect the
dotfile source; the rest of the Macarchy theme tree can already remain local.
The full macOS helper deliberately stops at this old topology. The narrow
profile package can still be managed separately as above.

## Focused verification

```sh
bash scripts/test-macarchy-stow.sh
bash -n scripts/dotfiles mac-config/mac-install/install.sh
```

The test uses temporary fixtures: real runtime directories, profile links,
excluded machine/generated data, local config seeds, restow preservation,
legacy provider exclusion and refusal of unsafe pre-existing directory links.
It installs no packages, starts no services and changes no live app configuration.
Repository-wide `scripts/dotfiles doctor` remains available for the broader
shared/Arch configuration checks.
