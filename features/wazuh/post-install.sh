#!/usr/bin/env bash
#
# Runs in the package layer, right after dnf (image/packages.sh): the
# wazuh-agent package installs the agent, its configuration and its state all
# in /var/ossec, and an image has nothing in /var. bootc unpacks an image's
# /var only once, when it installs a machine, so the agent would never be
# updated and machines installed earlier would not have it. Moved in this
# same RUN, so /var/ossec never reaches a layer:
#
#   /usr/lib/wazuh-agent          the agent, which updates with the image. Its
#                                 daemons find this directory from their own
#                                 path (/proc/self/exe, through links) and
#                                 work in it; no daemon of the agent chroots.
#   /usr/share/factory/var/ossec  the directories the agent writes to, as the
#                                 package made them. In the agent's directory
#                                 each is a link to /var/ossec, which
#                                 setup.sh's tmpfiles.d configuration makes
#                                 from these at every boot.
#
set -euxo pipefail

program=/usr/lib/wazuh-agent
factory=/usr/share/factory/var/ossec

# The package's %post copied this distribution's SCA policies into
# ruleset/sca; the templates of every other one are left over.
rm -rf /var/ossec/tmp/sca-*-tmp

mv /var/ossec "$program"
mkdir -p "$factory"
chown --reference="$program" "$factory"
chmod --reference="$program" "$factory"
# Every top-level entry that the agent writes to; setup.sh fails the build on
# an entry it does not know, so a new version's layout is sorted here first.
for dir in .ssh backup etc logs queue tmp var; do
    mv "$program/$dir" "$factory/$dir"
    ln -s "/var/ossec/$dir" "$program/$dir"
done

# The SysV script, which systemd no longer reads; the package's unit is
# wazuh-agent.service.
rm -f /etc/rc.d/init.d/wazuh-agent
