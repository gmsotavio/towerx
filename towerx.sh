#!/bin/bash
# Start Towerx with LÖVE. Pass a level name to play a single level.
cd "$(dirname "$0")" && exec love . "$@"
