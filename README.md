# EncoreInfinitum

Backports iOS 18 **Encore Infinitum** and iOS 26 **Encore Remix** ringtones, alert tones, and vibration patterns to older jailbroken iOS devices (tested on iOS 15 only). You can try and build it for higher or lower iOS versions, but no guarantees.

## Contents

- **32 ringtones** — 25 Encore Infinitum + 7 Encore Remix
- **11 alert tones**
- **89 vibration patterns**
- Localized tone names via loctable

## Building

Requires [Theos](https://theos.dev/docs/installation).

```bash
# Build all variants (rootful arm64, rootless arm64, rootless arm64e)
bash build.sh
```

Output `.deb` packages are written to `packages/`.

### Build a single variant manually

```bash
# Rootful (checkra1n, unc0ver — arm64)
make package ARCHS=arm64

# Rootless (palera1n, Dopamine — arm64)
make package ARCHS=arm64 THEOS_PACKAGE_SCHEME=rootless

# Rootless arm64e (Dopamine on iPhone XS+)
make package ARCHS=arm64e THEOS_PACKAGE_SCHEME=rootless
```

## Installing

Copy the `.deb` for your device to the iPhone and install:

```bash
scp EncoreInfinitum-rootful-arm64.deb root@<DEVICE_IP>:/tmp/ei.deb
ssh root@<DEVICE_IP> "dpkg -i /tmp/ei.deb && killall -9 SpringBoard"
```

Or install via Filza / your package manager.

## File Layout (on device)

```
/Library/EncoreInfinitum/          # rootful
/var/jb/Library/EncoreInfinitum/   # rootless
├── Ringtones/      (.m4r)
├── AlertTones/     (.m4r)
├── Vibrations/     (.plist)
└── TL-EncoreInfinitum.loctable
```

## License

For personal/educational use only. Ringtone audio and vibration data are property of Apple Inc.
