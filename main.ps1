
# ==========================================
# PowerRename Pro v2.0
# Advanced Bulk File Renaming Tool
# ==========================================

$Host.UI.RawUI.WindowTitle = "PowerRename Pro"

$HistoryFile = Join-Path $PSScriptRoot "rename-history.json"

function Show-Header {
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "          POWERRENAME PRO v2.0" -ForegroundColor Yellow
    Write-Host "       Advanced Bulk File Renamer" -ForegroundColor Gray
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""
}

function Get-Files {
    param([string]$Folder)

    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        Write-Host "ERROR: Folder not found!" -ForegroundColor Red
        return @()
    }

    return @(Get-ChildItem -LiteralPath $Folder -File)
}

function Get-NewName {
    param(
        [string]$Name,
        [string]$Mode,
        [string]$Value,
        [string]$Value2,
        [int]$Number
    )

    $base = [System.IO.Path]::GetFileNameWithoutExtension($Name)
    $ext = [System.IO.Path]::GetExtension($Name)

    switch ($Mode) {
        "Prefix" {
            return "$Value$Name"
        }
        "Suffix" {
            return "$base$Value$ext"
        }
        "Replace" {
            return $Name.Replace($Value, $Value2)
        }
        "Number" {
            return ("{0}{1}{2:D3}{3}" -f $Value, $base, $Number, $ext)
        }
        "Uppercase" {
            return $base.ToUpper() + $ext
        }
        "Lowercase" {
            return $base.ToLower() + $ext
        }
        "Spaces" {
            return $Name -replace '\s+', '_'
        }
    }

    return $Name
}

function Save-History {
    param([array]$History)

    $History | ConvertTo-Json -Depth 5 |
        Set-Content -LiteralPath $HistoryFile -Encoding UTF8
}

function Invoke-Rename {
    param(
        [array]$Files,
        [string]$Folder,
        [string]$Mode,
        [string]$Value,
        [string]$Value2
    )

    $plans = @()
    $number = 1

    foreach ($file in $Files) {
        $newName = Get-NewName `
            -Name $file.Name `
            -Mode $Mode `
            -Value $Value `
            -Value2 $Value2 `
            -Number $number

        $plans += [PSCustomObject]@{
            OldName = $file.Name
            NewName = $newName
        }

        $number++
    }

    Write-Host "`n========== PREVIEW ==========" -ForegroundColor Cyan

    foreach ($plan in $plans) {
        Write-Host "$($plan.OldName)  ->  $($plan.NewName)"
    }

    # Validate the entire batch before renaming
    $changed = @($plans | Where-Object { $_.OldName -cne $_.NewName })
    $duplicates = @($changed | Group-Object NewName | Where-Object Count -gt 1)

    if ($duplicates.Count -gt 0) {
        Write-Host "`nERROR: Duplicate destination names detected!" -ForegroundColor Red
        return
    }

    foreach ($plan in $changed) {
        $destination = Join-Path $Folder $plan.NewName

        if (Test-Path -LiteralPath $destination) {
            $isSource = @($Files | Where-Object {
                $_.Name -ceq $plan.NewName
            }).Count -gt 0

            if (-not $isSource) {
                Write-Host "`nERROR: Destination already exists: $($plan.NewName)" -ForegroundColor Red
                return
            }
        }

        if ([string]::IsNullOrWhiteSpace($plan.NewName) -or
            $plan.NewName -match '[<>:"/\\|?*]' -or
            $plan.NewName -match '[. ]$') {
            Write-Host "`nERROR: Invalid Windows filename: $($plan.NewName)" -ForegroundColor Red
            return
        }
    }

    $confirm = Read-Host "`nProceed with renaming? (Y/N)"

    if ($confirm -notmatch '^(Y|YES)$') {
        Write-Host "Cancelled." -ForegroundColor Yellow
        return
    }

    $history = @()
    $temporary = @()
    $completed = @()

    try {
        # Temporary names prevent conflicts when files exchange names
        foreach ($plan in $changed) {
            $source = Join-Path $Folder $plan.OldName
            $tempName = "__PowerRenameTemp_$([guid]::NewGuid().ToString('N'))"
            $tempPath = Join-Path $Folder $tempName

            Rename-Item -LiteralPath $source -NewName $tempName -ErrorAction Stop

            $temporary += [PSCustomObject]@{
                TempName = $tempName
                NewName = $plan.NewName
                OldName = $plan.OldName
            }
        }

        foreach ($item in $temporary) {
            $tempPath = Join-Path $Folder $item.TempName

            Rename-Item -LiteralPath $tempPath `
                -NewName $item.NewName -ErrorAction Stop

            $completed += [PSCustomObject]@{
                OldName = $item.OldName
                NewName = $item.NewName
            }

            Write-Host "SUCCESS: $($item.NewName)" -ForegroundColor Green
        }

        if ($completed.Count -gt 0) {
            if (Test-Path -LiteralPath $HistoryFile) {
                $oldHistory = @(Get-Content -LiteralPath $HistoryFile -Raw |
                    ConvertFrom-Json)
            }
            else {
                $oldHistory = @()
            }

            $oldHistory = @($oldHistory) + @(
                [PSCustomObject]@{
                    Date = (Get-Date).ToString("o")
                    Folder = $Folder
                    Changes = @($completed)
                }
            )

            Save-History -History $oldHistory
        }

        Write-Host "`nRENAMING COMPLETED!" -ForegroundColor Cyan
    }
    catch {
        Write-Host "`nERROR: $($_.Exception.Message)" -ForegroundColor Red

        # Roll back completed and temporary renames
        foreach ($item in @($completed)) {
            $current = Join-Path $Folder $item.NewName

            if (Test-Path -LiteralPath $current) {
                Rename-Item -LiteralPath $current -NewName $item.OldName -ErrorAction SilentlyContinue
            }
        }

        foreach ($item in @($temporary)) {
            $current = Join-Path $Folder $item.TempName

            if (Test-Path -LiteralPath $current) {
                Rename-Item -LiteralPath $current -NewName $item.OldName -ErrorAction SilentlyContinue
            }
        }
    }
}

function Undo-Rename {
    if (-not (Test-Path -LiteralPath $HistoryFile)) {
        Write-Host "No rename history found!" -ForegroundColor Red
        return
    }

    $history = @(Get-Content -LiteralPath $HistoryFile -Raw | ConvertFrom-Json)

    if ($history.Count -eq 0) {
        Write-Host "No rename history found!" -ForegroundColor Yellow
        return
    }

    $last = $history[-1]
    $folder = $last.Folder
    $changes = @($last.Changes)

    foreach ($item in $changes) {
        if (-not (Test-Path -LiteralPath (Join-Path $folder $item.NewName))) {
            Write-Host "Cannot undo: $($item.NewName) not found." -ForegroundColor Red
            return
        }

        if (Test-Path -LiteralPath (Join-Path $folder $item.OldName)) {
            Write-Host "Cannot undo: Original name already exists: $($item.OldName)" -ForegroundColor Red
            return
        }
    }

    $confirm = Read-Host "Undo last rename? (Y/N)"

    if ($confirm -notmatch '^(Y|YES)$') {
        return
    }

    $temporary = @()

    try {
        foreach ($item in $changes) {
            $tempName = "__PowerRenameUndo_$([guid]::NewGuid().ToString('N'))"

            Rename-Item -LiteralPath (Join-Path $folder $item.NewName) `
                -NewName $tempName -ErrorAction Stop

            $temporary += [PSCustomObject]@{
                TempName = $tempName
                OldName = $item.OldName
            }
        }

        foreach ($item in $temporary) {
            Rename-Item -LiteralPath (Join-Path $folder $item.TempName) `
                -NewName $item.OldName -ErrorAction Stop

            Write-Host "UNDO SUCCESS: $($item.OldName)" -ForegroundColor Green
        }

        $history = @($history | Select-Object -SkipLast 1)
        Save-History -History $history

        Write-Host "`nUNDO COMPLETED!" -ForegroundColor Cyan
    }
    catch {
        Write-Host "UNDO ERROR: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Main menu
while ($true) {
    Show-Header

    Write-Host "1. Add Prefix"
    Write-Host "2. Add Suffix"
    Write-Host "3. Replace Text"
    Write-Host "4. Sequential Numbering"
    Write-Host "5. Uppercase Names"
    Write-Host "6. Lowercase Names"
    Write-Host "7. Remove Spaces"
    Write-Host "8. Undo Last Rename"
    Write-Host "9. Exit"

    Write-Host ""

    $choice = Read-Host "Select option"

    if ($choice -eq "9") {
        break
    }

    if ($choice -eq "8") {
        Undo-Rename
        Read-Host "`nPress Enter to continue"
        continue
    }

    $modes = @{
        "1" = "Prefix"
        "2" = "Suffix"
        "3" = "Replace"
        "4" = "Number"
        "5" = "Uppercase"
        "6" = "Lowercase"
        "7" = "Spaces"
    }

    if (-not $modes.ContainsKey($choice)) {
        Write-Host "Invalid option!" -ForegroundColor Red
        Start-Sleep -Seconds 1
        continue
    }

    $folder = Read-Host "Enter folder path"
    $files = @(Get-Files -Folder $folder)

    if ($files.Count -eq 0) {
        Write-Host "No files found or invalid folder!" -ForegroundColor Yellow
        Read-Host "Press Enter to continue"
        continue
    }

    $mode = $modes[$choice]
    $value = ""
    $value2 = ""

    switch ($mode) {
        "Prefix" {
            $value = Read-Host "Enter prefix"
        }
        "Suffix" {
            $value = Read-Host "Enter suffix"
        }
        "Replace" {
            $value = Read-Host "Text to find"
            $value2 = Read-Host "Replace with"
        }
        "Number" {
            $value = Read-Host "Enter prefix for numbering (optional)"
        }
    }

    Invoke-Rename -Files $files -Folder $folder `
        -Mode $mode -Value $value -Value2 $value2

    Read-Host "`nPress Enter to continue"
}
