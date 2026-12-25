
# ============================================================
# PowerRename Pro v4.0
# Advanced Bulk File Renaming Tool
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

$script:AppTitle = "PowerRename Pro v4.0"
$script:HistoryFile = Join-Path $PSScriptRoot "gui-rename-history.json"
$script:CurrentFolder = ""
$script:Files = @()

# -------------------- UI HELPERS --------------------

function New-Label($text, $x, $y, $w = 130) {
    $c = New-Object System.Windows.Forms.Label
    $c.Text = $text
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.Size = New-Object System.Drawing.Size($w, 24)
    $c.ForeColor = [System.Drawing.Color]::White
    $c.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    return $c
}

function New-Button($text, $x, $y, $w = 130, $h = 34) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Size = New-Object System.Drawing.Size($w, $h)
    $b.FlatStyle = "Flat"
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = [System.Drawing.Color]::FromArgb(45, 110, 190)
    $b.ForeColor = [System.Drawing.Color]::White
    $b.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $b.Cursor = "Hand"
    return $b
}

function New-Input($x, $y, $w = 180) {
    $t = New-Object System.Windows.Forms.TextBox
    $t.Location = New-Object System.Drawing.Point($x, $y)
    $t.Size = New-Object System.Drawing.Size($w, 25)
    $t.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    return $t
}

# -------------------- MAIN FORM --------------------

$form = New-Object System.Windows.Forms.Form
$form.Text = $script:AppTitle
$form.Size = New-Object System.Drawing.Size(1120, 760)
$form.StartPosition = "CenterScreen"
$form.BackColor = [System.Drawing.Color]::FromArgb(24, 27, 35)
$form.ForeColor = [System.Drawing.Color]::White
$form.MinimumSize = New-Object System.Drawing.Size(1000, 650)

$header = New-Object System.Windows.Forms.Label
$header.Text = "PowerRename Pro"
$header.Font = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
$header.ForeColor = [System.Drawing.Color]::FromArgb(80, 170, 255)
$header.Location = New-Object System.Drawing.Point(20, 12)
$header.Size = New-Object System.Drawing.Size(420, 42)
$form.Controls.Add($header)

$version = New-Label "VERSION 4.0  |  ADVANCED BULK RENAMER" 25 57 400
$version.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($version)

# Folder controls
$folderLabel = New-Label "Folder:" 22 100 65
$form.Controls.Add($folderLabel)

$folderBox = New-Input 85 97 690
$folderBox.ReadOnly = $true
$form.Controls.Add($folderBox)

$browseButton = New-Button "Browse Folder" 790 94 130
$form.Controls.Add($browseButton)

$refreshButton = New-Button "Refresh" 930 94 130
$form.Controls.Add($refreshButton)

# File filter
$form.Controls.Add((New-Label "File Type Filter:" 22 143 110))

$filterBox = New-Object System.Windows.Forms.ComboBox
$filterBox.Location = New-Object System.Drawing.Point(135, 140)
$filterBox.Size = New-Object System.Drawing.Size(190, 26)
$filterBox.DropDownStyle = "DropDownList"
[void]$filterBox.Items.AddRange(@(
    "All Files",
    "Images",
    "Documents",
    "Audio",
    "Video",
    "PDF",
    "JPG",
    "PNG",
    "Other"
))
$filterBox.SelectedIndex = 0
$form.Controls.Add($filterBox)

$selectAllButton = New-Button "Select All" 345 137 110 30
$form.Controls.Add($selectAllButton)

$selectNoneButton = New-Button "Select None" 465 137 110 30
$form.Controls.Add($selectNoneButton)

# File list
$list = New-Object System.Windows.Forms.ListView
$list.Location = New-Object System.Drawing.Point(22, 180)
$list.Size = New-Object System.Drawing.Size(1040, 260)
$list.View = "Details"
$list.FullRowSelect = $true
$list.GridLines = $true
$list.CheckBoxes = $true
$list.MultiSelect = $true
$list.BackColor = [System.Drawing.Color]::FromArgb(35, 39, 49)
$list.ForeColor = [System.Drawing.Color]::White
$list.Font = New-Object System.Drawing.Font("Segoe UI", 9)
[void]$list.Columns.Add("Current File Name", 350)
[void]$list.Columns.Add("Preview File Name", 350)
[void]$list.Columns.Add("Extension", 110)
[void]$list.Columns.Add("Size (KB)", 100)
$form.Controls.Add($list)

# Rename operation
$operationTitle = New-Label "RENAME OPERATIONS" 22 455 250
$operationTitle.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$operationTitle.ForeColor = [System.Drawing.Color]::FromArgb(80, 170, 255)
$form.Controls.Add($operationTitle)

$form.Controls.Add((New-Label "Operation:" 22 490 85))

$operationBox = New-Object System.Windows.Forms.ComboBox
$operationBox.Location = New-Object System.Drawing.Point(110, 487)
$operationBox.Size = New-Object System.Drawing.Size(210, 27)
$operationBox.DropDownStyle = "DropDownList"
[void]$operationBox.Items.AddRange(@(
    "Add Prefix",
    "Add Suffix",
    "Replace Text",
    "Sequential Numbering",
    "Uppercase Names",
    "Lowercase Names",
    "Remove Spaces",
    "Custom Naming"
    "Rename"
))
$operationBox.SelectedIndex = 0
$form.Controls.Add($operationBox)

$form.Controls.Add((New-Label "Text / Prefix:" 345 490 100))
$textBox = New-Input 445 487 190
$form.Controls.Add($textBox)

$form.Controls.Add((New-Label "Replace With:" 650 490 100))
$replaceBox = New-Input 750 487 180
$form.Controls.Add($replaceBox)

# Advanced settings
$advancedTitle = New-Label "ADVANCED SETTINGS" 22 535 250
$advancedTitle.Font = New-Object System.Drawing.Font("Segoe UI", 11, [System.Drawing.FontStyle]::Bold)
$advancedTitle.ForeColor = [System.Drawing.Color]::FromArgb(80, 170, 255)
$form.Controls.Add($advancedTitle)

$form.Controls.Add((New-Label "Start Number:" 22 570 105))
$startBox = New-Input 125 567 75
$startBox.Text = "1"
$form.Controls.Add($startBox)

$form.Controls.Add((New-Label "Zero Padding:" 220 570 100))
$paddingBox = New-Input 320 567 75
$paddingBox.Text = "3"
$form.Controls.Add($paddingBox)

$form.Controls.Add((New-Label "Custom Template:" 420 570 120))
$templateBox = New-Input 540 567 390
$templateBox.Text = "{name}_{n}"
$form.Controls.Add($templateBox)

$hint = New-Label "Custom placeholders: {name} = original name, {ext} = extension, {n} = number" 22 602 800
$hint.ForeColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($hint)

# Bottom buttons
$previewButton = New-Button "Update Preview" 22 640 145 38
$renameButton = New-Button "Rename Selected Files" 180 640 190 38
$undoButton = New-Button "Undo Last Rename" 385 640 160 38
$historyButton = New-Button "View History" 560 640 130 38
$clearButton = New-Button "Clear Inputs" 705 640 130 38

$form.Controls.AddRange(@(
    $previewButton, $renameButton, $undoButton,
    $historyButton, $clearButton
))

$status = New-Object System.Windows.Forms.Label
$status.Text = "Ready. Select a folder to begin."
$status.Location = New-Object System.Drawing.Point(22, 690)
$status.Size = New-Object System.Drawing.Size(1040, 25)
$status.ForeColor = [System.Drawing.Color]::LightGreen
$form.Controls.Add($status)

# -------------------- FILE FILTER --------------------

function Test-FileFilter($file) {
    $ext = $file.Extension.ToLower()

    switch ($filterBox.SelectedItem) {
        "Images"     { return $ext -in @(".jpg",".jpeg",".png",".gif",".bmp",".webp",".tiff") }
        "Documents"  { return $ext -in @(".pdf",".doc",".docx",".txt",".rtf",".xls",".xlsx",".ppt",".pptx") }
        "Audio"      { return $ext -in @(".mp3",".wav",".aac",".flac",".ogg",".m4a") }
        "Video"      { return $ext -in @(".mp4",".avi",".mkv",".mov",".wmv",".webm") }
        "PDF"        { return $ext -eq ".pdf" }
        "JPG"        { return $ext -in @(".jpg",".jpeg") }
        "PNG"        { return $ext -eq ".png" }
        "Other"      { return $ext -notin @(".jpg",".jpeg",".png",".gif",".bmp",".webp",".tiff",".pdf",".doc",".docx",".txt",".rtf",".xls",".xlsx",".ppt",".pptx",".mp3",".wav",".aac",".flac",".ogg",".m4a",".mp4",".avi",".mkv",".mov",".wmv",".webm") }
        default      { return $true }
    }
}

# -------------------- LOAD FILES --------------------

function Load-Files {
    if (-not $script:CurrentFolder -or -not (Test-Path -LiteralPath $script:CurrentFolder -PathType Container)) {
        return
    }

    $list.Items.Clear()
    $script:Files = @()

    try {
        $items = @(Get-ChildItem -LiteralPath $script:CurrentFolder -File -ErrorAction Stop |
            Where-Object { Test-FileFilter $_ } |
            Sort-Object Name)

        foreach ($file in $items) {
            $script:Files += $file

            $item = New-Object System.Windows.Forms.ListViewItem($file.Name)
            [void]$item.SubItems.Add($file.Name)
            [void]$item.SubItems.Add($file.Extension)
            [void]$item.SubItems.Add([math]::Round($file.Length / 1KB, 2).ToString())
            $item.Checked = $true
            $item.Tag = $file.FullName
            [void]$list.Items.Add($item)
        }

        $status.Text = "Loaded $($items.Count) files. All displayed files are selected."
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message, "Load Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

# -------------------- BUILD NEW NAME --------------------

function Get-NewFileName($file, $index) {
    $name = $file.BaseName
    $ext = $file.Extension
    $value = $textBox.Text
    $replacement = $replaceBox.Text

    $start = 1
    $padding = 3

    if (-not [int]::TryParse($startBox.Text, [ref]$start) -or $start -lt 0) {
        throw "Start Number must be a valid non-negative number."
    }

    if (-not [int]::TryParse($paddingBox.Text, [ref]$padding) -or $padding -lt 1 -or $padding -gt 12) {
        throw "Zero Padding must be between 1 and 12."
    }

    $number = ($start + $index).ToString("D$padding")

    switch ($operationBox.SelectedItem) {
        "Add Prefix" {
            $newName = $value + $name
        }
        "Add Suffix" {
            $newName = $name + $value
        }
        "Replace Text" {
            if ([string]::IsNullOrEmpty($value)) {
                throw "Enter the text you want to replace."
            }
            $newName = $name.Replace($value, $replacement)
        }
        "Sequential Numbering" {
            $newName = $name + "_" + $number
        }
        "Uppercase Names" {
            $newName = $name.ToUpperInvariant()
        }
        "Lowercase Names" {
            $newName = $name.ToLowerInvariant()
        }
        "Remove Spaces" {
            $newName = $name -replace '\s+', ''
        }
        "Custom Naming" {
            $template = $templateBox.Text
            if ([string]::IsNullOrWhiteSpace($template)) {
                throw "Enter a custom naming template."
            }

            $newName = $template.Replace("{name}", $name).
                Replace("{ext}", $ext.TrimStart(".")).
                Replace("{n}", $number)
        }
        default {
            throw "Select a rename operation."
        }
        "Rename" {
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Enter the new filename."
    }
    $newName = $value
}
    }

    if ([string]::IsNullOrWhiteSpace($newName)) {
        throw "A filename cannot be empty."
    }

    if ($newName -match '[<>:"/\\|?*]' -or $newName -match '[. ]$') {
        throw "Invalid filename: $newName"
    }

    if ($newName -in @(".", "..")) {
        throw "Invalid filename."
    }

    return $newName + $ext
}

# -------------------- PREVIEW --------------------

function Update-Preview {
    try {
        $selected = @($list.Items | Where-Object { $_.Checked })
        $index = 0

        foreach ($item in $list.Items) {
            if (-not $item.Checked) {
                $item.SubItems[1].Text = $item.Text
                continue
            }

            $file = Get-Item -LiteralPath $item.Tag -ErrorAction Stop
            $newName = Get-NewFileName $file $index
            $item.SubItems[1].Text = $newName
            $index++
        }

        $status.Text = "Preview updated. $($selected.Count) file(s) selected."
        $status.ForeColor = [System.Drawing.Color]::LightGreen
    }
    catch {
        $status.Text = "Preview error: $($_.Exception.Message)"
        $status.ForeColor = [System.Drawing.Color]::Orange
    }
}

# -------------------- HISTORY --------------------

function Get-History {
    if (-not (Test-Path -LiteralPath $script:HistoryFile)) {
        return @()
    }

    try {
        $data = Get-Content -LiteralPath $script:HistoryFile -Raw -ErrorAction Stop
        if ([string]::IsNullOrWhiteSpace($data)) { return @() }

        $parsed = ConvertFrom-Json -InputObject $data -ErrorAction Stop
        return @($parsed)
    }
    catch {
        throw "History file could not be read. $($_.Exception.Message)"
    }
}

function Save-History($entry) {
    $history = @(Get-History)
    $history += $entry
    ConvertTo-Json -InputObject @($history) -Depth 8 |
        Set-Content -LiteralPath $script:HistoryFile -Encoding UTF8
}

# -------------------- SAFE TRANSACTIONAL RENAME --------------------

function Invoke-RenameTransaction($pairs) {
    $staged = @()
    $completed = @()

    try {
        foreach ($pair in $pairs) {
            $directory = [System.IO.Path]::GetDirectoryName($pair.Old)
            $tempName = "__PowerRenamePro_" + [guid]::NewGuid().ToString("N") + ".tmp"
            $tempPath = Join-Path $directory $tempName

            Rename-Item -LiteralPath $pair.Old -NewName $tempName -ErrorAction Stop

            $staged += [pscustomobject]@{
                Old = $pair.Old
                New = $pair.New
                Temp = $tempPath
            }
        }

        foreach ($entry in $staged) {
            $destinationName = [System.IO.Path]::GetFileName($entry.New)

            Rename-Item -LiteralPath $entry.Temp -NewName $destinationName -ErrorAction Stop

            $completed += $entry
        }

        return
    }
    catch {
        $originalError = $_.Exception.Message

        # Move completed files back to temporary paths.
        foreach ($entry in $completed) {
            try {
                $tempName = [System.IO.Path]::GetFileName($entry.Temp)
                Rename-Item -LiteralPath $entry.New -NewName $tempName -ErrorAction Stop
            }
            catch {}
        }

        # Restore every staged file to its original name.
        foreach ($entry in $staged) {
            try {
                if (Test-Path -LiteralPath $entry.Temp) {
                    $oldName = [System.IO.Path]::GetFileName($entry.Old)
                    Rename-Item -LiteralPath $entry.Temp -NewName $oldName -ErrorAction Stop
                }
            }
            catch {}
        }

        throw "Rename failed: $originalError. Rollback was attempted."
    }
}

# -------------------- RENAME SELECTED FILES --------------------

function Invoke-GuiRename {
    $selectedItems = @($list.Items | Where-Object { $_.Checked })

    if ($selectedItems.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("Select at least one file first.") | Out-Null
        return
    }

    try {
        $pairs = @()
        $index = 0

        foreach ($item in $selectedItems) {
            $oldPath = [string]$item.Tag
            $file = Get-Item -LiteralPath $oldPath -ErrorAction Stop
            $newName = Get-NewFileName $file $index
            $newPath = Join-Path $script:CurrentFolder $newName

            $pairs += [pscustomobject]@{
                Old = $oldPath
                New = $newPath
            }

            $index++
        }

        # Check for duplicate destination names.
        $destinations = @($pairs | ForEach-Object { $_.New })
        $uniqueDestinations = @($destinations | Select-Object -Unique)

        if ($uniqueDestinations.Count -ne $destinations.Count) {
            throw "Two or more files would have the same destination name."
        }

        # Check existing files that are not part of this rename operation.
        $sourcePaths = @{}
        foreach ($pair in $pairs) {
            $sourcePaths[$pair.Old] = $true
        }

        foreach ($pair in $pairs) {
            if (Test-Path -LiteralPath $pair.New) {
                if (-not $sourcePaths.ContainsKey($pair.New)) {
                    throw "Destination already exists: $($pair.New)"
                }
            }
        }

        $confirm = [System.Windows.Forms.MessageBox]::Show(
            "Rename $($pairs.Count) selected file(s)?",
            "Confirm Rename",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )

        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            return
        }

        Invoke-RenameTransaction $pairs

        $historyEntry = [pscustomobject]@{
            Date = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            Operation = [string]$operationBox.SelectedItem
            Files = @(
                foreach ($pair in $pairs) {
                    [pscustomobject]@{
                        Old = $pair.Old
                        New = $pair.New
                    }
                }
            )
        }

        Save-History $historyEntry
        Load-Files

        [System.Windows.Forms.MessageBox]::Show(
            "Successfully renamed $($pairs.Count) file(s)!",
            "Success",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            "Rename Error",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

# -------------------- UNDO --------------------

function Undo-GuiRename {
    try {
        $history = @(Get-History)

        if ($history.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("No rename history found.") | Out-Null
            return
        }

        $last = $history[$history.Count - 1]
        $pairs = @()

        foreach ($entry in $last.Files) {
            if (-not (Test-Path -LiteralPath $entry.New -PathType Leaf)) {
                throw "Cannot undo. File not found: $($entry.New)"
            }

            if (Test-Path -LiteralPath $entry.Old) {
                throw "Cannot undo. Original filename already exists: $($entry.Old)"
            }

            $pairs += [pscustomobject]@{
                Old = [string]$entry.New
                New = [string]$entry.Old
            }
        }

        $confirm = [System.Windows.Forms.MessageBox]::Show(
            "Undo the last rename operation?",
            "Confirm Undo",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )

        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) {
            return
        }

        Invoke-RenameTransaction $pairs

        $history = @($history | Select-Object -SkipLast 1)

        if ($history.Count -eq 0) {
            Remove-Item -LiteralPath $script:HistoryFile -Force
        }
        else {
            ConvertTo-Json -InputObject @($history) -Depth 8 |
                Set-Content -LiteralPath $script:HistoryFile -Encoding UTF8
        }

        Load-Files
        [System.Windows.Forms.MessageBox]::Show("Undo completed successfully!") | Out-Null
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message, "Undo Error"
        ) | Out-Null
    }
}

# -------------------- HISTORY WINDOW --------------------

function Show-HistoryWindow {
    try {
        $history = @(Get-History)

        $window = New-Object System.Windows.Forms.Form
        $window.Text = "PowerRename Pro - Rename History"
        $window.Size = New-Object System.Drawing.Size(850, 500)
        $window.StartPosition = "CenterParent"
        $window.BackColor = [System.Drawing.Color]::FromArgb(24, 27, 35)

        $historyList = New-Object System.Windows.Forms.ListView
        $historyList.Location = New-Object System.Drawing.Point(15, 15)
        $historyList.Size = New-Object System.Drawing.Size(800, 420)
        $historyList.View = "Details"
        $historyList.FullRowSelect = $true
        $historyList.GridLines = $true
        $historyList.BackColor = [System.Drawing.Color]::FromArgb(35, 39, 49)
        $historyList.ForeColor = [System.Drawing.Color]::White

        [void]$historyList.Columns.Add("Date", 180)
        [void]$historyList.Columns.Add("Operation", 180)
        [void]$historyList.Columns.Add("Files Renamed", 120)
        [void]$historyList.Columns.Add("File Details", 300)

        foreach ($record in $history) {
            $details = @(
                $record.Files | ForEach-Object {
                    ([System.IO.Path]::GetFileName($_.Old)) + " -> " +
                    ([System.IO.Path]::GetFileName($_.New))
                }
            ) -join "; "

            $row = New-Object System.Windows.Forms.ListViewItem([string]$record.Date)
            [void]$row.SubItems.Add([string]$record.Operation)
            [void]$row.SubItems.Add([string]@($record.Files).Count)
            [void]$row.SubItems.Add($details)
            [void]$historyList.Items.Add($row)
        }

        $window.Controls.Add($historyList)
        [void]$window.ShowDialog($form)
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message, "History Error"
        ) | Out-Null
    }
}

# -------------------- BUTTON EVENTS --------------------

$browseButton.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Select a folder containing files to rename"

    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:CurrentFolder = $dialog.SelectedPath
        $folderBox.Text = $script:CurrentFolder
        Load-Files
    }
})

$refreshButton.Add_Click({
    Load-Files
})

$filterBox.Add_SelectedIndexChanged({
    Load-Files
})

$selectAllButton.Add_Click({
    foreach ($item in $list.Items) {
        $item.Checked = $true
    }
    Update-Preview
})

$selectNoneButton.Add_Click({
    foreach ($item in $list.Items) {
        $item.Checked = $false
        $item.SubItems[1].Text = $item.Text
    }
    $status.Text = "All files deselected."
})

$previewButton.Add_Click({
    Update-Preview
})

$renameButton.Add_Click({
    Invoke-GuiRename
})

$undoButton.Add_Click({
    Undo-GuiRename
})

$historyButton.Add_Click({
    Show-HistoryWindow
})

$clearButton.Add_Click({
    $textBox.Clear()
    $replaceBox.Clear()
    $templateBox.Text = "{name}_{n}"
    $startBox.Text = "1"
    $paddingBox.Text = "3"
    $operationBox.SelectedIndex = 0
    Update-Preview
})

# Update preview when operation settings change.
$operationBox.Add_SelectedIndexChanged({ Update-Preview })
$textBox.Add_TextChanged({ Update-Preview })
$replaceBox.Add_TextChanged({ Update-Preview })
$templateBox.Add_TextChanged({ Update-Preview })
$startBox.Add_TextChanged({ Update-Preview })
$paddingBox.Add_TextChanged({ Update-Preview })

# -------------------- START APPLICATION --------------------

[void]$form.ShowDialog()
