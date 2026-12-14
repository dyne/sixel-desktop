#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

# These build dependencies all come from Ubuntu's own repositories.
sources=/etc/apt/sources.list.d/ubuntu.sources
if [[ ! -s $sources ]]; then
    sources=/etc/apt/sources.list
fi
apt=(sudo apt-get -o "Dir::Etc::sourcelist=$sources" -o Dir::Etc::sourceparts=-)
"${apt[@]}" update
"${apt[@]}" install -y --no-install-recommends "$@"
