# Распаковка оригинальных архивов ассетов (assets/external/original_packs/*.zip)
# в assets/external/unpacked/<имя архива>/ — оттуда читает tools/art/adapt_assets.js.
# Запуск из корня проекта:  powershell -File tools/art/unpack_packs.ps1
$src = "assets/external/original_packs"
$dst = "assets/external/unpacked"
New-Item -ItemType Directory -Force $dst | Out-Null
foreach ($z in Get-ChildItem "$src/*.zip") {
    $out = Join-Path $dst $z.BaseName
    if (Test-Path $out) { continue }
    Expand-Archive -Path $z.FullName -DestinationPath $out
    Get-ChildItem $out -Recurse -Force -Include "__MACOSX", ".DS_Store" | Remove-Item -Recurse -Force -Confirm:$false
    # в трёх архивах корневая папка называется с пробелами — приводим к "files", как ждёт adapt_assets.js
    if ($z.BaseName -in @("gothicvania_patreon_collection", "gothicvania_swamp_files", "gothicvania_church_files")) {
        $top = Get-ChildItem $out -Directory | Select-Object -First 1
        if ($top -and $top.Name -ne "files") { Rename-Item $top.FullName "files" }
    }
}
# Godot не должен импортировать оригиналы
if (-not (Test-Path "assets/external/.gdignore")) { New-Item -ItemType File "assets/external/.gdignore" | Out-Null }
