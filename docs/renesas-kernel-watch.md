# Renesas uPD720201 kernel watch

Monthly check for kernel news about the Renesas uPD720201 USB card failing the PreSonus
StudioLive 32SX (`unexpected command completion code 0x11`, `Not enough bandwidth for altsetting 1`).
Only findings not already listed here count as new.

## 2027-01-01

### Red Hat Bugzilla 1240798: same errors on NEC/Renesas uPD72020x cards (2015, still open)
- URL: https://bugzilla.redhat.com/show_bug.cgi?format=multiple&id=1240798
- Summary: USB DACs and a Focusrite Scarlett 18i20 (USB 2.0) fail on uPD72020x cards with the same three log lines as the booth. Device ID 0014 is the same as ours. A 2016 reporter's quirk patch says the chip can't allocate bandwidth for high-speed isochronous endpoints when the async feedback endpoint's bInterval is greater than 6. It was never merged upstream. The bug is still NEW, with an auto-close warning dated 2026-07-24.
- Affects Ubuntu kernel 7.0: probably yes. No merged fix found, and the bug matches our symptoms.
- Suggested action: nothing to install. Keep the StudioLive on the motherboard's USB ports, which work. This is a lead for a later kernel patch, not a fix.

### linux-usb "xhci features and fixes for usb-next" series (Mathias Nyman, 2026-08-06): not a fix
- URL: https://ratatoskr.run/linux-usb/2026/08/17376693/t
- Summary: 17 patches, including isochronous frame-ID and Missed Service Error fixes and a Renesas uPD720201 power-up bail-out. None mention Configure Endpoint, Parameter Error, bandwidth or Mult/Burst, so none should fix our failure.
- Affects Ubuntu kernel 7.0: no.
- Suggested action: none.

### Searches with no match
No merged fix, quirk or workaround found for completion code 0x11 on uPD720201. No Ubuntu Launchpad bug found for this on the 7.0 kernel.
