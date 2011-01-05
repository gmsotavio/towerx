#!/bin/bash

#This script installs Towerx.

#Step 0: Root check
if [ "$(id -u)" != "0" ]; then
   echo "This script must be run as root!" 1>&2
   exit 1
fi

#Step 1: copying files

#UNFINISHED

