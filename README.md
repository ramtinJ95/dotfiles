# Dotfiles

Personal configuration inputs for macOS and Arch Linux, managed with [GNU Stow](https://www.gnu.org/software/stow/). Macarchy owns the managed macOS environment and generated themes; Arch retains its standalone configuration.

## Platforms

### macOS
Macarchy-backed setup: Stow portable inputs and personal tools, then review and
apply Macarchy’s native package/configuration plan. Requires Apple Silicon,
macOS 26, Homebrew and Xcode Command Line Tools.

**Quick Start:**
```bash
mac-config/mac-install/install.sh
```

The first invocation prepares dotfiles and shows the plan; it does **not**
automatically approve or apply it. The old Brewfile and standalone provider
configs are retained as references, not installed by this path.

See [mac-config/mac-install/README.md](mac-config/mac-install/README.md) for detailed setup instructions.

### Arch Linux
Modular dotfiles managed with GNU Stow for a Hyprland-based desktop environment.

**Quick Start:**
```bash
scripts/dotfiles doctor
scripts/dotfiles stow arch
scripts/dotfiles install-inkline arch   # bash suggestions + highlighting
```

See [arch-config/arch-dotfiles/README.md](arch-config/arch-dotfiles/README.md) for detailed usage.

### Pi only (Arch or macOS)

To replicate Pi without installing desktop dotfiles, run `scripts/pi-setup`.
It installs the pinned Pi runtime and configured extensions, links shared agent assets, and
syncs portable settings and discoverable custom-tool files with backups.
Agent coordination uses Herdr Core's `agents` tool; window changes use `herdr-app`.
See [Pi setup](common-config/README.md#pi-setup)
for prerequisites, authentication, and updating an existing machine.

### Antigravity CLI (`agy`) only (Arch or macOS)

To replicate Antigravity CLI (`agy`) without installing desktop dotfiles, run
`scripts/agy-setup`. It links shared `.agents` skills and the `agy` statusline,
merges portable `statusLine` settings into `~/.gemini/antigravity-cli/settings.json`
with a backup, clones or fast-forwards [agy-plugins](https://github.com/ramtinJ95/agy-plugins),
and validates and installs its plugins (including `shepherdr`).
See [Antigravity CLI setup](common-config/README.md#antigravity-cli-agy-setup).

## What's Included

### Shared Configurations
- **Agents** - Canonical user-level `.agents/AGENTS.md` and `.agents/skills` tree for shared agent instructions and skills
- **Antigravity CLI (`agy`)** - Shared statusline (`~/.gemini/antigravity-cli/statusline.sh`), seeded `settings.json`, and `scripts/agy-setup` for [agy-plugins](https://github.com/ramtinJ95/agy-plugins)
- **Pi** - Pi agent configuration, extensions, and skills

### macOS Specific
- **Macarchy profile** - Portable provider, preset, package and bar choices
- **Macarchy-managed tools** - Yabai/skhd, SketchyBar, Kitty, zsh, Neovim and daily tools
- **Personal assets** - Agent tools, Git, tmux and Spicetify behavior assets
- **Native config seeds** - Herdr, Pi and Codex get local writable copies when absent

### Arch Linux Specific
- **Hyprland** - Wayland compositor (Omarchy quattro Lua config)
- **Omarchy shell** - Bar layout, idle/lock timings, and theme-set hook
- **Bash + inkline** - zsh-style autosuggestions and syntax highlighting ([inkline](https://github.com/ramtinJ95/inkline), installed with `scripts/dotfiles install-inkline arch`)
- **TLP** - Power management
- **Kitty, Ghostty, k9s** - Arch desktop and terminal tooling

### Platform Packages With Similar Names

Some packages exist in both platform trees because most of their files still
differ by operating system. `claude` and `codex` share their global instruction
file through symlinks, but keep platform-specific commands, settings, runtime
state, and skills in the platform trees for now.

## Theme

Macarchy supplies the active macOS theme. Installed theme packages, imported
wallpapers, generated palettes and runtime state stay outside dotfiles under
the real `~/.config/macarchy` directory. Only its profile and intentional
override inputs are linked. Arch and the retained standalone configs use their
own saved themes; `wallpapers/` is a separate static collection.

## Helper Commands

Run these commands from the repository root.

```bash
# Validate package lists, clean Stow dry-runs, symlinks, shell, and JSON
scripts/dotfiles doctor

# Install user-level dotfiles
scripts/dotfiles stow mac
scripts/dotfiles stow arch

# Restow after package moves or config updates
scripts/dotfiles restow mac
scripts/dotfiles restow arch

# Install Arch system packages
sudo scripts/dotfiles stow arch-system
sudo scripts/dotfiles restow arch-system
```

Use the helper for macOS so its ownership exclusions, local config seeds and
`--no-folding` policy are applied. It refuses existing runtime directory links
instead of silently migrating them. See the macOS guide before restowing an
existing Macarchy machine.

Raw Stow is appropriate for unrelated one-off packages:

```bash
# Install a personal package (not a Macarchy-managed provider)
stow --no-folding -d mac-config/mac-dotfiles -t "$HOME" git

# Remove a package
stow -D -d common-config/common-dotfiles -t "$HOME" pi
```

## Shared Agent Instructions and Skills

The canonical cross-harness instruction file is:

```text
common-config/common-dotfiles/agents/.agents/AGENTS.md
```

Harness-specific instruction paths symlink back to that file:

- Pi: `common-config/common-dotfiles/pi/.pi/agent/AGENTS.md`
- Codex: `mac-config/mac-dotfiles/codex/.codex/AGENTS.md` and `arch-config/arch-dotfiles/codex/.codex/AGENTS.md`

Claude Code's `CLAUDE.md` on both macOS and Arch is a standalone copy, trimmed of
Pi-only tool references; it does not link back.

Put cross-harness skills in `common-config/common-dotfiles/agents/.agents/skills`.
Pi discovers `~/.agents/skills` directly, so shared skills should not be
duplicated under `.pi/agent/skills`. Claude and Codex keep native skill entries
as repo-relative symlinks back to the shared `.agents` skills.
Claude-only skills live as real directories in
`mac-config/mac-dotfiles/claude/.claude/skills/<name>` (and the Arch Claude
package only if needed there), with no `.agents` copy or bridge; `doctor`
checks only shared-skill bridges.

### Legacy shared-agent migration

The following older recipe is for Arch or unmanaged installations. **Do not run
it over Macarchy-owned settings or theme links.** On managed macOS, use the
ownership guidance in [the macOS guide](mac-config/mac-install/README.md#existing-machines).

If this machine already used the old platform-local `agents` and `pi` packages,
remove stale managed links before stowing from the new shared root. This keeps
Pi runtime files such as `auth.json`, `sessions/`, and `git/` in place.

```bash
for path in \
  "$HOME/.agents/skills" \
  "$HOME/.agents/.skill-lock.json" \
  "$HOME/.pi/agent/agents" \
  "$HOME/.pi/agent/extensions" \
  "$HOME/.pi/agent/keybindings.json" \
  "$HOME/.pi/agent/settings.json" \
  "$HOME/.pi/agent/skills"
do
  [[ -L "$path" ]] && rm "$path"
done

cmp -s "$HOME/.pi/agent/AGENTS.md" common-config/common-dotfiles/pi/.pi/agent/AGENTS.md \
  && rm "$HOME/.pi/agent/AGENTS.md"

scripts/dotfiles restow mac
```

Use `scripts/dotfiles restow arch` instead on Arch Linux.

## Corne keyboard

`corne_keebart_piantor_layout.vil` stores the current Corne Choc Pro layout;
load it through Vial to restore the keyboard configuration. The factory layout
is preserved separately in `corne_keebart_factory_backup.vil`.

The key below the right dial uses `TD(3)`: single tap sends plain `KC_ESCAPE`,
and double tap sends Cmd+Shift+4. Keep the single-tap action as plain Escape,
not Grave/Escape (`QK_GRAVE_ESCAPE`): nesting that special action inside Vial's
tap dance can leave Escape held after release. Shift/Cmd do not turn this key
into grave/tilde. The correction was read back from the keyboard and confirmed
working with physical keypresses.

## Repository Structure

```
dotfiles/
├── common-config/
│   └── common-dotfiles/    # Shared Stow packages
├── mac-config/
│   ├── mac-install/        # Automated setup scripts
│   └── mac-dotfiles/       # Stow packages for macOS
├── arch-config/
│   └── arch-dotfiles/      # Stow packages for Arch Linux
├── packages/               # Explicit package lists for Stow commands
├── wallpapers/             # Catppuccin-themed wallpapers
├── legacy-nvim-config/     # Backup of previous Neovim setup
└── piantor_keymap.json     # Custom keyboard layout
```

## Getting Started

1. **Clone the repository:**
   ```bash
   git clone git@github.com:ramtinJ95/dotfiles.git ~/dotfiles
   cd ~/dotfiles
   ```

2. **Choose your platform:**
   - **macOS**: Follow [mac-config/mac-install/README.md](mac-config/mac-install/README.md)
   - **Arch Linux**: Follow [arch-config/arch-dotfiles/README.md](arch-config/arch-dotfiles/README.md)

3. **Customize** the configurations to match your preferences

## Important Notes

- **Backup your existing configurations** before installing
- Some macOS preferences require logout/restart to take effect
- Arch TLP configuration is copied to `/etc` with sudo, not stowed (see the Arch README)
- Review scripts before running automated installers

## License

Personal configurations - feel free to use and modify as needed.
