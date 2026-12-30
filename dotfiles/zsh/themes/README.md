# Zsh themes

Run `zsh-themes --list` to compare swatches or `zsh-themes ayu-mirage` to open a theme.
Use **← / →** for palettes, **↑ / ↓** for listing layouts and **Enter** for a live shell.
Run `exit` to return and press **q** to quit.

## Editing a theme

Each directory is named after its theme. For example, [Ayu Mirage](ayu-mirage/)
keeps its two configurations together.

- [omp.yaml](ayu-mirage/omp.yaml) sets prompt colors. Zsh also uses this palette
  for filenames, completion lists and the Kitty cursor.
- [lsd/colors.yaml](ayu-mirage/lsd/colors.yaml) sets the colors of permissions,
  owners, dates, sizes, tree edges and Git status.
- [eldritch/omp.yaml](eldritch/omp.yaml) defines the shared prompt layout. Other
  gallery themes inherit it with `extends: ../eldritch/omp.yaml`.
- Eldritch and Soft Sage use the original [lsd colors](../colors.yaml) and
  directory highlighting.

To add a paired theme, copy the entire `ayu-mirage/` directory, rename it and
edit both YAML files. Keep the palette values as quoted six-digit hex colors.
The gallery discovers directories containing `omp.yaml` automatically.

## Standalone prompts

[zzz-extras/](zzz-extras/) holds standalone Oh My Posh layouts outside the gallery.
Select one by filename, for example `WORKSTATION_OMP_THEME=atomic.yml zsh`.
The installer links `~/.config/omp` here. If a selected theme is missing,
Zsh uses [the minimal prompt](zzz-extras/oh-my-posh-minimal.yaml).

## Shared lsd layouts

| Layout                          | Long listing                                               |
| ------------------------------- | ---------------------------------------------------------- |
| [full](layouts/full.yaml)       | Git status, permissions, owner, group, size, date and name |
| [compact](layouts/compact.yaml) | Short sizes, relative dates and names                      |
| [git](layouts/git.yaml)         | Git status, permissions, short sizes, timestamps and names |
| [clean](layouts/clean.yaml)     | ISO dates, short sizes and names without icons             |

## Palettes

The Eldritch variants also differ in how lsd uses the palette:

- **tonal**: one hue per column, like the original colors. Permissions are
  shades of one hue and dates fade along a gradient.
- **quiet**: grey metadata. Color appears only on executables, recent dates,
  large files and Git changes.
- **mono**: shades of the accent. Only executables, large files and Git changes
  break out.
- **heat**: muted permissions. Dates go from green to cyan to grey and sizes
  from cyan to amber to red.

These palettes target Kitty's Eldritch Dark background. Some shades are adjusted
for contrast. Each theme name links to its directory and the adjacent link gives
the palette reference when available.

| Theme                                                                                                                                               | Colors                                        | Suggested lsd style |
| --------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------- | ------------------- |
| [`apricot`](apricot/)                                                                                                                               | Peach and lilac                               | `full`              |
| [`ayu-mirage`](ayu-mirage/) · [Ayu Mirage](https://github.com/Shatur/neovim-ayu/blob/master/lua/ayu/colors.lua)                                     | Amber, lilac and turquoise                    | `compact`           |
| [`catppuccin-mocha`](catppuccin-mocha/) · [Catppuccin Mocha](../../kitty/themes/catppuccin-mocha.conf)                                              | Mauve, lavender and pastel pink               | `full`              |
| [`cobalt2`](cobalt2/) · [Cobalt2](https://github.com/wesbos/cobalt2-vscode)                                                                         | Gold, pink and aqua                           | `git`               |
| [`cyberdream`](cyberdream/) · [Cyberdream](../../kitty/themes/cyberdream.conf)                                                                      | Bright cyan, green and lemon                  | `clean`             |
| [`dracula`](dracula/) · [Dracula](../../kitty/themes/Dracula.conf)                                                                                  | Purple, hot pink and neon green               | `git`               |
| [`dracula-dark`](dracula-dark/)                                                                                                                     | Dracula purple, electric lime and deep violet | `full`              |
| [`eldritch`](eldritch/) · Pearl & Iris                                                                                                              | Pearl and iris                                | `full`              |
| [`eldritch-abyss`](eldritch-abyss/) · Deep Eldritch: dark cyan, magenta, inset Git                                                                  | Dark cyan, iris and magenta                   | `full`              |
| [`eldritch-acid`](eldritch-acid/) · Eldritch with its own acid yellow connector                                                                     | Purple, acid yellow and green                 | `full`              |
| [`eldritch-aurora`](eldritch-aurora/) · Canonical Eldritch · heat lsd                                                                               | Purple, cyan and neon green                   | `full`              |
| [`eldritch-bloom`](eldritch-bloom/) · Soft pink · tonal lsd                                                                                         | Pink, cyan and purple                         | `full`              |
| [`eldritch-dusk`](eldritch-dusk/) · Pearl & Iris · tonal lsd                                                                                        | Pearl, iris and mint                          | `full`              |
| [`eldritch-frost`](eldritch-frost/) · Cyan-led · tonal lsd                                                                                          | Cyan, purple and pearl                        | `full`              |
| [`eldritch-hush`](eldritch-hush/) · Pearl & Iris, lime connector · quiet lsd                                                                        | Pearl, iris and lime                          | `full`              |
| [`eldritch-ink`](eldritch-ink/) · Pearl & Iris · mono lsd                                                                                           | Pearl, iris and cyan                          | `full`              |
| [`eldritch-lantern`](eldritch-lantern/) · Pearl & Iris, lime connector · mono lsd                                                                   | Pearl, iris and lime                          | `full`              |
| [`eldritch-lime`](eldritch-lime/) · Pearl & Iris with lime connector                                                                                | Pearl and iris                                | `full`              |
| [`eldritch-moss`](eldritch-moss/) · Green-led · tonal lsd                                                                                           | Seafoam, purple and pearl                     | `full`              |
| [`eldritch-neon`](eldritch-neon/) · Canonical Eldritch palette                                                                                      | Purple, cyan and neon green                   | `full`              |
| [`eldritch-spectre`](eldritch-spectre/) · Canonical Eldritch, lime connector · quiet lsd                                                            | Purple, lime and neon green                   | `full`              |
| [`eldritch-tide`](eldritch-tide/) · Cyan-led Eldritch                                                                                               | Cyan, purple and pearl                        | `full`              |
| [`eldritch-venom`](eldritch-venom/) · Eldritch pink and green                                                                                       | Hot pink, neon green and red                  | `full`              |
| [`eldritch-void`](eldritch-void/) · Deep Eldritch · quiet lsd                                                                                       | Iris, dark cyan and magenta                   | `full`              |
| [`eldritch-wraith`](eldritch-wraith/) · Desaturated Eldritch                                                                                        | Pearl, comment blue and pastels               | `full`              |
| [`everforest`](everforest/) · [Everforest](https://github.com/sainnhe/everforest/blob/master/autoload/everforest.vim)                               | Moss, muted teal and sand                     | `full`              |
| [`github-dark`](github-dark/) · [GitHub Dark](https://github.com/github/github-vscode-theme)                                                        | Blue, silver and coral                        | `git`               |
| [`glacier`](glacier/)                                                                                                                               | Ice blue and slate                            | `clean`             |
| [`gruvbox-dark`](gruvbox-dark/) · [Gruvbox Dark](https://github.com/ellisonleao/gruvbox.nvim/blob/main/lua/gruvbox.lua)                             | Honey, burnt orange and olive                 | `git`               |
| [`kanagawa-wave`](kanagawa-wave/) · [Kanagawa Wave](https://github.com/rebelot/kanagawa.nvim/blob/master/lua/kanagawa/colors.lua)                   | Ink blue, muted gold and parchment            | `compact`           |
| [`lagoon`](lagoon/)                                                                                                                                 | Turquoise and sky blue                        | `compact`           |
| [`matcha`](matcha/)                                                                                                                                 | Leaf green and honey                          | `git`               |
| [`material-palenight`](material-palenight/) · [Material Palenight](https://material-theme.com/docs/reference/color-palette/)                        | Orchid, periwinkle and ice blue               | `full`              |
| [`monokai-pro`](monokai-pro/) · [Monokai Pro](../../kitty/themes/Monokai_Pro.conf)                                                                  | Lemon, coral and lime                         | `full`              |
| [`night-owl`](night-owl/) · [Night Owl](https://github.com/sdras/night-owl-vscode-theme)                                                            | Lavender, seafoam and apricot                 | `full`              |
| [`nord`](nord/) · [Nord](https://github.com/nordtheme/nord/blob/develop/src/nord.css)                                                               | Frost blue and cool gray                      | `clean`             |
| [`one-dark`](one-dark/) · [One Dark](https://github.com/navarasu/onedark.nvim/blob/master/lua/onedark/palette.lua)                                  | Sky blue, violet and sage                     | `compact`           |
| [`orchid`](orchid/)                                                                                                                                 | Pink and periwinkle                           | `compact`           |
| [`rose-pine`](rose-pine/) · [Rosé Pine](https://rosepinetheme.com/palette/)                                                                         | Dusty rose, iris and gold                     | `compact`           |
| [`soft-sage`](soft-sage/)                                                                                                                           | Sage and terracotta                           | `full`              |
| [`solarized-dark`](solarized-dark/) · [Solarized Dark](https://ethanschoonover.com/solarized/)                                                      | Teal, blue and ochre                          | `clean`             |
| [`synthwave-84`](synthwave-84/) · [SynthWave ’84](https://github.com/robb0wen/synthwave-vscode)                                                     | Neon pink, electric cyan and mint             | `git`               |
| [`tokyo-night-storm`](tokyo-night-storm/) · [Tokyo Night Storm](https://github.com/folke/tokyonight.nvim/blob/main/extras/lua/tokyonight_storm.lua) | Electric blue, cyan and violet                | `full`              |
