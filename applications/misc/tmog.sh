#!/bin/bash
#
#
VER="1.1.1"
AppImage="TaskManagerOG-$VER-x86_64.AppImage"
AppName="tmog"
icon_file="tmog-task-manager-icon.png"
icon="https://remontka.pro/images/$icon_file"
url="https://www.tmog.org/downloads/$AppImage"

# ANSI style codes
RED="\e[38;5;1m" # red
GRN="\e[38;5;2m" # green
YLW="\e[38;5;3m" # yellow
MGT="\e[38;5;5m" # magenta
GRY="\e[38;5;8m" # gray
BLD="\e[1m"      # bold
ITL="\e[3m"      # italic
RS="\e[0m"       # style reset
B_RED="$BLD$RED"
B_GRN="$BLD$GRN"
B_YLW="$BLD$YLW"
B_MGT="$BLD$MGT"
I_YLW="$ITL$YLW"
B_GRY="$BLD$GRY"
I_GRY="$ITL$GRY"
BI_GRN="$ITL$B_GRN"
BI_YLW="$ITL$B_YLW"
BI_GRY="$ITL$B_GRY"
BI="$ITL$BLD"
BI_MGT="$ITL$B_MGT"
####

log() {
  echo -e "$1"
}

_uninstall() {
    rm -rf "$HOME/apps/$AppName"
    rm "$HOME/bin/$AppName"
    rm "$HOME/.local/share/applications/$AppName.desktop"
}

install() {
    if ! command -v "$AppName" >/dev/null 2>&1; then
        # install ente-auth
        log "${B_GRN}Download$RS and install AppImage"
        wget "$url" &&
            mkdir -p "$HOME/apps/$AppName" &&
            mv "$AppImage" "$HOME/apps/$AppName" &&
            chmod +x "$HOME/apps/$AppName/$AppImage" &&
            ln -s "$HOME/apps/$AppName/$AppImage" "$HOME/bin/$AppName" &&
            tee "$HOME/.local/share/applications/$AppName.desktop" <<EOF
[Desktop Entry]
Name=$AppName
Exec=$HOME/bin/$AppName
Type=Application
Icon=$HOME/apps/$AppName/$icon_file
Terminal=false
Categories=Utility;Security;
EOF
        log "${B_GRN}Download$RS and install Icon"
        wget "$icon" &&
            mv "$icon_file" "$HOME/apps/$AppName/$icon_file"
        log "${BI_MGT}$AppName installed$RS"
    else
        log "$ITL${B_RED}$AppName already installed, run uninstall to remove.$RS"
    fi

}

if [ "$1" == uninstall ]; then
  log "$ITL${BI_GRY}$AppName$RS ${BI}uninstaller$RS\n"
  _uninstall
  log "\n${BI_MGT}DONE$RS"
  exit 0
else
  install && update-desktop-database ~/.local/share/applications
fi
