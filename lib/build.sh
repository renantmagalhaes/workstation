#!/bin/bash
#
# Source builds into $CORE_DIR (used by modules/mangowm.sh and modules/mangowm-update.sh).
# Requires lib/common.sh to be sourced first.
#

# Build with linuxbrew off PATH: its pkg-config/fmt/spdlog leak into system builds
CLEAN_PATH=$(echo "$PATH" | tr ':' '\n' | grep -v linuxbrew | paste -sd: -)

# Remove pkg-config files a previous linuxbrew-polluted build left in /usr
remove_brew_poisoned_pc() {
	local pc
	for pc in /usr/lib*/pkgconfig/fmt.pc /usr/lib*/pkgconfig/spdlog.pc /usr/lib/*/pkgconfig/fmt.pc /usr/lib/*/pkgconfig/spdlog.pc; do
		if [ -f "$pc" ] && grep -q "linuxbrew" "$pc" 2>/dev/null; then
			warn "Removing stray $pc (references linuxbrew, leftover from a previous build)"
			sudo rm -f "$pc"
		fi
	done
}

# checkout_source NAME URL REF: clone or update $CORE_DIR/NAME at REF, clean its build dir
checkout_source() {
	local name="$1" url="$2" ref="$3" dir="$CORE_DIR/$1"
	ensure_core_dir
	if [ -d "$dir" ]; then
		retry 3 git -C "$dir" fetch --all
		git -C "$dir" checkout "$ref"
		if [ "$ref" = master ] || [ "$ref" = main ]; then
			retry 3 git -C "$dir" pull
		fi
	else
		retry 3 _clone_fresh "$url" "$dir"
		git -C "$dir" checkout "$ref"
	fi
	# A previous `sudo ninja install` can leave root-owned files in build/
	sudo rm -rf "$dir/build"
}

# build_meson NAME URL REF [MESON_OPTS...]
build_meson() {
	local name="$1" url="$2" ref="$3"
	shift 3
	info "Building $name ($ref)"
	checkout_source "$name" "$url" "$ref"
	(
		cd "$CORE_DIR/$name" || exit 1
		PATH="$CLEAN_PATH" meson setup build -Dprefix=/usr "$@"
		PATH="$CLEAN_PATH" ninja -C build
		sudo ninja -C build install
	)
}

# build_cmake NAME URL REF
build_cmake() {
	local name="$1" url="$2" ref="$3"
	info "Building $name ($ref)"
	checkout_source "$name" "$url" "$ref"
	(
		cd "$CORE_DIR/$name" || exit 1
		PATH="$CLEAN_PATH" cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DVENDOR_CPPTRACE=ON
		PATH="$CLEAN_PATH" cmake --build build
		sudo cmake --install build
	)
}

# shellcheck disable=SC2034  # used by the modules that source this file
MANGO_REPO=https://github.com/mangowm/mango.git
