# Soundbooth continuity plan: running and maintaining the booth without Joel

Joel Graff · started 2026-11-13, exported 2026-11-15

> Planning document (nothing here executes). The working copy is the Claude doc
> "Soundbooth continuity plan" in the Sound booth project; this file is an export of it.
> Gap status updated 2026-11-15: gaps 1–9, 11 and 12 done; gap 10 needs a booth session.
> Section numbers below count the `##` headings from the top. Changes to the live
> system still happen at the booth, per `AGENTS.md`.

## Summary and verdict

**Verdict: keep the current system, but it is not sustainable yet.** If Joel disappeared today, the booth would probably run for the next few Sundays on its own. Nobody could legally or practically maintain it after that. The design is not the problem. The problems are ownership, a shared admin password, size and documentation drift.

- **Everything that lets anyone maintain the system belongs to Joel personally.** That covers the Claude account the agent runs under, the GitHub repo and the Tailscale network. A successor or an agent with no account has no way in.
- **The admin password is generic and widely known.** The account that runs everything has full admin rights, so anyone who knows the password can change anything.
- **The system is large for one volunteer, and there is no contractor behind the stewards.** It has about 17,000 lines of custom scripts and dashboard code, 36 service units and two desktop sessions. An AI agent can carry that, but only if the docs it reads match the machine.
- **The docs have started to drift.** The rebuild script still enables a service the canonical doc forbids, and the quick reference the dashboard agent reads is out of date (section 9).

**Recommendation:** hand ownership to the church, freeze the design, simplify, and build a fallback that needs no custom code. Don't migrate now. Harden and simplify the current system on the hardware the church already has (option C, section 11). Review in six months against the tests in section 11; move to a Mac setup (option E) only if the successor cannot pass them.

**The five things that matter most, in order:**

1. Every credential in the soundbooth LastPass, with Emergency Access to the main church admin; a private admin account replaces the generic one's admin rights (section 4).
2. The repo, Tailscale and the agent's Claude account moved to church accounts on the soundbooth Gmail, with Joel and the trainee as admins.
3. The trainee trained as steward through the drills in section 11, and the third person started as the future backup.
4. A tested no-computer fallback: the ATEM records, a laptop running OBS streams from the ATEM's USB output, and a laptop feeds slides through the ATEM, with a bypass cable if the ATEM fails (section 7).
5. A full disk image of the booth PC on a spare SSD, so recovery means swapping a drive rather than rebuilding (section 8).

## What the system is today

The booth is one Ubuntu 26.04 PC running bespoke software around off-the-shelf apps. Most of it was built since July 2026 by Joel working with an AI agent. These figures are measured from the repo at commit `08505bf`, the last push on 2026-11-01:

| Part | Size | Notes |
| --- | --- | --- |
| Shell and Python scripts (`audio-routing/scripts/`) | 81 files, about 10,600 lines | Installed into `~/bin` by `install-soundbooth-system.sh` |
| systemd user units | 36 files | Grouped by `soundbooth.target`; some deliberately manual |
| Control dashboard (FastAPI + JS) | about 3,700 lines Python, 2,800 lines JS | PIN login, service buttons, previews, schedule, recording, agent chat |
| Docs (`*.md`, `docs/`) | about 4,600 lines | `STATUS.md` alone is 2,373 lines of dated log |
| Desktop sessions | 2 | Sway with waybar runs Sundays; GNOME kept as a backup login |

**Off-the-shelf parts it depends on:** FreeShow 1.6.4 (.deb), Vivaldi, Spotify, PipeWire 1.6.2 and WirePlumber 0.5.13, FFmpeg, PTZOptics CMP (unpacked AppImage), pyatem, Tailscale and Claude Code.

**Already in place that will help a successor:**

- `SYSTEM-STATE.md` as one canonical description, and `AGENTS.md` rules any agent loads.
- `install-soundbooth-system.sh --check`, which reports drift between the repo and the live machine without changing anything.
- `soundbooth-health.sh`, which returns ok, warn or fail, plus Health, Services and Troubleshooting tabs on the booth screen.
- Sunday automation: the stream starts at 09:23 once the camera answers. The ATEM records whenever the stream is live, and the stream ends when the camera powers off.
- A restricted dashboard agent, which can't run shell commands and needs a human click to start or stop the stream.
- Secrets kept out of git, and a `/handoff` command so agent sessions survive reboots.

This is a good foundation. Most church booths have nothing like `--check` or a health script. The gap is that all of it assumes someone who already understands it.

## What breaks, and when

**The automation would keep Sundays going for a while. The ability to fix anything would disappear almost at once.** The order below comes from what the repo shows is tied to Joel and what has actually failed before.

*Sundays keep running for a while; the ability to fix anything goes first:*

| Stage | When | What happens |
| --- | --- | --- |
| Likely runs on its own | First Sundays (days 0–30) | Autologin, the 09:23 stream start, auto-record and auto-end need nobody. Any fault nobody can diagnose ends that Sunday's stream or slides. |
| The agent goes dark | First weeks, as his accounts lapse | Claude Code and remote control run on Joel's personal Claude account. The dashboard chat has no API key, so operators have no agent either. |
| Remote access and the repo are lost | Months 1–6, as keys and tokens expire | Tailscale drops the booth when its node key expires (180 days by default). Pushes fail when Joel's GitHub token expires; the private repo is out of reach. |
| Updates and hardware failures pile up | Year 1 and on | Untested updates to FreeShow, PipeWire or GNOME have broken it before. A dead disk or extender has no spare, no image and nobody to rebuild it. |

The first two stages are invisible until something goes wrong. That is why Phase 1 of the plan (section 12) focuses on accounts, not training.

## Accounts, credentials and ownership

**This is the most urgent gap, because nothing else in this plan works without it.** A successor can learn the system slowly. They cannot get into accounts that belong to someone who has died, and in some cases nobody can. GitHub's successor feature covers only *public* repositories; this repo is private, so the estate would have to go through GitHub's deceased-user process case by case ([GitHub successors](https://docs.github.com/en/repositories/creating-and-managing-repositories/access-to-repositories), [deceased user policy](https://docs.github.com/en/site-policy/other-site-policies/github-deceased-user-policy)).

| What | Today | What happens without Joel | Move it to |
| --- | --- | --- | --- |
| `soundbooth` Linux password (admin rights) | Generic and widely known (Joel, 2026-11-13); per the repo the user is in the `sudo` group | **Top risk:** anyone who knows the password, or any session running as that user, has full control of the machine | Keep `soundbooth` as the generic autologin user. Add a separate admin account with a private password in LastPass; remove `soundbooth` from `sudo`, keeping the narrow `presonus-usb-reset` grant. Done at the booth on a weekday, testing the new admin login before the old rights go |
| Claude account the booth agent runs under (Claude Code, Remote Control) | Joel's personal account; the remote session is running and Joel uses it | Stops when his subscription lapses; nobody else can sign in to it | A church Claude Team plan on the soundbooth Gmail, 2 seats (Joel + trainee), standard pricing (no 501(c)(3)). The mobile app can hold both accounts and switch between them |
| Dashboard agent API key | Not set (`dashboard/README.md`) | Chat panel shows "No API key" | A key from a church Anthropic Console account on the soundbooth Gmail, with a monthly spend limit |
| FreeShow "Smart" AI key in `~/.config/freeshow/ACCESS.json` | Joel's key; feature parked 2026-10-25; AI switched off in FreeShow 2026-11-17 (CPU) | A personal key left on a church machine | **Kept (Joel, 2026-11-17).** Revisit when accounts move to church ownership |
| GitHub repo `joelgraff/bethel-soundbooth-preliminary` | Private, on Joel's personal account; the booth pushes with a personal access token | Pushes fail when the token expires; the repo may be unreachable | A church GitHub organization owned by the soundbooth Gmail plus Joel and the trainee; the booth pushes with an organization-owned deploy key |
| Tailscale network (remote SSH) | Network owned by Joel's GitHub login; booth is `soundbooth` | The booth drops off when its node key expires (default 180 days) and nobody can sign in to renew it | A church-owned network with 2 admins; tag the booth or disable its key expiry ([Tailscale](https://tailscale.com/docs/features/access-control/key-expiry.md)) |
| RDP (Remote Desktop Protocol) | GNOME's built-in remote desktop, port 3389, Tailscale only, user `soundbooth`, password in the GNOME keyring; enabled 2026-10-09 | Works only under GNOME, so it does nothing on a Sway Sunday | Retire it: `grdctl rdp disable` and disable `gnome-remote-desktop`. Remote access = Tailscale SSH + the Claude remote session |
| Dashboard PIN, `LOCAL_TOKEN`, SRT stream ID, device IPs (`~/.config/soundbooth/*.conf`) | Only on the booth; the encrypted backup (roadmap B6) is not done | A dead disk means re-issuing the stream key and rediscovering IPs | Encrypted copy on the church NAS + soundbooth LastPass |
| Subsplash | Church-paid; several admins | Low risk | Add the backup steward as admin (Joel plans to) |
| Camera web UI (HTTP Basic auth), PreSonus Universal Control, ATEM settings | On the devices and the MacBook | Can't change presets or scenes | Soundbooth LastPass + exported settings files |
| MacBook maintenance workstation login | Not recorded | Can't run ATEM Setup or Universal Control (no Linux builds) | Soundbooth LastPass |
| Wi-Fi, router and switch admin | Held by the church IT person; no list at hand | Can't reach the dashboard from a phone or fix the network | Ask the IT person to put them in the main church admin LastPass |
| Soundbooth Gmail (recovery address for everything above) | Exists; tied to the soundbooth LastPass | If its 2-step verification uses only Joel's phone, every reset is stuck | Add a second verification method; store recovery codes in the main church admin LastPass |

**Use the two LastPass accounts the church already has.** Every booth credential goes in the soundbooth LastPass. Set LastPass Emergency Access from it to the main church admin's LastPass, so the admin can open the booth vault if Joel can't ([LastPass](https://www.lastpass.com/features/emergency-access)). Confirm the feature appears on that account's plan. Keep a short paper note with the pastor or an elder saying where the vault, the repo, the disk image and the NAS backup are, and who the steward is. Review it every quarter.

## People and roles

**Running Sundays and maintaining the system are different jobs, and today Joel is the only person who can do the second.** The roles below are planned so that, within six months, no role is held by only one person.

| Role | Who | What they do | Minimum skill | Training |
| --- | --- | --- | --- | --- |
| Sunday computer operator | The third person, the trainee, and one more | Power-on order, slides, stream check, end-of-service, fallback card | Can follow a checklist and read the booth widgets | 4 supervised Sundays, then 2 solo with Joel absent from the room |
| Mixer | Current mixer + one more | House mix; board scenes | Board operation | Unchanged; add scene save/recall on the MacBook |
| Steward (maintainer) | Joel now; the trainee is the backup and the successor | Weekly and monthly checks, talks to the agent, approves and tests changes, keeps the docs honest | Comfortable typing commands an agent gives, reading output, rebooting; no programming needed | The drills in section 12, done twice each |
| Backup steward (future) | The third person, once the system is hardened | Same as steward, with the agent's help | As above | Start after Phase 2; the drills once each |
| Account owner | Main church admin (holds the main LastPass) | Emergency access to the booth vault, billing, appoints a new steward | None technical | One meeting to walk through the vault and the paper note |
| Network and NAS | Church IT person | Wi-Fi, router, switch, NAS backup share; escalation for anything network-related | Already has it | One walkthrough of the booth's network needs and the backup share |

**No outside contractor (Joel's decision).** So there is no human backstop beyond the stewards and the church IT person. The agent can't see cables, the board or the TVs, and it can't be held accountable for a decision. Three things make up for this: the six-month test (section 11), a no-PC fallback that needs no custom code (section 7), and the disk image (section 8).

**Bus factor.** Today the steward role rests on Joel; without him it rests on the trainee alone. The target is two people able to maintain the booth within six months, which means growing the third person into a backup steward. One person may hold two roles; nobody should hold three.

## The AI agent

**Keep two agents with two different jobs, both on church accounts.** The repo already has both. It chose a restricted one for the web on purpose (`dashboard/docs/agent-tools.md`).

|  | Sunday helper | Maintenance agent |
| --- | --- | --- |
| What it is | Dashboard chat panel (`/ws/agent`) | Claude Code on the booth PC, reached from the terminal (Super+4 under Sway) or the Claude app through `claude-remote.service` |
| Can do | Read health, service list and logs, HDMI output state and 4 docs; restart allowlisted services; *propose* stream start or stop, which a human must click | Anything the user it runs as can do: edit files, run scripts, commit and push |
| Who uses it | Sunday operator | Stewards only |
| Today | Built and tested with a mock; no API key, so it is off | Running and in regular use by Joel, under his personal Claude account |
| Needs | Church API key; an up-to-date `quick-reference.md` (it reads that file) | Church Claude Team seats for Joel and the trainee; `--permission-mode default` instead of `auto`, so the steward approves each action; it runs as `soundbooth`, which should lose admin rights (section 4) |

**Rules to add to `AGENTS.md` for when Joel is not the human in the loop.** The agent today assumes an expert operator. Joel decides architecture, and the agent follows his calls. With a non-expert, the agent must hold the line itself.

1. **Maintenance mode by default.** Fix faults, apply updates, keep docs true. Don't add features or redesign unless the steward and the account owner both ask in writing.
2. **No changes from Friday noon to Sunday 13:00,** except to restore service during the service itself.
3. **One change at a time.** Run `soundbooth-health.sh` and `install-soundbooth-system.sh --check` before and after. Commit with a plain-English message, then reboot-test on a weekday.
4. **Explain every step in plain words** before running it, and say how to undo it.
5. **Stop and get a second steward to review** before disk partitioning, release upgrades, sudoers or GDM changes, BIOS settings, and anything that touches the stream key. With only one steward, schedule it on a weekday with a full disk image taken first.
6. **Ask the steward to check physical things** (cables, power, board, TVs) rather than guessing. The agent cannot see them.
7. **When the live machine and `SYSTEM-STATE.md` disagree,** stop, show the difference and update the doc before fixing anything.

**The agent's real risk is stale docs, not a lack of skill.** It will act on whatever `SYSTEM-STATE.md` says. Rule 7 and the quarterly doc review in section 8 protect against that.

**Cost.** The church doesn't hold 501(c)(3) status, so plan on standard Team pricing. The Team plan now starts at 2 seats; Standard seats are $25 a month each billed monthly, or $20 billed annually ([UsagePricing](https://www.usagepricing.com/blueprint/activity/anthropic-2026-07-28-packaging)). Two seats come to about $40–$50 a month. Add a few dollars a month of API usage for the dashboard chat. **Joel's phone:** the Claude iOS and Android apps can now stay signed in to more than one account and switch without signing out ([LetsDataScience](https://letsdatascience.com/news/claude-adds-carplay-voice-mode-and-account-switching-on-mobi-a9e1f194)). Joel can keep his personal account and add the church account on the same phone.

## Sunday operation without Joel

**A normal Sunday already needs almost no expertise.** The risk is the abnormal Sunday, so the plan is a ladder of fallbacks, each simpler than the one above. Print it as one laminated card and keep it at the booth.

**Normal path (from the repo):** PreSonus on first, then the PC. Autologin starts the apps. The livestream widget counts down to 09:23 and starts the stream once the camera answers. The ATEM records while the stream is live. Powering the camera off at the end ends the stream within about a minute.

| Level | When | What the operator does | Needs the PC? |
| --- | --- | --- | --- |
| 1. Restart a part | A tile, the stream, sound to the board or a TV is wrong | Ops widget → Health tab says which part; Services tab → Restart. Or ask the dashboard chat | Yes |
| 2. Reboot | Several things wrong, or the dashboard is gone | Restart button on the bar (Sway) or the system menu (GNOME); if frozen, hold the power button. Board must be on first | Yes |
| 3. No-PC mode | The PC won't boot or can't be fixed by 09:15 | Record on the ATEM; stream from a laptop running OBS; slides from a laptop through the ATEM; house sound from the board alone | No |
| 4. Record only | Internet or Subsplash down | Press record on the ATEM; post the file later | No |

**Level 3 is the one to build now, because it is what saves a Sunday when the custom system fails. It is option F in section 11.**

- **Stream:** not from the ATEM's own encoder — Joel finds its networking and streaming unreliable, and Subsplash itself notes it "is a bit limited" ([Subsplash](https://support.subsplash.com/en/articles/9021616-setting-up-a-blackmagic-atem-mini-pro-extreme-with-subsplash-live)). Instead, a laptop running OBS takes the ATEM's USB webcam output and streams to Subsplash over SRT. Check whether the existing MacBook can run current OBS; set it up with the Subsplash stream settings saved, and test it once on a weekday test event.
- **Recording:** the ATEM records to its own disk (T9) with its record button. It doesn't need the PC or the network.
- **Slides:** the front TVs are fed through the ATEM (Joel, to be confirmed at the booth). With the PC down, a laptop running FreeShow plugs into the ATEM input that the PC's DP-2 uses today. Keep an up-to-date copy of the shows on it, and a photo of the input. One laptop can do slides or the stream comfortably, not necessarily both: if only one is available, prioritise slides in the room.
- **If the ATEM itself fails:** the front TVs lose slides and camera alike. Keep a labelled HDMI cable and a photo showing how to plug the slide source straight into the front-TV extender, bypassing the ATEM.
- **House sound:** live mics don't depend on the PC. Only computer playback (Spotify, video audio) is lost.
- **Outside TVs:** today they come from the PC (DP-4). If option C moves them to the ATEM's second HDMI output, they keep working with the PC down.

**Operator handbook.** Put the card's content and the end-of-service routine in `portal/content/` as one page. Include photos of the rack, the PC's back panel and the board, with every cable labelled. The dashboard agent can read the handbook if `quick-reference.md` points to it.

## Maintenance and updates without Joel

**Recover by swapping a disk image, and maintain on a fixed calendar.** Rebuilding from `REBUILD.md` is the last resort, not the plan, because it is stale (section 9). The church backup plan already sets a 1-hour recovery target for the booth on a Sunday morning, and only an image swap can meet it.

| When | Task | Who | Done when |
| --- | --- | --- | --- |
| After every service | Stream ended, ATEM recording stopped, board and camera off; glance at the Health tab | Operator | Card ticked |
| Weekly (Mon–Wed) | Run `~/bin/soundbooth-health.sh`; check free disk space (`/` is 46 GB and reached 98% on 2026-10-11); copy the ATEM recording off T9 | Steward | Exit code 0, or a note in `STATUS.md` |
| Monthly (a weekday at least 3 days before Sunday) | `sudo apt update && sudo apt upgrade`, then reboot, health check and `install-soundbooth-system.sh --check` | Steward with the agent | Health passes after a reboot |
| Quarterly | Refresh the disk image to the spare SSD; restore one file from the NAS; review the sealed packet; read `SYSTEM-STATE.md` against the machine with the agent; tidy `STATUS.md` | Steward + account owner | Each item dated in `STATUS.md` |
| Yearly | UPS battery test (once bought); clean the PC; check spare parts; walk the network and NAS backup with the church IT person | Steward + IT person | Dated note in STATUS.md |
| Ubuntu release upgrade | Only in a quiet season, with a fresh image first, following `docs/ubuntu-26.04-upgrade-login-incident.md`. The last upgrade broke login (2026-10-04). Ubuntu 26.04 is an LTS release, so there is no need to upgrade for years | Steward with the agent, fresh disk image first, two stewards present if possible | Two normal Sundays after it |

**Change control.** Every change goes through the repo and the installer, never a hand-edit in `~/bin` (the repo already says this). Make one change per week, and tag the repo after every good Sunday so there is always a known-good point to roll back to. Change nothing between Friday noon and Sunday 13:00. To undo: `git revert` plus the installer, or swap in the disk image.

**Hold the fragile packages.** The repo records breakages from upgrades to FreeShow, Electron, PipeWire and WirePlumber, and GNOME. Consider `apt-mark hold` on `freeshow`, `pipewire*` and `wireplumber`. Upgrade them on purpose, one at a time, with the agent, rather than in the monthly sweep.

**Disk image.** Use Clonezilla or similar to clone the whole booth disk onto a spare SSD of the same size or larger. Label it with the date and keep it in the booth. Re-clone after any significant change and at least quarterly. Restoring means swapping the drive. Before this exists, a dead disk means days of work.

## Documentation gaps found in the repo

**Twelve gaps would mislead a successor or an agent today.** Each one below was checked against the repo at `08505bf`. The top four would cause real damage if followed.

| # | Gap | Where | Effect if followed | Fix |
| --- | --- | --- | --- | --- |
| 1 | Provisioning script enables `vlc.service` and `qpwgraph.service` | `replicability/provision/install.sh` line 63 | Re-creates the VLC conflict over the ATEM capture that `SYSTEM-STATE.md` forbids | Delete that line; make `install.sh` call `install-soundbooth-system.sh` **Done 2026-11-15:** step removed; `install.sh` now defers to `install-soundbooth-system.sh` |
| 2 | Rebuild guide says "match current version, e.g. 24.04" | `replicability/REBUILD.md` step 1 | Installs the wrong Ubuntu; the machine runs 26.04.1 | Update, and point to the disk image first **Done 2026-11-15:** 26.04 LTS, disk image first, third-party sources, root-setup step |
| 3 | Package list predates Sway and Tailscale: no `sway`, `waybar`, `tailscale`, `tmux`, `foot`, `grim`, `zenity`, `wayvnc`, `python3-venv`, `spotify-client`. Snap list still has `spotify` (now apt) and `docker` (out of scope) | `replicability/provision/*.txt` | A rebuilt box has no Sway session, no remote access and no agent terminal | Regenerate from the live box with `apt-mark showmanual` **Done 2026-11-15:** regenerated against the live box (106 packages, all installed there); Spotify moved to apt; `install.sh` reports failures instead of aborting |
| 4 | Which desktop runs on Sundays is not in the canonical doc. `SYSTEM-STATE.md` (last updated 2026-10-09) says GNOME is the default; every `STATUS.md` entry since 2026-10-22 is Sway work | `SYSTEM-STATE.md` | The agent troubleshoots the wrong session | Record Sway as the Sunday session (confirmed by Joel 2026-11-13); freeze GNOME (section 11) **Done 2026-11-08:** `SYSTEM-STATE.md` now names Sway as the primary session and GNOME as the fallback |
| 5 | Installer does not create the dashboard's Python environment, which the dashboard service runs from | `install-soundbooth-system.sh` vs `dashboard/systemd/soundbooth-dashboard.service` | Dashboard fails to start after a rebuild | Add the venv step from `requirements.lock`, as the installer already does for the ATEM library **Done 2026-11-15:** installer builds/checks `dashboard/backend/.venv` from `requirements.lock` |
| 6 | Root-level settings live only on the machine: GDM autologin, the journald size cap (if applied), the RDP firewall rule, BIOS power-loss setting, Tailscale | `SYSTEM-STATE.md` mentions them; no script applies them | A rebuild boots to a login screen with no remote access | One root script plus a checklist in `REBUILD.md` **Done 2026-11-15:** `replicability/provision/root-setup.sh` (apply + `--check`) and a root-level checklist in `REBUILD.md` (BIOS, Tailscale, firewall) |
| 7 | Volunteer quick reference is stale: says qpwgraph auto-starts, Spotify is a snap at 33% (now apt at 50%), no Sway keys | `portal/content/quick-reference.md` | The dashboard agent reads this file and repeats it | Rewrite as the operator handbook (section 7) **Done 2026-11-15:** rewritten for Sway (Sunday flow, keys, widgets, fallback ladder, current levels); photos still to come with gap 10 |
| 8 | `STATUS.md` is 2,373 lines of dated log with no current-state summary at the top | `STATUS.md` | A successor can't find what is open | Add an "Open items" block at the top; archive entries older than 60 days **Done 2026-11-15:** pre-October entries archived (2026-11-08) to `docs/status-archive-2026.md` (1,145 lines left); "Open items" block added at the top 2026-11-15 |
| 9 | Pointer doc cites `docs/planning/operator-enablement.md`, which doesn't exist | Project `repo-pointer.md` | The planning thread for handoff is lost | Create it, or point to this plan **Done 2026-11-15:** `docs/planning/operator-enablement.md` now points here |
| 10 | MacBook role write-up not merged; mixer channel map not created; equipment doc has many "NEEDS VERIFICATION" items | `STATUS.md` 2026-09-14; `docs/equipment-and-connections.md` | Physical knowledge stays in Joel's head | A booth session with photos (section 10) |
| 11 | Work on the live box that isn't on GitHub: the Shutdown button entry says "Uncommitted", a commit is noted "Unpushed" | `STATUS.md` 2026-11-01, 2026-10-25 | GitHub is behind the machine; a rebuild loses it | Commit and push; add a health check for an unpushed repo **Done 2026-11-15:** 15 local commits (2026-11-08 to 11-15) pushed before this plan was merged; the health check is still to do |
| 12 | Older hardware notes outside git (`~/booth_ai/booth-context.md`) are still in the config backup | `backup-configs.sh` | Stale facts come back on restore | Retire it once the equipment doc is verified **Done 2026-11-15:** dropped from `backup-configs.sh`; its hardware facts were already in the equipment doc |

## Hardware, spares and physical knowledge

**The agent can't see any of this, so it has to be written down and photographed.** The repo already records the weak points; this section turns them into spares and labels.

**Known physical rules a successor must not break** (all from `SYSTEM-STATE.md`):

- Power the PreSonus on before or with the PC.
- The PreSonus must stay on a motherboard USB port, never the Renesas PCIe card, where its playback fails. The ATEM sits on the Renesas card. **Label both ports and both cables on the PC.**
- Only one program may open the ATEM's USB video. Mac-side ATEM work goes over the network, never USB, while the booth is running.
- Never flash camera firmware during a service.

| Item | Why | Rough cost | Status |
| --- | --- | --- | --- |
| Spare SSD with a current disk image | Turns a dead disk or a botched update into a 30-minute swap | Depends on size; must hold `/` and `/home` (315 GB used of 869 GB) | Not done |
| UPS for PC, ATEM and board | The 2026-10-11 outage cut a recording and forced a filesystem repair | about $150–$600 (`docs/ups-plan.md`) | Proposal only |
| Spare HDMI-over-Cat extender (single + 4-port) | The 2020 GoFanco units are the known weak point; the stage TV went black on 2026-09-27 | Low hundreds per kit (roadmap A1, unverified) | Upgrade not chosen |
| Spare USB cables (PreSonus, ATEM) and HDMI cables | Cheap; USB drops are a recorded fault | Under $50 | Not done |
| Fallback laptop with FreeShow | Level 3 of the Sunday ladder | Existing church laptop | Not done |

**Capture the physical knowledge in one booth session with the steward.** Bring a phone and the agent.

1. Photograph the rack, the PC's back panel and the board's back, with a label on every cable. Store the photos in the repo under `docs/photos/`.
2. Finish `docs/mixer-channel-map.md` (channels 17–24 still missing) and resolve the "NEEDS VERIFICATION" items in `docs/equipment-and-connections.md`.
3. Export board scenes (PreSonus Universal Control), ATEM settings (ATEM Software Control) and camera presets 1–9. Commit the exports.
4. Record the MacBook's model and year and what it is used for, and merge the drafted MacBook section into `SYSTEM-STATE.md`.
5. List vendor contacts in the packet: Subsplash support, PreSonus, Blackmagic, PTZOptics, the HDMI extender vendor and the local contractor.

## Sustainability: keep, simplify or migrate

**Keep the current system, harden and simplify it, and hold a Mac setup in reserve as the exit if the six-month test fails.** The custom stack is sound engineering: it can be fixed the same day and solves problems a vendor never would. OBS would not stream any better, because its SRT output hands muxing to the same FFmpeg libraries ([OBS commit note](https://git.tjdev.de/mirror/obs-studio/src/commit/77e4c1c30547e62e126e093acce0f018b6f473e5/cmake/Modules/FindLibrist.cmake)). What a mainstream setup offers is fewer moving parts and wider familiarity; option C gets most of the first without new hardware.

**Constraints (Joel, 2026-11-15):** no Windows; the ATEM's own networking and streaming are unreliable; no contractor; avoid a costly hardware upgrade by using what the church has.

| Option | What it is | Maintained by | Cost | Main risk | Verdict |
| --- | --- | --- | --- | --- | --- |
| A. Keep as is | Today's system, unchanged | Joel only | None | After Joel there is no way in: personal accounts, drifting docs, agent on his account | No |
| B. Keep and hand over | Church-owned accounts, LastPass with emergency access, private admin account, disk image on a spare SSD, laminated card and handbook, trained steward | Trainee with the agent; IT person for network and NAS | About $40–$50 a month for Claude; a spare SSD; a UPS | Still a large system; robustness depends on the docs staying true | **Yes, now** — everything else builds on it |
| C. B + harden and simplify | Fewer moving parts, more CPU margin, release discipline, independence from any agent (details below) | Same as B, with less to learn | Mostly weekday agent sessions; a CPU only if the numbers demand it | Removing something load-bearing; mitigated by `STATUS.md` history, `--check` and rollback tags | **Yes — the main path** |
| D. Linux + OBS | Same PC and Ubuntu; OBS takes the ATEM's USB feed and streams over SRT; a scene-switcher plugin schedules the start; OBS records while live | Anyone who knows OBS; fewer tutorials for Linux | No hardware | Loses the dashboard, health checks and self-repair while keeping the Linux audio and display quirks; OBS and FreeShow share one busy CPU | No — a weak middle ground |
| E. Mac + OBS | Mac mini runs OBS with hardware encoding, FreeShow, and native ATEM and PreSonus apps; outside TVs from the ATEM's second HDMI output, because the Mac drives only three screens | Any church AV volunteer | A new Mac mini, plus months of re-solving solved problems | Automation becomes plugin macros that need proving; no dashboard unless rebuilt | Only if the six-month test fails or the trainee steps away |
| F. No-PC fallback | ATEM record button for the recording; a laptop running OBS on the ATEM's USB feed for the stream (the existing MacBook, if it can run OBS) | Operators, from the card | None if the MacBook can run OBS | Untested until tried | **Keep it working whichever option is chosen**; test once |

### What option C involves

**Fewer moving parts**

- **First booth check:** is the ATEM's second HDMI output free, and can it carry program to the outside TVs? If so, it retires the ffplay window on DP-4, its two guard services, the DP-4 preview and the whole TV-side encode. Capture runs two encodes today, so this removes one from a CPU that averaged 430% and hit a load of 20 during the 2026-10-25 service.
- **Sway for Sundays; GNOME frozen as the emergency login.** GNOME stays installed and working but untouched (Joel, 2026-11-13; GNOME-only units are already labelled and gated so they do nothing under Sway, commit `d89d97c`). Retire RDP.
- **Retired code:** done. The VLC and multiview scripts were removed on 2026-11-08 (commit `6878bb0`); `sway-bar-status.py` (unused since waybar) and the `install.sh` VLC line on 2026-11-15. Git history keeps them.
- **Freeze features.** The second camera, ATEM button control, FreeShow Smart and the Subsplash panel stay parked until there is a second person who understands the system.

**More margin**

- If CPU is still tight after dropping the TV-side encode, use the cheaper options `STATUS.md` already lists: hardware encoding (VAAPI) on one leg, or a drop-in CPU for the same B450M motherboard.
- Stay on Ubuntu 26.04 LTS. Hold PipeWire, WirePlumber and FreeShow. Snapshot before every update.
- Disk image on a spare SSD; booth equipment on a UPS.

**Release discipline**

- Tag the repo after every good Sunday (for example `sunday-2026-11-15`). Rollback = check out the last good tag and run the installer.
- Monthly weekday rehearsal: trigger the schedule, stream to a Subsplash test event, record, end the stream, run the health check.
- Make `install-soundbooth-system.sh --check` and "nothing left unpushed" part of the health check.

**Independent of any agent or subscription**

- Sunday operation never needs an agent: the dashboard, health tabs and laminated card cover it.
- Keep agent instructions in `AGENTS.md`, an open convention many coding agents read, rather than in Claude-only files. Git, the docs and the tests work with whichever agent the church has later.
- Keep the dashboard chat optional and easy to point at another provider.
- Write runbooks a person can follow without an agent for the ten faults that have actually happened (from `STATUS.md`).

### The six-month test

At the review, the steward completes each of these with only the docs and the agent, with Joel not helping:

1. Recover a Sunday from a dead PC using the image swap, within one hour.
2. Run a full weekday rehearsal of a no-PC Sunday (option F).
3. Do a monthly update cycle, including a reboot test and a tag.
4. Diagnose and fix one planted fault, for example a stopped FOH bridge, from the Health tab.
5. Make one small change through the repo and installer, commit it and roll it back to the last good tag.

**Triggers.** If the steward passes, stay on B and C and repeat the test yearly. If there is no steward, or the steward can't pass with the agent's help, start option E on a quiet-season timeline, trialling a Mac beside the PC on weekday test events first. If the trainee steps away before the third person can pass the drills, start that trial at once. Keep F working throughout.

## Phased plan

**Four phases over about six months, ending in the keep-or-migrate review.** Phase 1 removes the risk that a single event locks everyone out. Doing only Phase 1 is still far better than today. Following the project's rule, executable changes are made by Claude Code at the booth and committed there. This document only plans them.

### Phase 1 — Nobody is locked out (next 30 days)

- [ ] Agree the roles with church leadership: Joel steward, trainee backup steward, main church admin as account owner, IT person for network and NAS
- [ ] Soundbooth Gmail: add a second 2-step verification method; store its recovery codes in the main church admin LastPass
- [ ] Put every booth credential in the soundbooth LastPass (section 4 table); set Emergency Access to the main church admin's LastPass
- [ ] Ask the IT person to add Wi-Fi, router and switch credentials to the main church admin LastPass
- [ ] At the booth, on a weekday: create a private admin account; test it; remove `soundbooth` from `sudo` (keep the `presonus-usb-reset` grant)
- [ ] Retire RDP (GNOME-only): disable `gnome-remote-desktop`; record it in `SYSTEM-STATE.md`
- [ ] Create a church GitHub organization on the soundbooth Gmail with Joel and the trainee as owners; transfer the repo; switch the booth to an organization-owned deploy key
- [ ] Create a church Tailscale network with 2 admins; re-join the booth, tag it or disable its key expiry; confirm SSH from the trainee's device
- [ ] Start a Claude Team plan on the soundbooth Gmail (2 seats); sign the booth's Claude Code in to it; add the church account to Joel's phone alongside his personal one
- [ ] Add the trainee as a Subsplash admin
- [ ] Remove the personal API key from FreeShow's `ACCESS.json`
- [ ] Encrypted copy of `~/.config/soundbooth/` on the church NAS

### Phase 2 — One true picture and a safety net (days 30–90)

- [ ] **First:** check at the booth whether the ATEM's second HDMI output is free and can carry program to the outside TVs
- [ ] Commit and push everything on the live box; add health checks for an unpushed repo and for `--check` drift
- [x] Fix documentation gaps 1–9 (section 9), in that order (2026-11-15; also 11 and 12)
- [x] Record Sway as the Sunday session in `SYSTEM-STATE.md` (done 2026-11-08); GNOME kept working as the fallback login (`d89d97c`)
- [ ] Add the successor rules (section 6) to `AGENTS.md`; move any Claude-only instructions there
- [ ] Write the operator handbook and laminated fallback card (section 7)
- [ ] Confirm DP-2 → ATEM → front TVs; photograph the ATEM bypass cable route
- [ ] Buy a spare SSD; make the first disk image; test that the PC boots from it
- [ ] Buy and install the UPS (`docs/ups-plan.md`); set the BIOS to power on after an outage
- [ ] Run the physical-knowledge session (section 10)
- [ ] Check the MacBook can run OBS; set up the option F stream fallback and test it on a weekday Subsplash test event
- [ ] Start tagging the repo after each good Sunday
- [ ] Start `docs/duties.md`; first rows: the podcast runbook from the stream-mix FLAC
- [x] Add an "Open items" summary to the top of `STATUS.md` (2026-11-15)

### Phase 3 — Simplify and practise without Joel (months 3–5)

- [ ] Simplify (option C): outside TVs to the ATEM's second output if the check passed; retire the DP-4 path and the TV-side encode; freeze GNOME; delete retired code
- [ ] Re-measure CPU during a service; only if still tight, try VAAPI on one leg before considering a drop-in CPU
- [ ] Hold PipeWire, WirePlumber and FreeShow; snapshot before every update
- [ ] First monthly weekday rehearsal: schedule, test-event stream, record, end, health check
- [ ] Write agent-free runbooks for the ten faults recorded in `STATUS.md`
- [ ] Joel sits out of the booth for 2 Sundays; operators run them from the handbook
- [ ] Trainee does each six-month-test drill (section 11) once with Joel watching, then once without
- [ ] Turn on the dashboard agent with a church API key; operators use it once on a Sunday
- [ ] Third person starts on the drills as the future backup steward
- [ ] One walkthrough with the church IT person: network, NAS share, where the image lives
- [ ] Duty-register interviews until Joel can't think of anything missing

### Phase 4 — Decide (month 6)

- [ ] Steward runs the five drills with Joel absent
- [ ] Account owner, steward and Joel decide: stay on B and C, or start the Mac trial (option E)
- [ ] Record the decision with its reasons in `STATUS.md`
- [ ] Schedule the next yearly review

## Undocumented duties

**Much of what Joel does isn't written down anywhere, and none of it is visible to the agent.** Start a duty register in the repo, `docs/duties.md`: one row per duty, with how often, a short how-to and who does it. Fill it by short interviews: Joel tells the agent one duty at a time, 15 minutes per session, and the agent writes the row and the how-to.

| Duty | How often | Known so far | Next step |
| --- | --- | --- | --- |
| Spotify podcast of the service | Weekly; lapsed for a few months | Short to do, but Audacity kept crashing | Use the stream-mix FLAC the booth already records every service (`~/Recordings/stream-audio/`, since 2026-10-25) as the source; write a runbook; test whether Audacity still crashes on that file |
| Cable management | As needed | Not written down | Fold into the photo and labelling session (section 10) |
| Firmware updates (camera, ATEM, PreSonus, BIOS) | Occasionally | Done from the MacBook for ATEM and PreSonus; camera has a newer version not applied | One row per device: current version, where the updater lives, "never during a service week" |
| IEM (EarMix) training for musicians | When new musicians join | Not written down | A one-page handout per EarMix, with a photo |
| Anything else Joel does weekly or monthly | — | "Probably lots" | Joel notes each one as it happens for a month, then an interview session turns the list into rows |

## Settled facts and what is still open

**Joel answered the open questions on 2026-11-13.** Those answers are folded into the sections above; this table records them in one place.

| Question | Answer (Joel, 2026-11-13) | Plan change |
| --- | --- | --- |
| Sunday desktop session | Sway. More stable than GNOME, though it still sometimes moves windows. GNOME kept only as a backup if Sway crashes | Record Sway in `SYSTEM-STATE.md`; keep GNOME as an untouched emergency login (sections 9, 11) |
| `claude-remote.service` and its account | Running; Joel reaches the booth remotely through it. Signed in to Joel's personal account. Concern: managing a church account from his personal phone | Church Claude Team plan; the mobile app now switches accounts without signing out (sections 4, 6) |
| Who knows the passwords | `soundbooth` password is generic and widely known. Wi-Fi is managed by the church IT person; no list at hand. RDP unknown to Joel | Separate private admin account; retire RDP; IT person adds Wi-Fi passwords to LastPass (section 4) |
| Subsplash | Church-paid; several admins; Joel will add the backup steward | No change needed beyond adding the backup steward |
| Steward | Joel is steward; the trainee is capable of taking it on; the third person is an operator who could grow | Trainee = backup steward; grow the third person (section 5) |
| Password manager, shared email, GitHub org | Two LastPass accounts: main church admin, and a soundbooth one tied to the soundbooth Gmail. No GitHub org mentioned | Soundbooth Gmail + LastPass become the church identity for every account (section 4) |
| Tax status | Illinois nonprofit, no 501(c)(3); state recognition is usually not accepted elsewhere | Plan on standard (non-nonprofit) pricing |
| NAS | Should have room; multi-terabyte RAID | Ask the IT person to own the backup share |
| DP-2 to the front TVs | Through the ATEM, to be confirmed; the ATEM is used to put the camera on the front TVs | ATEM is a single point of failure for the front screens; keep a bypass cable (section 7) |
| Contractor | None for the foreseeable future | Removed from the plan; the six-month test and the fallback carry more weight (section 11) |
| Undocumented duties | Many: the Spotify podcast (lapsed; Audacity kept crashing), cable management, firmware updates, IEM training | New duty register (section on duties) |

**Still open:**

- [ ] Budget for a UPS, a spare SSD and spare extenders
- [ ] Who administers the NAS (likely the church IT person)
- [ ] Confirm DP-2 → ATEM → front TVs at the booth, and whether an ATEM HDMI output can feed the outside TVs
- [ ] Confirm LastPass Emergency Access is available on the soundbooth account's plan

## Sources

**The repo**, `joelgraff/bethel-soundbooth-preliminary` at commit `08505bf` (2026-11-01). The links are private and open only for accounts with access:

- [SYSTEM-STATE.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/SYSTEM-STATE.md) and [STATUS.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/STATUS.md)
- [AGENTS.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/AGENTS.md) and [dashboard/docs/agent-tools.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/dashboard/docs/agent-tools.md)
- [replicability/REBUILD.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/replicability/REBUILD.md) and [replicability/provision/install.sh](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/replicability/provision/install.sh)
- [docs/claude-remote-continuity.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/docs/claude-remote-continuity.md), [docs/church-backup-plan.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/docs/church-backup-plan.md), [docs/ups-plan.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/docs/ups-plan.md), [docs/av-upgrades-roadmap.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/docs/av-upgrades-roadmap.md), [docs/equipment-and-connections.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/docs/equipment-and-connections.md)
- [portal/content/quick-reference.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/portal/content/quick-reference.md) and [dashboard/README.md](https://github.com/joelgraff/bethel-soundbooth-preliminary/blob/main/dashboard/README.md)

**Outside sources:**

- [Tailscale: Key expiry](https://tailscale.com/docs/features/access-control/key-expiry.md) — 180-day default, per-device disable, tagged devices
- [GitHub: Personal repository access and collaboration](https://docs.github.com/en/repositories/creating-and-managing-repositories/access-to-repositories) and [GitHub Deceased User Policy](https://docs.github.com/en/site-policy/other-site-policies/github-deceased-user-policy) — successors and what they can reach
- [Subsplash: Setting up a Blackmagic ATEM Mini Pro/Extreme with Subsplash Live](https://support.subsplash.com/en/articles/9021616-setting-up-a-blackmagic-atem-mini-pro-extreme-with-subsplash-live) — direct ATEM streaming and its caveat
- [Anthropic: Claude for Nonprofits](https://www.anthropic.com/news/claude-for-nonprofits) and [Claude Help Center: Getting started with Claude for Nonprofits](https://support.claude.com/en/articles/12893767-getting-started-with-claude-for-nonprofits) — Team plan discount, eligibility, Claude Code included

**Added 2026-11-13 with Joel's answers:**

- [UsagePricing: Claude Team minimum cut from 5 seats to 2](https://www.usagepricing.com/blueprint/activity/anthropic-2026-07-28-packaging) — seat prices
- [LetsDataScience: Claude adds account switching on mobile](https://letsdatascience.com/news/claude-adds-carplay-voice-mode-and-account-switching-on-mobi-a9e1f194) — several accounts on one phone
- [LastPass: Emergency Access](https://www.lastpass.com/features/emergency-access) and [How to get started with Emergency Access](https://blog.lastpass.com/2016/07/how-to-get-started-with-lastpass-emergency-access) — the trusted contact needs their own LastPass account

**Added 2026-11-15 with the options review:**

- [OBS Studio commit: mpegts muxing delegated to avformat](https://git.tjdev.de/mirror/obs-studio/src/commit/77e4c1c30547e62e126e093acce0f018b6f473e5/cmake/Modules/FindLibrist.cmake) and [OBS wiki: Streaming with SRT or RIST](https://obsproject.com/wiki/Streaming-With-SRT-or-RIST-Protocols) — OBS's SRT output uses the FFmpeg libraries
- [Apple: How many displays can be connected to Mac mini (2024) with M4](https://support.apple.com/en-gb/148271) — up to three external displays
- [Picture Line: ATEM Mini Extreme](https://pictureline.com/products/blackmagic-design-atem-mini-extreme) — two separate HDMI outputs, each a switchable aux output
- [OBS forum: Advanced Scene Switcher](https://obsproject.com/forum/threads/advanced-scene-switcher.48264/post-545897) — date-based macro to start streaming
