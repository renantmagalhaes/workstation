#!/bin/bash
# Terminal/coding fonts into ~/.local/share/fonts (Linux; macOS fonts are brew casks in packages/brew/macos.txt).
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

[ "$DISTRO" != macos ] || die "fonts: Linux only"

FONTS_DIR="$HOME/.local/share/fonts"

ensure_core_dir
mkdir -p "$FONTS_DIR" "$HOME/.config/fontconfig/conf.d"

# Powerline fonts
if [ ! -d "$CORE_DIR/fonts" ]; then
	retry 3 _clone_fresh https://github.com/powerline/fonts.git "$CORE_DIR/fonts"
fi
bash "$CORE_DIR/fonts/install.sh"

wget https://github.com/powerline/powerline/raw/develop/font/PowerlineSymbols.otf -O "$FONTS_DIR/PowerlineSymbols.otf"
wget https://github.com/powerline/powerline/raw/develop/font/10-powerline-symbols.conf -O "$HOME/.config/fontconfig/conf.d/10-powerline-symbols.conf"

# Awesome terminal fonts
if [ ! -d "$CORE_DIR/awesome-terminal-fonts" ]; then
	retry 3 _clone_fresh https://github.com/gabrielelana/awesome-terminal-fonts.git "$CORE_DIR/awesome-terminal-fonts"
	(cd "$CORE_DIR/awesome-terminal-fonts" && git checkout -b emoji_fix HEAD~1)
fi
sh -c "$CORE_DIR/awesome-terminal-fonts/install.sh"

# Nerd Fonts (FiraCode, JetBrainsMono, CascadiaCode)
NERD_TAG=$(curl --silent "https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest" | grep tag_name | awk '{print $2}' | sed 's/\"//g; s/\,//g')
for font in FiraCode JetBrainsMono CascadiaCode; do
	wget "https://github.com/ryanoasis/nerd-fonts/releases/download/${NERD_TAG}/${font}.zip" -O "$FONTS_DIR/${font}.zip"
	unzip -o "$FONTS_DIR/${font}.zip" -d "$FONTS_DIR/"
done

# Cascadia Code for VS Code
wget https://github.com/microsoft/cascadia-code/releases/download/v2111.01/CascadiaCode-2111.01.zip -O /tmp/CascadiaCode.zip
unzip -o /tmp/CascadiaCode.zip -d /tmp/
cp /tmp/ttf/CascadiaCodePL.ttf "$FONTS_DIR/"
cp /tmp/ttf/CascadiaCode.ttf "$FONTS_DIR/"

# Font Awesome
FA_TAG=$(curl --silent "https://api.github.com/repos/FortAwesome/Font-Awesome/releases/latest" | grep tag_name | awk '{print $2}' | sed 's/\"//g; s/\,//g')
wget "https://github.com/FortAwesome/Font-Awesome/releases/download/${FA_TAG}/fontawesome-free-${FA_TAG}-desktop.zip" -O "$FONTS_DIR/Font-Awesome.zip"
unzip -o "$FONTS_DIR/Font-Awesome.zip" -d "$FONTS_DIR/"

# Static fonts
wget https://github.com/renantmagalhaes/workstation/raw/static-files/fonts/GrapeNuts-Regular.ttf -O "$FONTS_DIR/GrapeNuts-Regular.ttf" || true
wget https://github.com/renantmagalhaes/workstation/raw/static-files/fonts/Icomoon-Feather.ttf -O "$FONTS_DIR/Icomoon-Feather.ttf" || true

# Droid Sans
wget https://www.fontsquirrel.com/fonts/download/droid-sans -O "$FONTS_DIR/droid-sans.zip"
unzip -o "$FONTS_DIR/droid-sans.zip" -d "$FONTS_DIR/"

# Iosevka
wget https://github.com/ryanoasis/nerd-fonts/releases/download/2.2.0-RC/Iosevka.zip -O "$FONTS_DIR/Iosevka.zip"
unzip -o "$FONTS_DIR/Iosevka.zip" -d "$FONTS_DIR/"

# SFMono-Nerd-Font-Ligaturized
rm -rf /tmp/SFMono-Nerd-Font-Ligaturized
retry 3 _clone_fresh https://github.com/shaunsingh/SFMono-Nerd-Font-Ligaturized.git /tmp/SFMono-Nerd-Font-Ligaturized
cp /tmp/SFMono-Nerd-Font-Ligaturized/*.otf "$FONTS_DIR/"

# SFMono-Nerd-Font
rm -rf /tmp/SFMono-Nerd-Font
retry 3 _clone_fresh https://github.com/rtm0x00/SF-Mono-Nerd-Font.git /tmp/SFMono-Nerd-Font
cp /tmp/SFMono-Nerd-Font/*.otf "$FONTS_DIR/"

# Maple font
wget https://github.com/subframe7536/maple-font/releases/download/v7.0-beta19/MapleMono-NF.zip -O "$FONTS_DIR/MapleMono-NF.zip"
unzip -o "$FONTS_DIR/MapleMono-NF.zip" -d "$FONTS_DIR/"

fc-cache -vf "$FONTS_DIR/"
