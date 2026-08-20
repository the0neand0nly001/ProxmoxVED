#!/usr/bin/env bash
source <(curl -s https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/build.func)
# Copyright (c) 2021-2026 community-scripts | License MIT
# Author: theoneandonly001
# App: Caddy Manager

variables
color
catch_errors

function default_settings() {
  PW=""
  CT_TYPE="1"
  DISK_SIZE="4"
  CORE_COUNT="1"
  RAM_SIZE="1024"
  BRG="vmbr0"
  NET="dhcp"
  GATE=""
  APT_CACHER=""
  APT_CACHER_IP=""
  DISABLEIP6="no"
  MTU=""
  SDN=""
  NS=""
  SSH="no"
  VERB="no"
  advanced_settings
}

payload() {
  call_install_script
  header_info
  print_info
  echo -e "Creating Caddy Manager LXC Container..."
}

start
description