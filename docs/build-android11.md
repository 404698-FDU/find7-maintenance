# Build Android 11

Use an Ubuntu x86_64 host with at least 16 CPU threads, 32 GiB RAM, and 250
GiB free disk space. The validated build uses LineageOS 18.1 and OpenJDK 11.

```bash
export FIND7_BUILD_ROOT=/data/find7-android11
./scripts/bootstrap-host.sh android11
./scripts/sync-source.sh android11
./scripts/apply-patches.sh android11
./scripts/build.sh android11 bacon
```

The product targets the merged partition layout. Back up modem, EFS, and all
user data before flashing.
