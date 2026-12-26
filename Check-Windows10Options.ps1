<#
.SYNOPSIS
    Still on Windows 10? Shows if you are still getting security updates (ESU),
    and if this PC can move to Windows 11 for free. In plain English.

.DESCRIPTION
    Check-Windows10Options looks at:

      - Your Windows version, edition and activation
      - Extended Security Updates (ESU): enrolled, can enroll, or not eligible
      - When the last update was installed
      - Windows 11 requirements: CPU, RAM, disk, UEFI and Secure Boot, TPM 2.0
      - The result of Windows' own Windows 11 check, if Windows has run it

    Then it tells you your best option: move to Windows 11, change a BIOS
    setting first, or stay on Windows 10 with ESU until October 12, 2027.

    It is read-only: it changes nothing and sends nothing over the internet.
    It works without administrator rights. Run it as administrator to also
    see the TPM status in detail.

.PARAMETER AsObject
    Return the findings as an object instead of printing them.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Check-Windows10Options.ps1

.NOTES
    Made by 30 Second PC Tips. MIT License.
    Microsoft and Windows are trademarks of Microsoft. Not affiliated with Microsoft.
#>

[CmdletBinding()]
param(
    [switch]$AsObject
)

$ErrorActionPreference = 'Stop'

$EsuEndDate = 'October 12, 2027'

function Get-RegValue {
    param([string]$Path, [string]$Name)
    try { return (Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop).$Name }
    catch { return $null }
}

function Get-Cim {
    param([string]$ClassName, [string]$Filter, [string]$Namespace)
    try {
        $p = @{ ClassName = $ClassName; ErrorAction = 'Stop' }
        if ($Filter) { $p.Filter = $Filter }
        if ($Namespace) { $p.Namespace = $Namespace }
        return @(Get-CimInstance @p)
    }
    catch { return @() }
}

$isAdmin = $false
try {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $isAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
catch { $isAdmin = $false }

# ---- Windows version and edition -------------------------------------------

$cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build = 0
try { $build = [int](Get-RegValue $cv 'CurrentBuildNumber') } catch { $build = 0 }
$ubr = Get-RegValue $cv 'UBR'
$displayVersion = [string](Get-RegValue $cv 'DisplayVersion')
if (-not $displayVersion) { $displayVersion = [string](Get-RegValue $cv 'ReleaseId') }
$editionId = [string](Get-RegValue $cv 'EditionID')

$isWin11 = ($build -ge 22000)
$isWin10 = ($build -ge 10240 -and $build -lt 22000)

$editionNames = @{
    'Core'                    = 'Home'
    'CoreN'                   = 'Home N'
    'CoreSingleLanguage'      = 'Home Single Language'
    'CoreCountrySpecific'     = 'Home China'
    'Professional'            = 'Pro'
    'ProfessionalN'           = 'Pro N'
    'ProfessionalEducation'   = 'Pro Education'
    'ProfessionalWorkstation' = 'Pro for Workstations'
    'Education'               = 'Education'
    'Enterprise'              = 'Enterprise'
    'EnterpriseS'             = 'Enterprise LTSC'
    'IoTEnterpriseS'          = 'IoT Enterprise LTSC'
    'IoTEnterprise'           = 'IoT Enterprise'
}
$edition = $editionNames[$editionId]
if (-not $edition) { $edition = $editionId }

$isLtsc = ($editionId -match 'S$' -and $editionId -match 'Enterprise')
$isBusiness = ($editionId -match '^(Enterprise|Education|IoTEnterprise)')
$isHomeOrPro = ($editionId -match '^(Core|Professional)')

$windowsName = $(if ($isWin11) { 'Windows 11' } elseif ($isWin10) { 'Windows 10' } else { 'Windows' })
$windowsText = ("$windowsName $edition $displayVersion").Trim() -replace '\s+', ' '
if ($build -gt 0) {
    $windowsText += $(if ($null -ne $ubr) { " (build $build.$ubr)" } else { " (build $build)" })
}

# ---- Activation ------------------------------------------------------------

$activated = 'Unknown'
$esuLicense = $false
$lic = Get-Cim -ClassName 'SoftwareLicensingProduct' -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL"
if ($lic.Count -gt 0) {
    $winLic = @($lic | Where-Object { $_.Name -notmatch 'ESU' })
    if ($winLic.Count -gt 0) {
        $activated = $(if (@($winLic | Where-Object { $_.LicenseStatus -eq 1 }).Count -gt 0) { 'Yes' } else { 'No' })
    }
    $esuLicense = (@($lic | Where-Object { $_.Name -match 'ESU' -and $_.LicenseStatus -eq 1 }).Count -gt 0)
}

# ---- Extended Security Updates (consumer ESU) ------------------------------

$esuKey = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows\ConsumerESU'
$esuElig = Get-RegValue $esuKey 'ESUEligibility'
$esuResult = Get-RegValue $esuKey 'ESUEligibilityResult'

$esuReasons = @{
    3  = 'this edition of Windows is not part of the home ESU program'
    4  = 'this looks like a work or school PC'
    5  = 'you are not signed in with an administrator account'
    6  = 'you are signed in with a child account'
    7  = 'ESU is not offered in your region'
    8  = 'this PC is joined to a work or school (Azure / Entra) account'
}

$esu = 'Unknown'
$esuDetail = ''
if ($isWin11) { $esu = 'Not needed on Windows 11' }
elseif ($isBusiness) { $esu = 'Home ESU program does not apply' }
elseif ($esuElig -eq 3) { $esu = 'Enrolled'; $esuDetail = 'this device' }
elseif ($esuElig -eq 5) { $esu = 'Enrolled'; $esuDetail = 'Microsoft account' }
elseif ($esuLicense) { $esu = 'Enrolled'; $esuDetail = 'ESU license found' }
elseif ($esuElig -eq 2) { $esu = 'Not enrolled yet' }
elseif ($esuElig -eq 8) { $esu = 'Not enrolled: sign in first' }
elseif ($esuElig -eq 1) {
    $esu = 'Not eligible'
    if ($null -ne $esuResult -and $esuReasons.ContainsKey([int]$esuResult)) { $esuDetail = $esuReasons[[int]$esuResult] }
}

$esuText = $(if ($esuDetail) { "$esu ($esuDetail)" } else { $esu })

# ---- Last update installed -------------------------------------------------

$lastUpdate = $null
$daysSinceUpdate = $null
try {
    $hf = @(Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending)
    if ($hf.Count -gt 0) {
        $lastUpdate = [datetime]$hf[0].InstalledOn
        $daysSinceUpdate = [int]((Get-Date) - $lastUpdate).TotalDays
    }
}
catch { }
$lastUpdateText = $(if ($lastUpdate) { '{0} ({1} days ago)' -f $lastUpdate.ToString('yyyy-MM-dd'), $daysSinceUpdate } else { 'Unknown' })

# ---- Windows 11 requirements -----------------------------------------------

# CPU
$cpu = Get-Cim -ClassName 'Win32_Processor' | Select-Object -First 1
$cpuName = $(if ($cpu) { ([string]$cpu.Name).Trim() -replace '\s+', ' ' } else { 'Unknown' })
$cpuCores = $(if ($cpu) { [int]$cpu.NumberOfCores } else { 0 })
$cpuMhz = $(if ($cpu) { [int]$cpu.MaxClockSpeed } else { 0 })
$cpu64 = $(if ($cpu -and $cpu.AddressWidth) { [int]$cpu.AddressWidth -eq 64 } else { [Environment]::Is64BitOperatingSystem })

function Get-CpuVerdict {
    param([string]$Name)
    if (-not $Name -or $Name -eq 'Unknown') { return 'Unknown' }
    # Intel Core Ultra and Core 3/5/7 (Series 1 and 2): newer than 12th gen
    if ($Name -match 'Core\(TM\) Ultra|Core Ultra') { return 'Yes' }
    if ($Name -match 'Core\(TM\) [3579] \d{3}') { return 'Yes' }
    # Intel Core i3/i5/i7/i9 with a model number
    if ($Name -match 'Core\(TM\) i[3579]-(\d{4,5})') {
        $num = $Matches[1]
        # 5 digits (10700, 12400) or 4 digits starting with 1 (1135G7, 1235U): 10th gen or newer
        # 4 digits starting with 2 to 9 (2500K, 8250U): that digit is the generation
        $gen = $(if ($num.Length -eq 5 -or $num.StartsWith('1')) { [int]$num.Substring(0, 2) } else { [int]$num.Substring(0, 1) })
        if ($gen -ge 8) { return 'Yes' } else { return 'No' }
    }
    if ($Name -match 'Core\(TM\) i[3579]-\d{3}[^\d]|Core\(TM\) i[3579]-\d{3}$|Core\(TM\) i[3579] CPU|Core\(TM\)2|Pentium\(R\) (4|D|Dual)|Celeron\(R\) CPU') { return 'No' }
    # AMD Ryzen: 2000 series and newer. New names (Ryzen AI ...) have no 4-digit number.
    if ($Name -match 'Ryzen') {
        if ($Name -match 'Ryzen(?: Threadripper)?(?: PRO)?(?: [3579])?(?: PRO)? (\d)\d{3}') {
            if ([int]$Matches[1] -ge 2) { return 'Yes' } else { return 'No' }
        }
        if ($Name -match 'Ryzen AI') { return 'Yes' }
        return 'Unknown'
    }
    if ($Name -match '\bFX(\(tm\))?-|\bA(4|6|8|9|10|12)-\d|Phenom|Athlon\(tm\) II|Athlon\(tm\) 64|Athlon 64|Opteron') { return 'No' }
    return 'Unknown'
}
$cpuVerdict = Get-CpuVerdict $cpuName

# RAM (installed sticks first, then what Windows can use)
$ramGB = 0
$mem = Get-Cim -ClassName 'Win32_PhysicalMemory'
if ($mem.Count -gt 0) {
    $sum = 0
    foreach ($m in $mem) { $sum += [double]$m.Capacity }
    $ramGB = [math]::Round($sum / 1GB, 1)
}
if ($ramGB -le 0) {
    $cs = Get-Cim -ClassName 'Win32_ComputerSystem' | Select-Object -First 1
    if ($cs) { $ramGB = [math]::Round([double]$cs.TotalPhysicalMemory / 1GB, 1) }
}
$ramOk = $(if ($ramGB -le 0) { $null } else { $ramGB -ge 3.5 })

# System disk size
$diskGB = 0
try {
    $sysLetter = $env:SystemDrive.TrimEnd(':')
    $disk = Get-Partition -DriveLetter $sysLetter -ErrorAction Stop | Get-Disk -ErrorAction Stop
    $diskGB = [math]::Round([double]$disk.Size / 1e9)
}
catch {
    $ld = Get-Cim -ClassName 'Win32_LogicalDisk' -Filter "DeviceID='$($env:SystemDrive)'" | Select-Object -First 1
    if ($ld) { $diskGB = [math]::Round([double]$ld.Size / 1e9) }
}
$diskOk = $(if ($diskGB -le 0) { $null } else { $diskGB -ge 60 })

# Boot mode and Secure Boot
$bootMode = 'Unknown'
$fw = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control' 'PEFirmwareType'
if ($fw -eq 2) { $bootMode = 'UEFI' }
elseif ($fw -eq 1) { $bootMode = 'Legacy' }
elseif ($env:firmware_type) { $bootMode = $(if ($env:firmware_type -match 'UEFI') { 'UEFI' } else { 'Legacy' }) }

$secureBoot = 'Unknown'
$sb = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' 'UEFISecureBootEnabled'
if ($sb -eq 1) { $secureBoot = 'On' }
elseif ($sb -eq 0) { $secureBoot = 'Off (that is fine for the upgrade)' }
elseif ($bootMode -eq 'Legacy') { $secureBoot = 'Not possible in Legacy mode' }

# TPM
$tpm = 'Not found'
$tpmVersion = ''
try {
    $dev = @(Get-PnpDevice -Class SecurityDevices -ErrorAction Stop | Where-Object { $_.FriendlyName -match 'Trusted Platform Module' })
    if ($dev.Count -gt 0) {
        $d = $dev | Select-Object -First 1
        if ($d.FriendlyName -match '(\d\.\d)') { $tpmVersion = $Matches[1] }
        $tpm = $(if ($d.Status -eq 'OK') { 'Found' } else { 'Found, but has a problem' })
    }
}
catch {
    $dev = @(Get-Cim -ClassName 'Win32_PnPEntity' -Filter "PNPClass='SecurityDevices'" | Where-Object { $_.Name -match 'Trusted Platform Module' })
    if ($dev.Count -gt 0) {
        if ($dev[0].Name -match '(\d\.\d)') { $tpmVersion = $Matches[1] }
        $tpm = 'Found'
    }
    else { $tpm = 'Unknown' }
}
$tpmReady = $null
if ($isAdmin) {
    try { $t = Get-Tpm; $tpmReady = [bool]($t.TpmPresent -and $t.TpmReady) } catch { }
}
$tpmOk = $(if ($tpm -eq 'Unknown') { $null } else { ($tpm -eq 'Found' -and $tpmVersion -eq '2.0' -and $tpmReady -ne $false) })

# Windows' own Windows 11 check (the compatibility appraiser)
$appraiser = $null
$appraiserReasons = @()
$ind = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\TargetVersionUpgradeExperienceIndicators'
try {
    $keys = @(Get-ChildItem -Path $ind -ErrorAction Stop | ForEach-Object { $_.PSChildName })
    foreach ($k in @('GE25H2', 'GE24H2', 'NI23H2', 'NI22H2', 'CO21H2')) {
        if ($keys -contains $k) {
            $red = [string](Get-RegValue "$ind\$k" 'RedReason')
            if ($red) {
                $appraiser = $k
                $appraiserReasons = @($red -split '[\s,;]+' | Where-Object { $_ -and $_ -ne 'None' })
                break
            }
        }
    }
}
catch { }

$reasonText = @{
    'Tpm'             = 'TPM 2.0'
    'TpmVersion'      = 'TPM 2.0'
    'UefiSecureBoot'  = 'UEFI and Secure Boot'
    'Memory'          = 'RAM (needs 4 GB)'
    'CPU'             = 'CPU cores or speed'
    'CpuFms'          = 'CPU model (not on the Windows 11 list)'
    'SystemDriveSize' = 'Disk size (needs 64 GB)'
    'SModeState'      = 'S mode'
    'SystemDriveFull' = 'Not enough free disk space'
}
$appraiserText = 'Not run on this PC yet'
if ($appraiser) {
    if ($appraiserReasons.Count -eq 0) { $appraiserText = 'Ready' }
    else {
        $names = @($appraiserReasons | ForEach-Object { if ($reasonText[$_]) { $reasonText[$_] } else { $_ } } | Select-Object -Unique)
        $appraiserText = 'Not ready: ' + ($names -join ', ')
    }
}

# ---- Can this PC run Windows 11? -------------------------------------------

$cpuSpecOk = ($cpuCores -ge 2 -and $cpuMhz -ge 1000 -and $cpu64)
$hardwareBlocks = @()
$settingBlocks = @()

if ($cpu -and -not $cpuSpecOk) { $hardwareBlocks += 'The CPU needs at least 2 cores, 1 GHz and 64-bit.' }
if ($cpuVerdict -eq 'No' -or $appraiserReasons -contains 'CpuFms') { $hardwareBlocks += "The CPU ($cpuName) is not on Microsoft's Windows 11 list." }
if ($ramOk -eq $false -or $appraiserReasons -contains 'Memory') { $hardwareBlocks += "The PC has $ramGB GB of RAM. Windows 11 needs 4 GB." }
if ($diskOk -eq $false -or $appraiserReasons -contains 'SystemDriveSize') { $hardwareBlocks += "The system disk is $diskGB GB. Windows 11 needs 64 GB." }
if ($tpmVersion -and $tpmVersion -ne '2.0') { $hardwareBlocks += "The TPM is version $tpmVersion. Windows 11 needs TPM 2.0." }

if ($bootMode -eq 'Legacy') { $settingBlocks += 'The PC starts in old Legacy (CSM) mode. Windows 11 needs UEFI.' }
elseif ($bootMode -ne 'UEFI' -and $appraiserReasons -contains 'UefiSecureBoot') { $settingBlocks += 'Windows says UEFI and Secure Boot are not ready.' }
if ($tpm -eq 'Not found' -and -not $tpmVersion) { $settingBlocks += 'Windows does not see a TPM. On most PCs from 2017 or later it is built in but turned off.' }
elseif ($tpmReady -eq $false) { $settingBlocks += 'A TPM was found, but it is not ready.' }

$canRun11 = 'Unknown'
if ($hardwareBlocks.Count -gt 0) { $canRun11 = 'No' }
elseif ($settingBlocks.Count -gt 0) { $canRun11 = 'After a BIOS change' }
elseif ($appraiser -and $appraiserReasons.Count -eq 0) { $canRun11 = 'Yes' }
elseif ($cpuVerdict -eq 'Yes' -and $tpmOk -and $bootMode -eq 'UEFI' -and $ramOk -ne $false -and $diskOk -ne $false) { $canRun11 = 'Yes' }
elseif ($cpuVerdict -eq 'Unknown' -and $tpmOk -and $bootMode -eq 'UEFI') { $canRun11 = 'Probably (check the CPU)' }

# ---- Work out the advice ---------------------------------------------------

$result = ''
$steps = @()

if ($isWin11) {
    $result = "You already have Windows 11. Windows 10 ESU does not apply to you."
    $steps += 'Keep Windows Update on. Windows 11 gets security updates as normal.'
    if ($activated -eq 'No') { $steps += 'Windows is not activated. Open Settings, then System, then Activation, to see why.' }
}
elseif (-not $isWin10) {
    $result = 'This tool is for Windows 10 PCs.'
}
else {
    # Windows 10
    if ($isLtsc) {
        $result = "You have Windows 10 $edition. LTSC versions have their own support dates, and the home ESU program does not apply."
        $steps += "Check your version's end date on Microsoft's lifecycle page (search: Windows 10 $edition lifecycle)."
    }
    elseif ($isBusiness) {
        $result = "You have Windows 10 $edition. The free home ESU program is not for this edition."
        $steps += 'Work and school PCs get ESU through the organization (paid business ESU). Ask your IT team.'
    }
    else {
        # Home and Pro
        if ($displayVersion -and $displayVersion -ne '22H2') {
            $steps += "You have version $displayVersion. ESU needs Windows 10 version 22H2. Install all updates in Windows Update to get 22H2 first."
        }

        if ($canRun11 -eq 'Yes' -or $canRun11 -like 'Probably*') {
            $result = $(if ($canRun11 -eq 'Yes') { 'This PC can run Windows 11. Best option: move to Windows 11 for free.' } else { 'This PC can probably run Windows 11. Best option: move to Windows 11 for free.' })
            $steps += 'Back up your files first (OneDrive or an external drive).'
            $steps += 'Open Settings, then Update & Security, then Windows Update. If you see "Upgrade to Windows 11", select it. If not, use the Windows 11 Installation Assistant from Microsoft''s website.'
            $steps += 'If Windows 10 is activated, Windows 11 activates by itself: Home moves to Home, Pro moves to Pro. No new key needed.'
            if ($canRun11 -like 'Probably*') { $steps += "This tool can't confirm your CPU ($cpuName). Microsoft's PC Health Check app gives the final answer." }
        }
        elseif ($canRun11 -eq 'After a BIOS change') {
            $result = 'This PC can probably run Windows 11 after a BIOS setting change.'
            foreach ($b in $settingBlocks) { $steps += $b }
            if ($bootMode -eq 'Legacy') {
                $steps += 'Back up first. Convert the disk to GPT with Microsoft''s MBR2GPT tool (PowerShell as administrator: mbr2gpt /validate /allowFullOS, then mbr2gpt /convert /allowFullOS). Only then set Boot Mode to UEFI in the BIOS and turn CSM off.'
            }
            if ($tpm -eq 'Not found' -and -not $tpmVersion) {
                $steps += 'In the BIOS, turn on the TPM. It is often called Intel PTT, AMD fTPM, or Security Device Support.'
            }
            $steps += 'Run this tool again. When everything shows OK, you can move to Windows 11 for free.'
        }
        elseif ($canRun11 -eq 'No') {
            $result = "This PC can't officially run Windows 11. Stay on Windows 10 with ESU until $EsuEndDate, and plan your next PC before then."
            foreach ($b in $hardwareBlocks) { $steps += $b }
            foreach ($b in $settingBlocks) { $steps += $b }
        }
        else {
            $result = "Windows 11 support for this PC could not be confirmed. Microsoft's PC Health Check app gives the final answer."
        }

        # ESU advice for everyone on Windows 10 Home or Pro
        switch -Wildcard ($esu) {
            'Enrolled' {
                $steps += "You are enrolled in ESU, so security updates keep coming until $EsuEndDate. Nothing to do. Keep installing updates and keep the same Microsoft account."
            }
            'Not enrolled yet' {
                $steps += "You are not enrolled in ESU yet, so this PC gets no security updates. To enroll (open until $EsuEndDate): Settings, then Update & Security, then Windows Update, then Enroll now."
                $steps += 'Choose a free option (sync your settings with Windows Backup, or 1,000 Microsoft Rewards points), or pay once (30 US dollars, or the local price).'
            }
            'Not enrolled: sign in first' {
                $steps += 'To enroll in ESU, sign in to Windows with your Microsoft account (your main administrator account). Then open Windows Update and select Enroll now.'
            }
            'Not eligible' {
                $why = $(if ($esuDetail) { " Reason: $esuDetail." } else { '' })
                $steps += "Windows says this PC can't join the home ESU program.$why"
            }
            default {
                $steps += 'ESU status was not found. Open Settings, then Update & Security, then Windows Update. "Your PC is enrolled to get Extended Security Updates" means you are covered. "Enroll now" means you are not enrolled yet.'
                $steps += 'No Enroll now button? Install all updates, restart, and look again.'
            }
        }
    }

    if ($activated -eq 'No') {
        $steps += 'Windows is not activated. The free move to Windows 11 keeps your activation only if Windows 10 is activated. Open Settings, then Update & Security, then Activation, to see why.'
    }
    if ($null -ne $daysSinceUpdate -and $daysSinceUpdate -gt 60) {
        $steps += "The last update was installed $daysSinceUpdate days ago. Open Windows Update and select Check for updates."
    }
}

$obj = [pscustomobject]@{
    Windows             = $windowsText
    Activated           = $activated
    ESU                 = $esuText
    ESUEligibility      = $esuElig
    ESUEligibilityResult = $esuResult
    LastUpdate          = $lastUpdateText
    WindowsOwnCheck     = $appraiserText
    CPU                 = $cpuName
    CPUOnWindows11List  = $cpuVerdict
    RAM_GB              = $ramGB
    SystemDisk_GB       = $diskGB
    BootMode            = $bootMode
    SecureBoot          = $secureBoot
    TPM                 = $(if ($tpmVersion) { "$tpm (version $tpmVersion)" } else { $tpm })
    TpmReady            = $tpmReady
    CanRunWindows11     = $(if ($isWin11) { 'Already on Windows 11' } else { $canRun11 })
    RanAsAdministrator  = $isAdmin
    Result              = $result
    WhatToDo            = $steps
}

if ($AsObject) { return $obj }

# ---- Print -----------------------------------------------------------------

function Write-Line {
    param([string]$Label, [string]$Value, $Good)
    Write-Host ($Label.PadRight(22) + ': ') -NoNewline
    $color = 'White'
    if ($Good -eq $true) { $color = 'Green' } elseif ($Good -eq $false) { $color = 'Yellow' }
    Write-Host $Value -ForegroundColor $color
}

Write-Host ''
Write-Host 'Windows 10: stay or upgrade?' -ForegroundColor Cyan
Write-Host '----------------------------' -ForegroundColor Cyan
Write-Line 'Windows' $windowsText $(if ($isWin11) { $true } elseif ($isWin10 -and $displayVersion -eq '22H2') { $null } else { $false })
Write-Line 'Activated' $activated $(if ($activated -eq 'Yes') { $true } elseif ($activated -eq 'No') { $false } else { $null })
if (-not $isWin11) {
    Write-Line 'Security updates (ESU)' $esuText $(if ($esu -eq 'Enrolled') { $true } elseif ($esu -eq 'Unknown') { $null } else { $false })
}
Write-Line 'Last update installed' $lastUpdateText $(if ($null -eq $daysSinceUpdate) { $null } else { $daysSinceUpdate -le 60 })
if ($isWin10) {
    Write-Host ''
    Write-Host 'Windows 11 requirements' -ForegroundColor Cyan
    Write-Line "Windows' own check" $appraiserText $(if ($appraiserText -eq 'Ready') { $true } elseif ($appraiserText -like 'Not ready*') { $false } else { $null })
    Write-Line 'CPU' $cpuName $(if ($cpuVerdict -eq 'Yes' -and $cpuSpecOk) { $true } elseif ($cpuVerdict -eq 'No' -or ($cpu -and -not $cpuSpecOk)) { $false } else { $null })
    Write-Line 'RAM' $(if ($ramGB -gt 0) { "$ramGB GB" } else { 'Unknown' }) $ramOk
    Write-Line 'System disk' $(if ($diskGB -gt 0) { "$diskGB GB" } else { 'Unknown' }) $diskOk
    Write-Line 'Boot mode' $bootMode $(if ($bootMode -eq 'UEFI') { $true } elseif ($bootMode -eq 'Legacy') { $false } else { $null })
    Write-Line 'Secure Boot' $secureBoot $(if ($secureBoot -eq 'On') { $true } else { $null })
    Write-Line 'TPM' $obj.TPM $tpmOk
}
Write-Host ''
Write-Host 'Result' -ForegroundColor Cyan
Write-Host $result -ForegroundColor $(if ($canRun11 -eq 'Yes' -or $isWin11 -or $esu -eq 'Enrolled') { 'Green' } else { 'Yellow' })
if ($steps.Count -gt 0) {
    Write-Host ''
    Write-Host 'What to do' -ForegroundColor Cyan
    $n = 1
    foreach ($s in $steps) { Write-Host ("{0}. {1}" -f $n, $s); $n++ }
}
if (-not $isAdmin) {
    Write-Host ''
    Write-Host 'Tip: run PowerShell as administrator to also check the TPM in detail.' -ForegroundColor DarkGray
}
Write-Host ''
