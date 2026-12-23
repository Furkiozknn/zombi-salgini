# Ortak kilidi alir, Godot'u bu projede calistirir, cikti dosyalarini yazar, sureci kapatir, kilidi birakir.
# Kullanim: powershell -NoProfile -File araclar\calistir.ps1 -SureSn 60 -Arglar "--headless --script res://tests/test_cekirdek.gd"
param(
    [int]$SureSn = 60,
    [string]$Arglar = '',
    [int]$Kuyruk = 60
)
$proje = Split-Path $PSScriptRoot -Parent
$kilit = Join-Path (Split-Path $proje -Parent) '_ortak\kilit.ps1'
$cikti = Join-Path $proje 'araclar\son_cikti.txt'
$hata = Join-Path $proje 'araclar\son_hata.txt'
$godot = (Get-Command godot).Source

$al = & powershell -NoProfile -File $kilit al zombi-salgini
$al
if (-not ($al -match 'ALINDI')) { exit 2 }
try {
    $p = Start-Process -FilePath $godot -ArgumentList $Arglar -WorkingDirectory $proje -PassThru `
        -RedirectStandardOutput $cikti -RedirectStandardError $hata -WindowStyle Normal
    $null = $p.Handle
    if (-not $p.WaitForExit($SureSn * 1000)) {
        Stop-Process -Id $p.Id -Force -Confirm:$false
        "ZORLA KAPATILDI (sure asimi ${SureSn}sn)"
    } else {
        "CIKIS KODU $($p.ExitCode)"
    }
} finally {
    & powershell -NoProfile -File $kilit birak zombi-salgini
}
if (Test-Path $cikti) { '--- cikti'; Get-Content $cikti -Tail $Kuyruk }
if (Test-Path $hata) { $h = Get-Content $hata | Select-Object -Unique | Select-Object -First $Kuyruk; if ($h) { '--- hata'; $h } }
