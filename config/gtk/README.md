# GTK overlays (Ghostty Green)

GNOME/GTK look is **Orchis Grey Dark Compact** plus a small `gtk.css` overlay.
The Orchis theme package lives in `~/.themes` and is not copied here.

## Restore point (baseline)

`baseline/` is the desktop as of 2026-12-31, before the Ghostty Green overlay
replaced `~/.config/gtk-3.0/gtk.css`.

Undo the overlay:

```bash
git show HEAD:config/gtk/baseline/gtk-3.0.css > ~/.config/gtk-3.0/gtk.css
# or, after make install has linked overlay/gtk-3.0.css:
cp "$(git rev-parse --show-toplevel)/config/gtk/baseline/gtk-3.0.css" ~/.config/gtk-3.0/gtk.css
```

Restore GNOME theme names:

```bash
gsettings set org.gnome.desktop.interface gtk-theme 'Orchis-Grey-Dark-Compact'
gsettings set org.gnome.desktop.interface icon-theme 'Fluent-green-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
```

Restore the GTK4 Orchis symlink (only if you replaced it):

```bash
ln -sfn ~/.themes/Orchis-Grey-Dark-Grey-Dark-Compact/gtk-4.0/gtk.css ~/.config/gtk-4.0/gtk.css
```

Not versioned: Nautilus `bookmarks`, KDE `colors.css` / `window_decorations.css`.

## Overlay

`make install` (full profile) links `overlay/gtk-3.0.css` onto
`~/.config/gtk-3.0/gtk.css` and `overlay/gtk-4.0.css` onto
`~/.config/gtk-4.0/gtk.css` (existing files go to `~/.dotfiles-backup/`).
GTK4 `@import`s Orchis then applies Ghostty Green tokens. If Orchis is
missing, GTK4 apps fall back to Adwaita until you reinstall the theme.
