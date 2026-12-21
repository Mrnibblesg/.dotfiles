#! /bin/bash
set -eu # For safety
shopt -s dotglob # Include hidden files in filename expansions

# Files to skip
XDG_SPEC_DIRS=("$HOME/.config" "$HOME/.local" "$HOME/.local/share")

script_path=$(dirname "$(readlink -f "$0")")
timestamp=$(date +%Y-%m-%d-%H-%M-%S)
backup_path="${HOME}/.config/.config.backup/"

echo $script_path
echo Mrnibbles\' Dotfiles. Contains the following configs:
ls "$script_path"/configs

# Find $1 in the rest
contains() {
    needle=$1; shift
    for haystack in "$@"; do
        [[ $haystack == $needle ]] && return 0
    done
    return 1
}

# Installs the given config. It starts by searching for its directory within ./configs.
# Takes the config name as $1.
# Mirrors the inside structure on top of the destination, $2.
install_config() {
    local config=$1
    local dest_dir=$2

    # CHECK 2: only needs $dest_dir, so it runs once per call, before the loop
    if [[ $(readlink -f "$dest_dir") == "$script_path"/* ]]; then
        echo "Error: $dest_dir is actually inside $script_path. Stopping."
        exit 1
    fi

    for item in "$config"/*; do
        local name=$(basename "$item")
        local dest_item=$dest_dir/$name

        if [[ -d $dest_item ]] && contains "$dest_item" "${XDG_SPEC_DIRS[@]}"; then
            install_config "$item" "$dest_item"
            continue
        fi

        # CHECK 1: needs $item and $dest_item, so it runs inside the loop
        if [[ $dest_item -ef $item ]]; then
            echo "$dest_item already installed, skipping"
            continue
        fi

        # Exists in any form, including a dangling link
        if [[ -e $dest_item || -L $dest_item ]]; then
            if [[ $backup == y ]]; then
                local file_backup="${backup_path}${name}-${timestamp}"
                mv -f "$dest_item" "$file_backup"
                echo "Backed up $dest_item to $file_backup"
            elif [[ -d $dest_item && ! -L $dest_item ]]; then
                rm -rf -- "$dest_item"   # real directory: ln can't replace it
            fi
        fi

        ln -fns "$item" "$dest_item"
        echo "Symlinked $dest_item to $item"
    done
}

read -p "Install configs? (Y/n) " conf_resp
if [[ $conf_resp == "n" || $conf_resp == "N" ]]; then
    echo "Skipping configs."
else
    read -p "Install all or some? (all/some) " amount
    if [[ $amount == "all" ]]; then
        echo "All configs will be installed."
    elif [[ $amount == "some" ]]; then
        echo "You will pick which configs to install."
    else
        echo "Input not recognized. Install cancelled."
        exit 1
    fi
    mkdir -p $HOME/.config

    # Verify installation
    read -p "Configs will be based in "$HOME". Proceed? (Y/n) " resp
    if [[ $resp == "n" || $resp == "N" ]]; then
        echo "Install cancelled."
        exit 1
    fi
    

    backup=
    read -p "Make backup of existing configs before install? (Y/n) " backup
    if [[ $backup != "n" && $backup != "N" ]]; then
        backup="y"
        echo Necessary backups will be moved to $backup_path
        mkdir -p $backup_path
    fi

    for config in "$script_path/configs/"*; do
        conf_name=$(basename $config)
        
        if [[ $amount == "some" ]]; then
            read -p "Load config for $(basename $config)? (Y/n) " resp
            if [[ $resp == "n" || $resp == "N" ]]; then
                continue
            fi
        fi
        echo About to install "$config" into "$HOME"
        install_config "$config" "$HOME"
        echo Loaded "$conf_name"
    done
fi


# Invariably the themes will be coupled to the DE they were made for.
# TODO Figure out wtf I'm doing when users are on a different DE or something
read -p "Install themes? (Y/n) " theme_resp
if [[ $theme_resp == "n" || $theme_resp == "N" ]]; then
    echo "Skipping themes."
else

    plasma_theme_path="$script_path/themes/plasma"
    themes=()
    for file in "$plasma_theme_path/"*; do
        if [[ -d $file ]]; then
            themes+=("$(basename $file)")
        fi
    done

    echo "Available themes: "

    for i in "${!themes[@]}"; do
        echo "$i) ${themes[$i]}"
    done

    #read -p "Install all or some? (all/some) " amount
    #if [[ $amount == "all" ]]; then
    #    echo "All themes will be installed."
    #elif [[ $amount == "some" ]]; then
    #    echo "You will pick which themes to install."
    #else
    #    echo "Input not recognized. Install cancelled."
    #    exit 1
    #fi
    echo "Installing all plasma themes."

    mkdir -p "$HOME/.local/share/color-schemes"
    mkdir -p "$HOME/.local/share/icons"
    mkdir -p "$HOME/.local/share/plasma/look-and-feel"

    # Install links to all wallpapers.
    # Maybe in the future I can associate groups of wallpapers to a theme so I don't explode the wallpapers of anyone who installs my themes
    mkdir -p ~/.local/share/wallpapers
    ln -fns $script_path/themes/wallpapers/*/ ~/.local/share/wallpapers/

    icon_offset=".local/share/icons/"
    color_offset=".local/share/color-schemes/"
    theme_offset=".local/share/plasma/look-and-feel/"
    for theme in "${themes[@]}"; do
        if [[ $amount == "some" ]]; then
            read -p "Install theme $theme? (Y/n) " resp
            if [[ $resp == "n" || $resp == "N" ]]; then
                continue
            fi
        fi

        # Icons, color scheme, overall theme.
        ln -fns "$script_path/themes/plasma/$theme/$icon_offset/$theme" "$HOME/$icon_offset"
        ln -fns "$script_path/themes/plasma/$theme/$color_offset/$theme.colors" "$HOME/$color_offset"
        ln -fns "$script_path/themes/plasma/$theme/$theme_offset/$theme" "$HOME/$theme_offset"
    done
fi

echo Finished installing. Thank you and enjoy!
