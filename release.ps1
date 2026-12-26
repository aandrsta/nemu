function Invoke-PreflightCheck {
    Write-Host ""
    Write-Host "[Pre-flight] Menjalankan flutter analyze..." -ForegroundColor Cyan
    flutter analyze --fatal-infos --fatal-warnings
    if ($LASTEXITCODE -ne 0) {
        Write-Host "GAGAL: flutter analyze menemukan masalah. Perbaiki dulu sebelum push/release." -ForegroundColor Red
        exit 1
    }

    Write-Host "[Pre-flight] Menjalankan flutter test..." -ForegroundColor Cyan
    flutter test
    if ($LASTEXITCODE -ne 0) {
        Write-Host "GAGAL: ada unit/widget test yang gagal. Perbaiki dulu sebelum push/release." -ForegroundColor Red
        exit 1
    }

    Write-Host "[Pre-flight] Analyze & semua test LULUS!" -ForegroundColor Green
    Write-Host ""
}

function Invoke-OptionalCommit {
    $commitMsg = Read-Host "Masukkan pesan commit (tekan enter jika sudah commit)"
    if ($commitMsg -ne "") {
        git add .
        git commit -m "$commitMsg"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: git commit gagal atau tidak ada perubahan untuk di-commit." -ForegroundColor Red
            exit 1
        }
    }
}

Write-Host "=== NEMU RELEASE & CI/CD LAUNCHER ===" -ForegroundColor Cyan
Write-Host "[1] Verify Local + Push & Run CI (Analyze + Test)"
Write-Host "[2] Verify Local + Build Release APK Lokal (ke folder releases/)"
Write-Host "[3] Verify Local + Bump Version, Tag & Push Release (GitHub Releases)"

$pilihan = Read-Host "Pilih aksi (1/2/3)"

switch ($pilihan) {
    "1" {
        Invoke-PreflightCheck
        Write-Host "Mengecek perubahan dan mengirim ke GitHub..." -ForegroundColor Yellow
        Invoke-OptionalCommit

        git push
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: git push gagal." -ForegroundColor Red
            exit 1
        }

        Write-Host "Selesai! Cek tab Actions di GitHub untuk melihat hasil CI." -ForegroundColor Green
    }
    "2" {
        Write-Host "=== BUILD RELEASE APK LOKAL ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        if (-not (Test-Path "android\key.properties")) {
            Write-Host "PERINGATAN: android\key.properties tidak ditemukan. APK release tidak akan ter-sign." -ForegroundColor Yellow
        }

        $pubspec = Get-Content "pubspec.yaml" -Raw
        if ($pubspec -match 'version:\s*(\d+\.\d+\.\d+)\+\d+') {
            $ver = $Matches[1]
        }
        else {
            Write-Host "Format versi tidak ditemukan di pubspec.yaml!" -ForegroundColor Red
            exit 1
        }

        Write-Host "Membangun APK release arm64 untuk versi $ver..." -ForegroundColor Yellow
        flutter build apk --release --target-platform android-arm64
        if ($LASTEXITCODE -ne 0) {
            Write-Host "GAGAL: flutter build apk gagal." -ForegroundColor Red
            exit 1
        }

        if (-not (Test-Path "releases")) {
            New-Item -ItemType Directory -Path "releases" | Out-Null
        }

        $outApk = "releases\Nemu-$ver-arm64-release.apk"
        Copy-Item "build\app\outputs\flutter-apk\app-release.apk" $outApk -Force
        Write-Host "Selesai! APK tersimpan di $outApk" -ForegroundColor Green
    }
    "3" {
        Write-Host "=== PERSIAPAN RELEASE BARU ===" -ForegroundColor Cyan
        Invoke-PreflightCheck

        $pubspec = Get-Content "pubspec.yaml" -Raw
        if ($pubspec -match 'version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)') {
            $major = [int]$Matches[1]
            $minor = [int]$Matches[2]
            $patch = [int]$Matches[3]
            $build = [int]$Matches[4] + 1

            Write-Host "Versi saat ini: $major.$minor.$patch+$($Matches[4])"
            $type = (Read-Host "Pilih kenaikan versi (major / minor / patch)").Trim().ToLower()

            if ($type -eq "major") { $major++; $minor = 0; $patch = 0 }
            elseif ($type -eq "minor") { $minor++; $patch = 0 }
            else { $patch++ }

            $newVer = "$major.$minor.$patch"
            $vers = "$newVer+$build"

            $existingTag = git tag -l "v$newVer"
            if (-not [string]::IsNullOrWhiteSpace($existingTag)) {
                Write-Host "GAGAL: Tag v$newVer sudah ada di repo! Pilih kenaikan versi lain atau cek git tag." -ForegroundColor Red
                exit 1
            }

            Write-Host "Versi baru akan menjadi: $vers (tag v$newVer)" -ForegroundColor Yellow

            $newPubspec = $pubspec -replace 'version:\s*\d+\.\d+\.\d+\+\d+', "version: $vers"
            Set-Content "pubspec.yaml" $newPubspec -NoNewline

            git add .
            git commit -m "chore: release ver v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git commit release gagal." -ForegroundColor Red
                exit 1
            }

            git tag -a "v$newVer" -m "Release v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git tag v$newVer gagal dibuat." -ForegroundColor Red
                exit 1
            }

            git push origin HEAD
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push commit gagal." -ForegroundColor Red
                exit 1
            }

            git push origin "v$newVer"
            if ($LASTEXITCODE -ne 0) {
                Write-Host "GAGAL: git push tag v$newVer gagal." -ForegroundColor Red
                exit 1
            }

            Write-Host "Tag v$newVer terkirim! Cek tab Actions di GitHub untuk memantau build release." -ForegroundColor Green
        }
        else {
            Write-Host "Format versi tidak ditemukan di pubspec.yaml!" -ForegroundColor Red
            exit 1
        }
    }
    default {
        Write-Host "Pilihan tidak valid." -ForegroundColor Red
    }
}
