# Build Android 14

Use an Ubuntu x86_64 host with at least 16 CPU threads, 48 GiB RAM, and 300
GiB free disk space. The validated build uses the pinned LineageOS-UL 21
manifest and OpenJDK 17.

```bash
export FIND7_BUILD_ROOT=/data/find7-android14
./scripts/bootstrap-host.sh android14
./scripts/sync-source.sh android14
./scripts/apply-patches.sh android14
./scripts/build.sh android14 bacon
```

Run `apply-patches.sh` twice before a release; the second run must report every
patch as `PRESENT`. Archive the generated manifest and SHA256SUMS with the ROM.
