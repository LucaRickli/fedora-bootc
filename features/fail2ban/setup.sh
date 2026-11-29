#!/usr/bin/env bash
#
# The fail2ban feature at build time, run by image/finalize.sh once every
# feature's packages and overlay/ are in place: nothing to set up, only its
# checks (the marked section at the end).
#
set -euxo pipefail

# --- Checks -----------------------------------------------------------------
# fail2ban parses its own config, and the image's xrdp filter matches what
# xrdp-sesexec logs ("AUTHFAIL: user=%s ip=%s time=%d", after xrdp's level)
# as the journal backend reads it: host, sender[pid]: message
# (logtype=journal). A filter that matches nothing would leave RDP unguarded
# while looking configured.
fail2ban-client -t
fail2ban-regex -d '{NONE}' 'myhost xrdp-sesexec[1234]: [INFO ] AUTHFAIL: user=someone ip=203.0.113.9 time=1757100000' \
    '/etc/fail2ban/filter.d/xrdp.conf[logtype=journal]' | grep -q ' 1 matched, 0 missed'
