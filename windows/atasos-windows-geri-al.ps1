# atasOS: Windows'tan USB'siz kurulum hazırlığını geri alır.
# "atasOS Kurulum" açılış girdisini ve EFI bölümündeki \EFI\atasos-kurulum klasörünü siler.
# Windows'un kendi girdisine ve (kurulduysa) atasOS'un kendi EFI\atasOS klasörüne DOKUNMAZ.
# ATASOS bölümünü siz silersiniz: Disk Yönetimi > ATASOS > Birimi Sil, sonra C: > Birimi Genişlet.
#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$Aciklama = 'atasOS Kurulum'
function Dur([string]$m) { Write-Host "HATA: $m" -ForegroundColor Red; Read-Host 'Kapatmak için Enter'; exit 1 }

$Gler = @()
foreach ($Blok in (((bcdedit /enum firmware) -join "`n") -split "`n\s*`n")) {
    if ($Blok -match [regex]::Escape($Aciklama) -and $Blok -match '\{[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\}') { $Gler += $Matches[0] }
}
Write-Host "Silinecek açılış girdileri: $(if ($Gler.Count) { $Gler -join ', ' } else { 'yok' })"
Write-Host 'Silinecek klasör: EFI bölümünde \EFI\atasos-kurulum'
$c = Read-Host 'Devam edilsin mi? [evet yazıp Enter]'
if ($c.Trim().ToLower() -ne 'evet') { Write-Host 'İptal edildi.'; exit 0 }

foreach ($G in $Gler) {
    bcdedit /delete $G | Out-Null
    if ($LASTEXITCODE -ne 0) { Dur "bcdedit /delete $G başarısız." }
    Write-Host "  silindi: $G"
}
$Harf = [char[]](90..68) | Where-Object { -not (Test-Path "$($_):\") } | Select-Object -First 1
if (-not $Harf) { Dur 'EFI bölümü için boş sürücü harfi yok.' }
mountvol "$($Harf):" /s
if ($LASTEXITCODE -ne 0) { Dur 'EFI bölümü bağlanamadı.' }
try {
    $K = "$($Harf):\EFI\atasos-kurulum"
    if (Test-Path -LiteralPath $K) { Remove-Item -LiteralPath $K -Recurse -Force; Write-Host '  silindi: \EFI\atasos-kurulum' }
} finally { mountvol "$($Harf):" /d | Out-Null }
Write-Host 'Tamam. ATASOS bölümünü Disk Yönetimi''nden silebilirsiniz (Birimi Sil, sonra C: > Birimi Genişlet).' -ForegroundColor Green
Read-Host 'Kapatmak için Enter'
