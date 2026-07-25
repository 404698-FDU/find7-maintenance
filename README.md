# OPPO Find 7 maintenance

Reproducible build entry point for LineageOS 18.1 (Android 11) and LineageOS
21 (Android 14) on the OPPO Find 7. Device-specific changes live in the
device, common-device, kernel, and vendor repositories. This repository keeps
the pinned manifests, cross-project Android source patches, build scripts, and
bring-up documentation.

## Repositories

- `404698-FDU/android_device_oppo_find7`
- `404698-FDU/android_device_oppo_msm8974-common`
- `404698-FDU/android_kernel_oppo_msm8974`
- `404698-FDU/proprietary_vendor_oppo`
- `404698-FDU/find7-maxxaudio`

## Build from scratch

On a supported Ubuntu host:

```bash
./scripts/bootstrap-host.sh android14
./scripts/sync-source.sh android14
./scripts/apply-patches.sh android14
./scripts/build.sh android14 bacon
```

Replace `android14` with `android11` for LineageOS 18.1. Set
`FIND7_BUILD_ROOT` to place source, output, ccache, and logs on a persistent
data disk. See `docs/build-android11.md` and `docs/build-android14.md` before
starting a full build.

## Partition requirement

The published products target the merged Find 7 partition layout with a
2,038,431,744-byte system partition. Do not flash them on the factory or LVM
layout without first following the documented migration procedure.

## Project status

Android 11 is the stable baseline. Android 14 boots and has validated display,
Wi-Fi, radio, camera, audio, MTP, and MediaCodec fixes; NFC and GPS should be
rechecked on every clean build. MaxxAudio is maintained separately.
