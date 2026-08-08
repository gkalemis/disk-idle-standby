# disk-idle-standby

Put a Linux archive HDD into ATA standby after a configurable period without
block I/O. The daemon reads Linux sysfs counters, which does not wake a sleeping
disk, and sends `smartctl -s standby,now` only after validating the configured
mount and flushing pending filesystem changes.

This is useful for USB-to-SATA bridges that accept direct ATA standby commands
but ignore `hdparm` or SCSI power-condition timers.

## Safety model

- Requires persistent `/dev/disk/by-id/` paths; `/dev/sdX` names are rejected.
- Confirms that the expected partition is mounted at the configured mountpoint.
- Uses monotonic time, so wall-clock corrections cannot shorten the idle period.
- Checks the power state with `smartctl -n standby,3,5`, which does not wake a
  sleeping disk and uses distinct results for standby and unsupported checks.
- Flushes the filesystem and checks block counters again before standby.
- Sends standby once per idle period.
- Periodically detects non-block wakeups, including full SMART queries.

The disk remains mounted. Normal filesystem access wakes it automatically.

## Requirements

- Linux with `/sys/class/block` and `/proc/uptime`
- Bash
- smartmontools (`smartctl`)
- util-linux (`findmnt`)
- systemd
- A bridge that supports ATA commands through SAT

Test the immediate command manually before installing:

```console
sudo sync -f /mnt/archive
sudo smartctl -s standby,now -d sat /dev/disk/by-id/ata-YOUR_DISK_ID
sudo smartctl -n standby,3,5 -i -d sat /dev/disk/by-id/ata-YOUR_DISK_ID
```

The last command should exit with status `3` when the disk is in standby.

## Installation

Copy and edit the example configuration:

```console
cp disk-idle-standby.conf.example disk-idle-standby.conf
editor disk-idle-standby.conf
```

Install and enable the service:

```console
sudo ./install.sh
```

The local `disk-idle-standby.conf` file is ignored by Git so machine-specific
disk identifiers are not accidentally published.

## Operation

```console
systemctl status disk-idle-standby.service
journalctl -u disk-idle-standby.service
```

Configuration is loaded from `/etc/default/disk-idle-standby`. After changing
it, restart the service:

```console
sudo systemctl restart disk-idle-standby.service
```

## Removal

Remove the service and executable while preserving configuration:

```console
sudo ./uninstall.sh
```

Also remove `/etc/default/disk-idle-standby`:

```console
sudo ./uninstall.sh --purge
```

## License

MIT
