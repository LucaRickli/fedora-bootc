# Wazuh agent

The [Wazuh](https://wazuh.com) agent is installed but off. It reports to a
Wazuh manager, which must run the same version or a newer one; `rpm -q
wazuh-agent` shows the agent's. To turn it on, put the manager's address in
`/var/ossec/etc/ossec.conf` in place of `MANAGER_IP`, then start the service:

```sh
sudo sed -i 's|<address>MANAGER_IP</address>|<address>MANAGER</address>|' /var/ossec/etc/ossec.conf
sudo systemctl enable --now wazuh-agent
```

The agent refuses to start while the address is still `MANAGER_IP`. On its
first start it enrolls with the manager on port 1515 and keeps its key in
`/var/ossec/etc/client.keys`. If the manager asks for an enrollment password,
write the password to `/var/ossec/etc/authd.pass` before you start the agent:

```sh
sudo install -m 0640 -g wazuh /dev/null /var/ossec/etc/authd.pass
sudoedit /var/ossec/etc/authd.pass
```

Once it's connected, `sudo grep ^status /var/ossec/var/run/wazuh-agentd.state`
shows `status='connected'`; `/var/ossec/logs/ossec.log` has the details.

- The agent sends the whole journal, which holds the logs of sshd, XRDP,
  `sudo`, and fail2ban's bans; this image has no syslog files.
- `/var/ossec` is this machine's: configuration, key, logs, and queues. The
  agent itself is in `/usr/lib/wazuh-agent` and updates with the image;
  `/var/ossec/bin` and the agent's other folders link there. A file that you
  delete from `/var/ossec/etc` comes back as the image's default at the next
  boot.
- Upgrades from the manager fail, since the agent's folder is read-only. The
  image updates the agent instead, at the version in
  [`packages.txt`](packages.txt). That version changes only when its
  Renovate pull request is merged by hand, after the manager is upgraded.
- File integrity monitoring's who-data mode, which goes through auditd, isn't
  set up.

## Bans through fail2ban

The manager can ban addresses on this machine through fail2ban's `wazuh` jail,
next to the jails for SSH and XRDP. Add the `fail2ban-drop` command and an
active response to the manager's `ossec.conf`, naming the rules that should
ban in `rules_id`, such as 5763, SSH brute force:

```xml
<command>
  <name>fail2ban-drop</name>
  <executable>fail2ban-drop</executable>
</command>

<active-response>
  <command>fail2ban-drop</command>
  <location>local</location>
  <rules_id>5763</rules_id>
</active-response>
```

fail2ban bans the alert's source address on every TCP port for an hour, never
`127.0.0.1` or `::1`, and ignores the active response's `timeout`. To list
the bans, run `sudo fail2ban-client status wazuh`. To lift one, run
`sudo fail2ban-client set wazuh unbanip ADDRESS`. Wazuh's own
`firewall-drop` and `firewalld-drop` don't work on this image, because they
write to the agent's read-only folder. For the other options, see Wazuh's
[active response documentation](https://documentation.wazuh.com/current/user-manual/capabilities/active-response/index.html).
