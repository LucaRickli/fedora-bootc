#!/usr/bin/env bash
#
# Runs before the package transaction (image/packages.sh): what the wazuh
# feature's packages.txt cannot say, the account the agent runs as, with
# fixed IDs.
#
set -euxo pipefail

# --- The wazuh account, with fixed IDs ----------------------------------------
# The package's %pre would create it in the package transaction, which every
# feature shares (groupadd -r, useradd -r), taking the next free system IDs
# and shifting by one the IDs of the accounts created after it
# (features/README.md). Created here, far below the IDs the other accounts get
# (from 999 down) and next to akmods' 800 (the nvidia feature), as %pre would
# make it: group wazuh, home /var/ossec, no login. %pre then finds both and
# leaves them. The same line is overlay/usr/lib/sysusers.d/wazuh-agent.conf,
# for machines installed before the image had the agent; setup.sh checks
# both.
systemd-sysusers --inline 'u wazuh 801 "Wazuh agent" /var/ossec -'
