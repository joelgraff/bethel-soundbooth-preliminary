# Draft upstream issue: FreeShow reports "Hardware video decoding is unavailable" although VA-API works

Status: **draft, not filed** (2026-11-17). For the FreeShow issue tracker; review before posting and leave out
anything site-specific.

**FreeShow:** 1.6.7 (.deb, `/opt/FreeShow`) · **OS:** Ubuntu 26.04.1 LTS, kernel 7.0, Sway 1.11 (FreeShow under XWayland)
**GPU:** AMD Radeon Pro WX 3200 (Polaris 12), Mesa 26.0.8 radeonsi

**What happens:** at every start FreeShow shows "Hardware video decoding is unavailable … (AMD)". Its log:

```
[LINUX] VA-API hardware video decode enabled by default (--enable-features=VaapiVideoDecoder,AcceleratedVideoDecodeLinuxGL,AcceleratedVideoEncoder,VaapiIgnoreDriverChecks)
[GPU-STATUS t=10s] gpu_compositing=enabled gpu_rasterization=enabled webgl=enabled webgl2=enabled video_decode=enabled
[GPU-HEALTH] VA drivers found: d3d12_drv_video.so, nouveau_drv_video.so, r600_drv_video.so, radeonsi_drv_video.so, ...
[GPU-HEALTH] degraded: issue=video-decode gpu_compositing=enabled video_decode=enabled probe=false vendor=AMD vaDriverMissing=false
```

**Expected:** no warning. Chromium reports `video_decode=enabled`, the VA driver is present, and `vainfo` shows
H.264 decode on radeonsi (`VAProfileH264Main: VAEntrypointVLD`, Mesa Gallium driver 26.0.8 for the WX 3200).
Only FreeShow's own probe (`probe=false`) disagrees.

**Questions for upstream:** what does the probe test (codec, resolution, container)? Polaris has no VP9 decode,
so a VP9/WebM probe would fail on hardware that decodes H.264/HEVC fine. If so, probing H.264 or reporting per
codec would avoid a misleading warning.
