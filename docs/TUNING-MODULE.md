# shadownexus_tuning (KernelSU module)

**Status: verified on one device (Galaxy A52s 5G).** With the default config it raised `read_ahead_kb` from 128 to 512 on `sda`-`sdf`, with no errors. The swappiness, VFS pressure and zram options are empty by default and have **not** been tested on a device. No performance claims are made.

Install `ShadowNexus-Tuning-<ver>.zip` from the KernelSU-Next manager (Modules -> Install from storage).

## What it does

After `sys.boot_completed`, `service.sh` writes best-effort values (failures are logged, never fatal) to `/data/local/tmp/shadownexus_tuning.log`.

## Configuration

Default `tuning.conf` ships in the module. To customise, copy it to `/data/adb/shadownexus/tuning.conf`.

| Key | Default | Effect |
|---|---|---|
| `READ_AHEAD_KB` | `512` | Read-ahead for `sd*`, `mmcblk*` **and the device that holds `/data`** (`dm-*` on encrypted phones) |
| `SWAPPINESS` | empty (unchanged) | `vm.swappiness` |
| `VFS_CACHE_PRESSURE` | empty (unchanged) | `vm.vfs_cache_pressure` |
| `ZRAM_ALGO` | empty (unchanged) | **Experimental**: compressor (`lzo`, `lzo-rle`, `lz4`, `zstd`) |
| `ZRAM_SIZE_PCT` | empty (unchanged) | **Experimental**: zram size as 25-100 % of RAM (ROM default on the tested phone: 50 %) |
| `ZRAM_MEM_LIMIT_PCT` | empty (unchanged) | **Experimental**: cap on the RAM zram may use, 10-80 % of RAM |
| `ZRAM_MAX_USED_MB` | `300` | The zram re-create is skipped if swap in use exceeds this |

Empty means "do not touch".

### zram: how and when it runs

Changing size or algorithm needs `swapoff`, `reset`, new settings, `mkswap`, `swapon`. `swapoff` must page everything back into RAM, so it is only safe while little is swapped out. The module therefore does this step **early** (it waits up to 90 s for the ROM to enable zram, then acts at once, before boot completes) and skips it if more than `ZRAM_MAX_USED_MB` is in use. If the new size cannot be set the old one is restored.

### Choosing values (from a real probe of the tested phone)

8 GB RAM, zram 3.6 GB (50 %), 2.5 GB stored in 0.9 GB of RAM (ratio 2.98 with `lzo-rle`), swap about 68 % full. A larger zram gives the system more room before lmkd has to kill apps. It is not free: the more it stores, the more RAM it holds and the less is left for the file cache. That is what `ZRAM_MEM_LIMIT_PCT` is for.

A balanced starting point (untested on a device, so try it alone and watch):

```
READ_AHEAD_KB=512
ZRAM_SIZE_PCT=75
ZRAM_MEM_LIMIT_PCT=40
ZRAM_ALGO=
```

Change one thing at a time. `ZRAM_ALGO=lz4` lowers CPU use, `zstd` stores more per MB of RAM but costs CPU. Use `tools/snk-mem-probe.sh` before and after to compare the ratio and swap use. Writeback of zram to storage exists in this kernel but is not used by the module.

## Uninstall

Remove the module in the manager. `uninstall.sh` cleans its own data. Values return to the ROM defaults after reboot.
