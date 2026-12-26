# Still on Windows 10? Check ESU and Windows 11 Upgrade in 30 Seconds

Windows 10 support ended in October 2025. Home PCs can still get security updates through **Extended Security Updates (ESU)** until **October 12, 2027**, but only if they are enrolled.

Most people can't tell if they are enrolled, or if their PC can move to Windows 11 for free. This free tool checks both and tells you, in plain English, **what your best option is**.

## What it checks

| Check | What you want to see | Why it matters |
| --- | --- | --- |
| Windows version | Windows 10 22H2 | ESU only works on version 22H2 |
| Activation | Yes | The free move to Windows 11 keeps your activation only if Windows 10 is activated |
| Security updates (ESU) | Enrolled | Not enrolled means no security updates at all |
| Last update installed | In the last 60 days | Shows if updates are really arriving |
| Windows' own Windows 11 check | Ready | The same result Windows Update uses, if Windows has run it |
| CPU | On the Windows 11 list | Intel 8th gen or newer, AMD Ryzen 2000 or newer |
| RAM and disk | 4 GB and 64 GB or more | Windows 11 minimums |
| Boot mode | UEFI | Windows 11 needs UEFI. Legacy (CSM) mode can be changed |
| TPM | Found, version 2.0 | Often built in but turned off in the BIOS |

## What it tells you

| What the tool finds | Your best option |
| --- | --- |
| The PC can run Windows 11 | Move to Windows 11 for free. If Windows 10 is activated, Windows 11 activates by itself (Home to Home, Pro to Pro) |
| Only a BIOS setting is in the way (Legacy mode, TPM off) | Change the setting, then move to Windows 11. The tool shows the exact steps |
| The CPU, RAM or disk is too old | Stay on Windows 10 with ESU until October 12, 2027, and plan your next PC |
| Not enrolled in ESU | How to enroll: free with Windows Backup, with 1,000 Microsoft Rewards points, or a one-time payment |
| ESU says "not eligible" | Why: child account, not an administrator, work or school PC, or edition |

## Safe by design

- **Read-only.** It changes nothing. It does not enroll you, upgrade you or touch the BIOS.
- **No administrator rights needed.** Run it as administrator to see the TPM in more detail.
- **Offline.** It sends nothing anywhere.
- **No tricks.** It does not bypass Windows 11 requirements or ESU checks.

## How to run it

1. Download [`Check-Windows10Options.ps1`](https://github.com/30SecondPCTips/windows-10-stay-or-upgrade/releases/latest/download/Check-Windows10Options.ps1). One click: the file goes to your Downloads folder.
2. Open the Start menu, type **PowerShell** and open **Windows PowerShell**.
3. Paste this line and press Enter:

   ```powershell
   powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\Check-Windows10Options.ps1"
   ```

   `-ExecutionPolicy Bypass` only applies to this one run. It does not change your PC's settings.

## Example: an older PC that is not enrolled in ESU

```text
Windows 10: stay or upgrade?
----------------------------
Windows               : Windows 10 Pro 22H2 (build 19045.6456)
Activated             : Yes
Security updates (ESU): Not enrolled yet
Last update installed : 2026-12-05 (20 days ago)

Windows 11 requirements
Windows' own check    : Not ready: CPU model (not on the Windows 11 list), TPM 2.0
CPU                   : Intel(R) Core(TM) i5-4590 CPU @ 3.30GHz
RAM                   : 8 GB
System disk           : 500 GB
Boot mode             : UEFI
Secure Boot           : Off (that is fine for the upgrade)
TPM                   : Found (version 1.2)

Result
This PC can't officially run Windows 11. Stay on Windows 10 with ESU until
October 12, 2027, and plan your next PC before then.

What to do
1. The CPU (Intel(R) Core(TM) i5-4590 CPU @ 3.30GHz) is not on Microsoft's Windows 11 list.
2. The TPM is version 1.2. Windows 11 needs TPM 2.0.
3. You are not enrolled in ESU yet, so this PC gets no security updates. To enroll
   (open until October 12, 2027): Settings, then Update & Security, then Windows Update,
   then Enroll now.
4. Choose a free option (sync your settings with Windows Backup, or 1,000 Microsoft
   Rewards points), or pay once (30 US dollars, or the local price).
```

## Questions

**Do I need to enroll again for 2027?**
No. If you were already enrolled, your coverage continues to October 12, 2027 by itself.

**The Enroll now button is missing. Why?**
Install all updates, restart and check again. You also need Windows 10 version 22H2, an administrator account, and a Microsoft account. The tool shows the reason Windows gives.

**Is moving to Windows 11 really free?**
Yes, if the PC meets the requirements and Windows 10 is activated. Your digital license moves with you: Home becomes Windows 11 Home, Pro becomes Windows 11 Pro.

**My CPU shows "Unknown". Can I still upgrade?**
Maybe. Some Celeron, Pentium, Atom and Xeon chips are on Microsoft's list and some are not. Microsoft's PC Health Check app gives the final answer.

**Windows 10 Enterprise, Education or LTSC?**
The free home ESU program is not for these. Work and school PCs get ESU through the organization. LTSC versions have their own end dates.

**Windows is not activated. What now?**
[windows-not-activated](https://github.com/30SecondPCTips/windows-not-activated) finds out why and what fixes it.

## Use it in your own scripts

```powershell
$info = & .\Check-Windows10Options.ps1 -AsObject
$info.ESU               # Enrolled, Not enrolled yet, Not eligible, ...
$info.CanRunWindows11   # Yes, After a BIOS change, No, ...
$info.WhatToDo          # the steps, as a list
```

## Learn more

- Game or Windows 11 says Secure Boot or TPM is off? [secure-boot-check](https://github.com/30SecondPCTips/secure-boot-check)
- Windows not activated after a new motherboard or reinstall? [windows-not-activated](https://github.com/30SecondPCTips/windows-not-activated)
- Check your Windows license type: [windows-license-check](https://github.com/30SecondPCTips/windows-license-check)
- Full guide: [Still on Windows 10? What to do now](https://kbkeys.com/still-on-windows-10/)
- More short tips: [30 Second PC Tips on YouTube](https://www.youtube.com/@30SecondPCTips)

30 Second PC Tips is made by [KBKeys](https://kbkeys.com), an online store that sells Windows and Office keys.

## License

[MIT](LICENSE). Use it, change it and share it freely.

Microsoft and Windows are trademarks of Microsoft. This project is not affiliated with or endorsed by Microsoft.
