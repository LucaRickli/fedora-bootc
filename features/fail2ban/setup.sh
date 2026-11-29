#!/usr/bin/env bash
#
# The fail2ban feature at build time, run by image/finalize.sh once every
# feature's packages and overlay/ are in place: nothing to set up, only its
# checks (the marked section at the end).
#
set -euxo pipefail

# --- Checks -----------------------------------------------------------------
# fail2ban parses its own config, and each image filter matches the line it
# is for as the journal backend reads it: host, sender[pid]: message
# (logtype=journal). A filter that matches nothing would leave the service
# unguarded while looking configured. The xrdp filter: what xrdp-sesexec
# logs ("AUTHFAIL: user=%s ip=%s time=%d"), after xrdp's level.
fail2ban-client -t
fail2ban-regex -d '{NONE}' 'myhost xrdp-sesexec[1234]: [INFO ] AUTHFAIL: user=someone ip=203.0.113.9 time=1757100000' \
    '/etc/fail2ban/filter.d/xrdp.conf[logtype=journal]' | grep -q ' 1 matched, 0 missed'
# The wazuh filter: the line the Wazuh agent's fail2ban-drop response logs
# (features/wazuh/ checks its own against this filter too), and nothing
# after the address, so a line cannot name a second one.
fail2ban-regex -d '{NONE}' 'myhost fail2ban-drop[4242]: ban 203.0.113.9 for Wazuh rule 5763' \
    '/etc/fail2ban/filter.d/wazuh.conf[logtype=journal]' | grep -q ' 1 matched, 0 missed'
fail2ban-regex -d '{NONE}' 'myhost fail2ban-drop[4242]: ban 2001:db8::9' \
    '/etc/fail2ban/filter.d/wazuh.conf[logtype=journal]' | grep -q ' 1 matched, 0 missed'
fail2ban-regex -d '{NONE}' 'myhost fail2ban-drop[4242]: ban 203.0.113.9 ban 198.51.100.7' \
    '/etc/fail2ban/filter.d/wazuh.conf[logtype=journal]' | grep -q ' 0 matched, 1 missed'
# The jails as fail2ban-server gets them: the wazuh jail reads the journal,
# only root's lines under the response's name (filter.d/wazuh.conf), and
# fail2ban logs to the journal (fail2ban.d/), which the Wazuh agent sends on.
dump=$(fail2ban-client -d)
grep -qxF "['add', 'wazuh', 'systemd']" <<<"$dump"
grep -qxF "['set', 'wazuh', 'addjournalmatch', '_UID=0', 'SYSLOG_IDENTIFIER=fail2ban-drop']" <<<"$dump"
grep -qxF "['set', 'logtarget', 'SYSTEMD-JOURNAL']" <<<"$dump"
