#!/usr/bin/env bash
# What hypridle does when nobody uses the machine.
#   idle.sh screen-off   turn the display off
#   idle.sh suspend      suspend
# Not in a virtual machine: a suspended guest does not notice its keyboard and mouse, so it stays black until it is
# woken from the menu of VMware or VirtualBox. The screen of the real computer has its own timeout anyway.
systemd-detect-virt -q --vm && exit 0
case $1 in
    screen-off) hyprctl dispatch 'hl.dsp.dpms({action = "off"})' ;;
    suspend)    systemctl suspend ;;
esac
