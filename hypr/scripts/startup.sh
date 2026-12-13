#!/usr/bin/env bash
nm-applet &

#neotevře mi gui v browseru vždycky při startupu
syncthing --no-browser &

kanata -c /home/damiska/.config/kanata/main.kbd &

hyprlock & 

~/.config/hypr/scripts/start-awww.sh &

hyprsunset -t 4000 &

llama-server --models-preset .config/llama-server/model.ini & disown llama-server &

