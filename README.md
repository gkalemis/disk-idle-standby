# disk-idle-standby

Put a Linux archive HDD into ATA standby after a configurable period without
block I/O. The daemon reads Linux sysfs counters, which does not wake a sleeping
disk, and sends `smartctl -s standby,now` only after validating the configured
mount and flushing pending filesystem changes.

This is useful for USB-to-SATA bridges that accept direct ATA standby commands
but ignore `hdparm` or SCSI power-condition timers.

## Motivation

This project started with an 8 TB WD My Book that had slept normally on an old
Ubuntu 18.04 system but remained spinning on a newer Linux host. Another USB HDD
on the same host entered standby correctly, so the problem was narrowed to the
combination of the My Book bridge, its disk, and Linux power commands.

Disk workloads were moved elsewhere and filesystem access was traced. Scheduled
Kodi library scans explained periodic wakeups, but the disk remained spinning
through much longer periods with no file activity. The bridge reported that
SCSI standby was enabled and preserved a 15-minute timer:

```text
STANDBY_Z  1
SZCT       9000
```

However, during a controlled test the filesystem was synced and unmounted, the
settings were saved again, and the device was left completely untouched for 20
minutes. It still reported `IDLE_A`, and `Start_Stop_Count` did not increase.
`sdparm --command=stop` was also ineffective.

The same bridge did correctly execute a direct ATA command through SAT:

```console
smartctl -s standby,now -d sat /dev/disk/by-id/ata-YOUR_DISK_ID
```

A non-waking check then confirmed genuine standby. This service automates that
working command while avoiding filesystem polling, unstable `/dev/sdX` names,
unsafe repeated standby commands, and accidental interference with active I/O.

## Safety model

- Requires persistent `/dev/disk/by-id/` paths; `/dev/sdX` names are rejected.
- Confirms that the expected partition is mounted at the configured mountpoint.
- Uses monotonic time, so wall-clock corrections cannot shorten the idle period.
- Checks the power state with `smartctl -n standby,3,5`, which does not wake a
  sleeping disk and uses distinct results for standby and unsupported checks.
- Flushes the filesystem and checks block counters again before standby.
- Sends standby once per idle period.
- Periodically detects non-block wakeups, including full SMART queries.
- Logs temperature when an active period starts and immediately before standby,
  without waking a sleeping disk solely to collect temperature.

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

When the disk exposes ATA temperature attribute 194 or 190, transition entries
include its temperature:

```text
disk became active; temperature=37°C
placed disk in standby after 900 idle seconds; temperature=38°C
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
