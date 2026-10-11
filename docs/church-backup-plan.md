# Backup plan for the church (ideal design + cost estimate)

Status: **proposal** (2026-10-11). Written after the 2026-10-11 power outage (cut an ATEM
recording, forced a filesystem recovery, `/` reached 98%) when asked what an ideal backup system
for the *whole church* would look like and what it would cost.

**Scope note (2026-10-11):** this is about *data* backup. The question that prompted it was really
about *power* backup for the whole building — see `docs/church-power-backup-plan.md`. The church
already has a NAS, so the NAS/cost tiers below are for reference only.

**Read this first:** the data inventory below is *assumed* from what the soundbooth work has
touched. Only the soundbooth part is known in detail. Section 7 lists what to find out. Prices are
rough, taken from third-party price trackers in October 2026 or from general experience — marked
"verify" — and must be checked against the vendor before buying.

## 1. Principles

1. **3-2-1:** three copies of anything that matters, on two kinds of media, one of them **off the
   premises** (a fire, flood or theft takes out everything in the building).
2. **One copy the building's network cannot delete** (ransomware, an accident, a stolen laptop):
   versioned / immutable cloud storage, or a drive that is disconnected most of the time.
3. **Automatic and monitored.** A backup that depends on a person remembering is the same failure
   as the ATEM record button. It should run on a schedule and report failure where someone sees it.
4. **Tested restores.** An untested backup is a hope. Restore a file and a whole machine on a
   schedule (quarterly) and write down how long it took.
5. **Know who owns it.** At least two people can find the backups, the passwords and the
   instructions. Credentials live in a password manager with an emergency-access person.
6. **Encrypt before it leaves the building** (client-side), and keep the key somewhere that is
   *not* only on the thing being backed up.

Targets (adjust with the church): **recovery point** (how much work can be lost) 1 day for office
data, 1 week for the media library; **recovery time** (how long to be working again) 1 hour for
the soundbooth PC on a Sunday morning, 1 day for the office.

## 2. What should be protected (to be confirmed)

| Area | Examples | Where it lives now | Loss would mean |
|---|---|---|---|
| Soundbooth PC configuration | scripts, systemd units, Sway/GNOME config, `~/.config/soundbooth` (**contains secrets**: SRT/RTMP stream keys, dashboard token, API key) | this PC; the repo is on GitHub only partly | hours to rebuild; stream keys to reissue |
| Soundbooth content | FreeShow shows/media, Ardour sessions, announcement slides | `~/` on this PC (`/home` 869 GB, 315 GB used) | weeks of work |
| Service recordings | ATEM disk (T9), board recordings (`record-board.sh`), livestream archive | ATEM disk; Subsplash (retention unknown); this PC | irreplaceable sermons |
| Device settings | ATEM macros/SuperSource, PreSonus scenes (Universal Control on the MacBook), camera presets | on the devices only | re-programming a mixer |
| Church office | membership/giving records (ChMS), financials (QuickBooks etc.), email, shared documents | **unknown** (cloud services? office PCs?) | legal/financial exposure |
| Web presence | website, domain/DNS login, Subsplash/Planning Center admin, social accounts | **unknown** | cannot reach members |
| Credentials | password manager, 2FA recovery codes | **unknown** | everything above gets harder |
| Network | router/switch/AP configs, address plan | the devices | an afternoon of guessing |

## 3. Recommended design

```
 Sources                    On site                         Off site
 --------                   -------                         --------
 Soundbooth PC  ---nightly--> NAS (2-4 bay, RAID,            Cloud object storage
 ATEM disk T9   --after svc->  snapshots, versioned)  --nightly-->  (versioned/immutable,
 Office PCs/Mac --nightly--->      |                              client-side encrypted)
 SaaS exports   --weekly---->      +--> rotated USB drive  --> second location (pastor/
                                       (swapped monthly)         treasurer's home)
 Git (config)   ---push-------------------------------------> private GitHub repo
```

- **A NAS in the office or booth** (2-bay for one location, 4-bay if the office joins) with RAID,
  scheduled **snapshots** (so a bad sync or ransomware can be rolled back) and a UPS.
- **Cloud copy** (object storage such as Backblaze B2, Wasabi or similar), uploaded with a
  client-side-encrypting tool (restic, Kopia, borg, or the NAS vendor's own), with versioning/object
  lock so deleted data stays recoverable for a retention period (30–90 days).
- **A rotated offline drive**, swapped monthly and kept off site: the copy that survives a
  mistake, ransomware *and* a cloud-account problem.
- **Git** keeps configuration with history; the soundbooth repo should be **private** and pushed
  regularly (its `~/.config/soundbooth` secrets are *not* in it and must be backed up separately,
  encrypted).
- **SaaS data** (ChMS, accounting, email, shared drive) is *also* the church's responsibility: the
  provider keeps the service running, not your accidental deletions. Scheduled exports, or a SaaS
  backup service, cover it.
- **A bootable image of the soundbooth PC** (clone of the NVMe to an external SSD, monthly and
  after big changes) gives a one-hour recovery on a Sunday; `replicability/REBUILD.md` is the slower
  fallback.
- **Monitoring:** every job writes a result; a health check turns red if the last good backup is
  older than its limit (`soundbooth-health.sh` can host this for the booth), plus an email to two
  people for the office jobs.

## 4. What the soundbooth PC needs specifically

- `~/soundbooth-project` — already a git repo; keep the remote **private** and push after each
  session.
- `~/.config/soundbooth/*` (stream keys, dashboard token), `~/.config/freeshow`, FreeShow media,
  `~/.config/vivaldi*` profiles, Ardour sessions, `~/Documents` — nightly encrypted copy to the NAS
  and cloud. `soundbooth-backup-configs.sh` / `replicability/backups/` already exist for the config
  part (check it is scheduled and where its output goes).
- **ATEM recordings (disk T9):** copy after each service to the NAS (and cloud if size allows).
  1080p30 records at a high bitrate: roughly 157 hours of disk time were available on T9 after the
  change, so a service is on the order of a few GB per hour — measure one real service.
- PreSonus scenes/ATEM macros: export once, store with the config backup, re-export after changes.
- Power: a UPS (see `docs/ups-plan.md`) so a cut cannot corrupt the filesystem or the recording.

## 5. Cost estimate

One-time and recurring amounts, three levels. **Estimates:** the NAS prices come from third-party
trackers listing synology.com prices of about 2026-06 ([DS224+ and DS923+ listings][nas]); cloud
storage from third-party comparisons listing Backblaze B2 at about **$6.95 per TB per month** with
free egress up to 3x stored data ([price summary][b2]). Hard-drive, SSD, UPS and SaaS-backup figures
are *typical street prices, not looked up* — verify.

| | Level 1: essentials | Level 2: recommended | Level 3: ideal |
|---|---|---|---|
| NAS | none (external USB drives) | 2-bay NAS ~ $300 (DS224+ class) | 4-bay NAS ~ $600 (DS923+ class) |
| NAS drives (RAID mirror or RAID 5/6) | 2 external drives ~ $120–$200 | 2 x 4–8 TB ~ $150–$350 | 4 x 8 TB ~ $500–$800 |
| Rotated off-site drive(s) | included above | 1–2 drives ~ $100–$200 | 2 drives ~ $150–$300 |
| Soundbooth PC image drive (SSD) | ~ $60–$100 | ~ $60–$100 | ~ $60–$100 |
| UPS (booth) / (office) | ~ $150–$300 | ~ $150–$300 + ~ $100–$200 | ~ $300–$600 for both |
| **One-time total (approx.)** | **$330–$600** | **$760–$1,450** | **$1,610–$2,400** |
| Cloud storage (2 TB / 5 TB / 10 TB) | ~ $14 / month | ~ $35 / month | ~ $70 / month |
| Password manager + SaaS backup (office) | ~ $0–$5 / month | ~ $20–$60 / month | ~ $60–$150 / month |
| **Recurring total (approx.)** | **$15–$20 / month** | **$55–$95 / month** | **$130–$220 / month** |
| Annual (recurring x 12) | $180–$240 | $660–$1,140 | $1,560–$2,640 |

Drive replacement is a recurring cost too: budget a NAS drive swap about every 4–5 years.
Time is a cost: a volunteer or part-time administrator for the initial setup (a weekend) and
about an hour a month for checks and a quarterly restore test.

## 6. Roll-out order (cheap and high value first)

1. **Make the GitHub repo private** and push (it was public on 2026-10-11 — see below).
2. **Off-site copy of the irreplaceable files** — the soundbooth config + secrets (encrypted),
   service recordings, and the church's key documents — to cloud storage.
3. **Password manager with emergency access** and 2FA recovery codes printed and stored in the safe.
4. **UPS on the booth PC/ATEM** and BIOS "restore on AC power loss".
5. **NAS with snapshots** and nightly jobs from the booth and office; monitoring.
6. **Rotated off-line drive** and the first documented **restore test**.
7. **SaaS exports/backups** for ChMS, accounting, email and shared drive.
8. **Bootable image** of the soundbooth PC; schedule monthly.

## 7. Questions to answer before buying anything

- How much data is there in total (soundbooth media, recordings, office files)? How fast is it
  growing (a year of service recordings)?
- Who is the church's administrator, and who is the second person?
- What systems hold member, giving and financial data, and where do they run?
- How long must recordings and financial records be kept (policy, insurance, denomination)?
- Is there an office network, and a second building or home where an off-site drive can live?
- What is the budget, and is a recurring monthly cost acceptable or must it be one-time?
- Does Subsplash keep the livestream archive, and for how long? (Do not treat it as a backup.)

## 8. Notes from the first review

- The GitHub repository `joelgraff/bethel-soundbooth-preliminary` was **public** when checked on
  2026-10-11 although it was meant to be private; a scan of its history found no API keys, tokens
  or passwords, but it does contain equipment names, internal addresses and church operations.
  Make it private before the next push.
- `~/.config/soundbooth/` holds the stream keys and tokens and is not in git: it must be in the
  encrypted backup, not the repository.
- The ATEM's built-in streamer is configured with a Subsplash (StreamSpot) ingest address and key
  on the device itself; a factory reset of the ATEM loses it, so record it in the password manager.

[nas]: https://frontdeskreview.com/product/nas-devices/synology-ds224-plus/
[b2]: https://egresscost.com/backblaze-b2
