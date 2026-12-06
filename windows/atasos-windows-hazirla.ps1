# atasOS: Windows'tan USB'siz kurulum hazırlığı (v42 ve sonrası).
# atasOS ISO'sunun içindeki 'windows' klasöründen, YÖNETİCİ olarak çalışır (atasos-windows-hazirla.cmd bunu yapar).
#
# Ne yapar (her adımdan önce denetler; bir şey tutmazsa hiçbir şeyi değiştirmeden durur):
#   1. UEFI, Secure Boot, BitLocker, RAM ve 'ATASOS' etiketli FAT32 bölümünü denetler (bölümü SİZ açarsınız: OKUBENI.txt).
#   2. ISO'daki live\ ve boot\ klasörlerini ATASOS bölümüne kopyalar, squashfs'in sha256'sını doğrular.
#   3. Windows'un EFI bölümüne YALNIZ \EFI\atasos-kurulum\atasos-kurulum.efi dosyasını ekler.
#   4. Açılış listesine "atasOS Kurulum" girdisini ekler (bcdedit /copy {bootmgr}); Windows'un kendi girdisi DEĞİŞMEZ.
#      Bir sonraki açılış BİR KERELİK bu girdiden olur; sonraki açılışlar yine Windows'tur.
# Geri almak: atasos-windows-geri-al.cmd (girdiyi ve EFI dosyasını siler; ATASOS bölümünü Disk Yönetimi'nden silersiniz).
#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$Kaynak = Split-Path -Parent $PSScriptRoot
$Aciklama = 'atasOS Kurulum'
$EfiYol = '\EFI\atasos-kurulum\atasos-kurulum.efi'

function Dur([string]$m) { Write-Host ""; Write-Host "HATA: $m" -ForegroundColor Red; Read-Host 'Kapatmak için Enter'; exit 1 }
function Sor([string]$m) {
    $c = Read-Host "$m  [evet yazıp Enter]"
    if ($c.Trim().ToLower() -ne 'evet') { Write-Host 'İptal edildi.'; Read-Host 'Kapatmak için Enter'; exit 0 }
}
function Uyar([string]$m) { Write-Host "UYARI: $m" -ForegroundColor Yellow }
function Guid([string]$metin) { if ($metin -match '\{[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\}') { return $Matches[0] } return $null }

Write-Host '=== atasOS: Windows''tan USB''siz kurulum hazırlığı ===' -ForegroundColor Cyan
Write-Host "Kaynak: $Kaynak"

# --- 0. ISO içeriği
$Isaret = Join-Path $Kaynak 'windows\atasos-kurulum.isaret'
foreach ($f in 'live\filesystem.squashfs', 'boot\vmlinuz', 'boot\initramfs.img', 'boot\grub\themes\atasos\theme.txt',
               'windows\atasos-kurulum.efi', 'windows\atasos-kurulum.isaret') {
    if (-not (Test-Path -LiteralPath (Join-Path $Kaynak $f))) {
        Dur "$f bulunamadı. Bu betiği atasOS ISO'sunun içinden çalıştırın (ISO'ya çift tıklayınca açılan sürücüdeki 'windows' klasörü)."
    }
}
$IsaretAlan = (Get-Content -LiteralPath $Isaret -Raw).Trim() -split '\s+'
if ($IsaretAlan.Count -ne 4 -or $IsaretAlan[0] -ne 'atasos-kurulum' -or $IsaretAlan[3] -notmatch '^[0-9a-f]{64}$') { Dur 'windows\atasos-kurulum.isaret beklenen biçimde değil.' }
$Surum = $IsaretAlan[1]; $SqBoy = [int64]$IsaretAlan[2]; $SqSha = $IsaretAlan[3]
if ((Get-Item -LiteralPath (Join-Path $Kaynak 'live\filesystem.squashfs')).Length -ne $SqBoy) { Dur 'ISO''daki squashfs boyutu işaret dosyasıyla tutmuyor (ISO bozuk inmiş olabilir).' }
Write-Host "atasOS $Surum, squashfs $([math]::Round($SqBoy/1MB)) MB"

# --- 1. denetimler
$Fw = (Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control').PEFirmwareType
if ($Fw -ne 2) { Dur 'Bu bilgisayar UEFI kipinde açılmıyor (eski BIOS / Legacy). Bu yol yalnızca UEFI ile çalışır.' }
$Sb = $null; try { $Sb = Confirm-SecureBootUEFI } catch { }
if ($Sb -eq $true) {
    Uyar 'Secure Boot AÇIK. Yeniden başlatmadan önce BIOS/UEFI ayarlarından Secure Boot''u kapatın (Disabled).'
    Uyar 'Açık kalırsa "atasOS Kurulum" açılmaz ve bilgisayar normal şekilde Windows''a döner (zarar vermez).'
}
$Bl = $null; try { $Bl = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop } catch { }
if ($Bl -and "$($Bl.ProtectionStatus)" -eq 'On') {
    Uyar "$env:SystemDrive BitLocker ile şifreli. Secure Boot'u kapatınca Windows açılışta KURTARMA ANAHTARI isteyebilir."
    Write-Host '  Anahtarı şimdi kaydedin: https://account.microsoft.com/devicekey  ya da:  manage-bde -protectors -get C:'
    Sor 'BitLocker kurtarma anahtarını kaydettiniz mi?'
}
$Ram = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
if ($Ram -lt ($SqBoy + 3GB)) { Dur "RAM yetmiyor: $([math]::Round($Ram/1GB,1)) GB var, en az $([math]::Ceiling(($SqBoy + 3GB)/1GB)) GB gerekir (sistem RAM'e kopyalanır)." }

$Vol = @(Get-Volume | Where-Object { $_.FileSystemLabel -eq 'ATASOS' })
if ($Vol.Count -eq 0) { Dur 'ATASOS etiketli bölüm yok. Önce Disk Yönetimi ile 4 GB FAT32 bir ATASOS bölümü açın (OKUBENI.txt, 1. adım).' }
if ($Vol.Count -gt 1) { Dur 'Birden fazla ATASOS etiketli bölüm var; yalnız biri kalsın.' }
$Vol = $Vol[0]
if ($Vol.FileSystem -ne 'FAT32') { Dur "ATASOS bölümü FAT32 değil ($($Vol.FileSystem)). Bölümü FAT32 olarak biçimlendirin." }
if (-not $Vol.DriveLetter) { Dur 'ATASOS bölümünün sürücü harfi yok. Disk Yönetimi''nde bölüme sağ tık > Sürücü Harfini Değiştir > Ekle.' }
if ($Vol.Size -lt ($SqBoy + 200MB)) { Dur "ATASOS bölümü küçük ($([math]::Round($Vol.Size/1GB,1)) GB); en az 4 GB olmalı." }
$Hedef = "$($Vol.DriveLetter):\"
if ("$($Vol.DriveLetter):" -eq $env:SystemDrive) { Dur 'ATASOS bölümü Windows sürücüsü olamaz.' }
$Izinli = @('live', 'boot', 'atasos-kurulum.isaret', 'System Volume Information')
$Yabanci = @(Get-ChildItem -LiteralPath $Hedef -Force | Where-Object { $Izinli -notcontains $_.Name })
if ($Yabanci.Count -gt 0) { Dur "ATASOS bölümünde başka dosyalar var ($(($Yabanci | Select-Object -First 5 | ForEach-Object Name) -join ', ')). Bu bölüm yalnız atasOS kurulumu için olmalı." }

$Bolum = Get-Partition -DriveLetter $Vol.DriveLetter
$Disk = Get-Disk -Number $Bolum.DiskNumber
$Bos = [int64]$Disk.LargestFreeExtent
Write-Host "ATASOS: $Hedef (disk $($Disk.Number): $($Disk.FriendlyName), $([math]::Round($Disk.Size/1GB)) GB, $($Disk.PartitionStyle))"
Write-Host "Bu diskteki en büyük ayrılmamış alan: $([math]::Round($Bos/1GB,1)) GB"
if ($Bos -lt 20GB) {
    Uyar 'atasOS için en az 13 GB, önerilen 30 GB ayrılmamış alan gerekir. Disk Yönetimi''nde C:''yi küçültüp alanı AYRILMAMIŞ bırakın.'
    Sor 'Yine de devam edilsin mi?'
}

Write-Host ''
Write-Host 'Yapılacaklar:' -ForegroundColor Cyan
Write-Host "  - $Hedef (ATASOS) bölümüne atasOS dosyaları kopyalanacak (~$([math]::Round($SqBoy/1GB,1)) GB)"
Write-Host "  - EFI bölümüne yalnız $EfiYol eklenecek"
Write-Host "  - Açılış listesine '$Aciklama' eklenecek; bir sonraki açılış BİR KERELİK oradan olacak"
Write-Host '  Windows dosyalarına ve Windows''un açılış girdisine dokunulmaz.'
Sor 'Devam edilsin mi?'

# --- 2. dosyalar (eski işaret ÖNCE silinir: yarım kalan kopya asla geçerli sayılmaz)
Remove-Item -LiteralPath (Join-Path $Hedef 'atasos-kurulum.isaret') -Force -ErrorAction SilentlyContinue
foreach ($k in 'live', 'boot') {
    Write-Host "Kopyalanıyor: $k ..."
    robocopy (Join-Path $Kaynak $k) (Join-Path $Hedef $k) /MIR /R:2 /W:2 /NJH /NJS /NDL /NFL /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { Dur "Kopyalama başarısız ($k, robocopy kodu $LASTEXITCODE)." }
}
Write-Host 'sha256 doğrulanıyor (1-2 dk) ...'
$H = (Get-FileHash -LiteralPath (Join-Path $Hedef 'live\filesystem.squashfs') -Algorithm SHA256).Hash.ToLower()
if ($H -ne $SqSha) { Dur 'Kopyalanan dosyanın sha256''sı tutmuyor. Betiği yeniden çalıştırın.' }
Copy-Item -LiteralPath $Isaret -Destination (Join-Path $Hedef 'atasos-kurulum.isaret') -Force
Write-Host '  dosyalar tamam' -ForegroundColor Green

# --- 3. EFI dosyası
$Harf = [char[]](90..68) | Where-Object { -not (Test-Path "$($_):\") } | Select-Object -First 1
if (-not $Harf) { Dur 'EFI bölümü için boş sürücü harfi yok.' }
mountvol "$($Harf):" /s
if ($LASTEXITCODE -ne 0) { Dur 'EFI bölümü bağlanamadı (mountvol /s).' }
try {
    $Klasor = "$($Harf):\EFI\atasos-kurulum"
    New-Item -ItemType Directory -Force -Path $Klasor | Out-Null
    Copy-Item -LiteralPath (Join-Path $Kaynak 'windows\atasos-kurulum.efi') -Destination $Klasor -Force
    if (-not (Test-Path "$($Harf):$EfiYol")) { throw 'EFI dosyası yazılamadı' }
} catch { mountvol "$($Harf):" /d | Out-Null; Dur "EFI bölümüne yazılamadı: $_" }
mountvol "$($Harf):" /d | Out-Null
Write-Host "  EFI: $EfiYol" -ForegroundColor Green

# --- 4. açılış girdisi (varsa yeniden kullanılır)
$G = $null
foreach ($Blok in (((bcdedit /enum firmware) -join "`n") -split "`n\s*`n")) {
    if ($Blok -match [regex]::Escape($Aciklama)) { $G = Guid $Blok }
}
if (-not $G) {
    $Cikti = (bcdedit /copy '{bootmgr}' /d $Aciklama) -join ' '
    if ($LASTEXITCODE -ne 0) { Dur "bcdedit /copy başarısız: $Cikti" }
    $G = Guid $Cikti
    if (-not $G) { Dur "Yeni girdinin kimliği okunamadı: $Cikti" }
}
bcdedit /set $G path $EfiYol | Out-Null;                          if ($LASTEXITCODE -ne 0) { Dur 'bcdedit /set path başarısız.' }
bcdedit /set '{fwbootmgr}' displayorder $G /addlast | Out-Null;   if ($LASTEXITCODE -ne 0) { Dur 'bcdedit displayorder başarısız.' }
bcdedit /set '{fwbootmgr}' bootsequence $G | Out-Null;            if ($LASTEXITCODE -ne 0) { Dur 'bcdedit bootsequence başarısız.' }
Write-Host "  açılış girdisi: $Aciklama $G (bir sonraki açılış bir kereliğine)" -ForegroundColor Green

Write-Host ''
Write-Host '=== HAZIR ===' -ForegroundColor Green
Write-Host '1. Secure Boot kapalı değilse: BIOS/UEFI ayarlarından kapatın.'
Write-Host '2. Bilgisayarı YENİDEN BAŞLATIN (Kapat değil). Açılış bir kereliğine "atasOS Kurulum"dan olur.'
Write-Host '   (Gelmezse açılış menüsünden -genellikle F12- "atasOS Kurulum"u seçin.)'
Write-Host '3. Sistem RAM''e kopyalanır (1-2 dk), canlı masaüstü açılır. Masaüstündeki "atasOS Kur":'
Write-Host '   Disk Bölümleme > "Bölüm değiştir" > Windows diskindeki BOŞ ALAN''a tıklayın.'
Write-Host '   Windows (C:), ATASOS ve EFI bölümlerini SEÇMEYİN. Son onayda yalnız boş alanın kullanıldığını görün.'
Write-Host '4. Kurulumdan sonra açılışta atasOS menüsü gelir; Windows da o menüdedir.'
Write-Host '   ATASOS bölümünü sonra Disk Yönetimi''nden silebilirsiniz; "atasOS Kurulum" girdisi için: atasos-windows-geri-al.cmd'
Read-Host 'Kapatmak için Enter'
