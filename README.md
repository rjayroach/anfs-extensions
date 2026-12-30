# anfs-extensions (rjayroach)

rjayroach's public anfs source: the packages it publishes (the reference config: the author's own settings over anfs's frameworks, and the person's own tools), for anyone to install. It is
`rjayroach/anfs-extensions`, the standard name of an organisation's public package repository (talc,
anfs-xd0jk); rjayroach's private `.anfs` holds the organisation itself (its spaces, its people), never
what is published here. Its resources are `rjayroach/<name>` (an address names the organisation, never
the source), cloned at `~/.local/share/anfs/sources/rjayroach/extensions`.

```
packages/<name>/     ppm: package.yml, home/ (linked into $HOME), install.sh, tests/
docs/reference.md    the reference config: what each package sets, over which of anfs's frameworks
stacks/<name>/       stm: stack.yml (resources installed together)
```

## Install

```sh
anfs source create rjayroach/extensions anfs-extensions   # until anfs knows the name by itself
anfs source pull rjayroach/extensions
ppm install rjayroach/<name>
```

These packages build on anfs's own (`anfs/<name>`, from anfs-io's sources, which every machine
has): a dependency resolves in its dependent's organisation or a lower one, so a package here may
depend on anfs's, never the other way.

| Package | What it is |
| --- | --- |
| [reference-cli](packages/reference-cli/README.md) | The reference's command line: readline's vi mode, bat as pager, bata, tsa |
| [reference-ghostty](packages/reference-ghostty/README.md) | The reference's Ghostty: Option as Alt, copy on select, ssh host colours |
| [reference-git](packages/reference-git/README.md) | The reference's git: identity, settings, gacp and friends, nvim's git plugins |
| [reference-hammerspoon](packages/reference-hammerspoon/README.md) | The reference's Hammerspoon: window-nudging hotkeys and the BingDaily wallpaper |
| [reference-herdr-tui](packages/reference-herdr-tui/README.md) | The reference's herdr TUI: the ctrl+a prefix, system notifications, its aliases |
| [reference-nvim](packages/reference-nvim/README.md) | The reference's nvim: options, keys, catppuccin, telescope, neo-tree, avante |
| [reference-oh-my-bash](packages/reference-oh-my-bash/README.md) | The reference's oh-my-bash: powerbash10k, its plugins, the ls aliases |
| [reference-oh-my-zsh](packages/reference-oh-my-zsh/README.md) | The reference's oh-my-zsh: powerlevel10k, its configuration, the plugins |
| [reference-ruby](packages/reference-ruby/README.md) | The reference's Ruby dotfiles: gems without docs, pry's ke, RuboCop's |
| [reference-tmux](packages/reference-tmux/README.md) | The reference's tmux: the C-a prefix, vi copy mode, keys, catppuccin, plugins |
| [reference-zsh](packages/reference-zsh/README.md) | The reference's zsh: vi keys, ag (find an alias), zconf, lcd |
| [remotefs](packages/remotefs/README.md) | Named mounts of remote directories over ssh (remotefs) |
