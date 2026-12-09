# Qwen4-35B-A3B-BE GGUF: one-line installer for Windows 10/11 (NVIDIA cards, 8 GB and up).
#   powershell -ExecutionPolicy Bypass -c "irm https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.ps1 | iex"
# Or double-click install.bat from the same repo.
# Reads your card's memory and PC RAM, downloads a tested llama.cpp CUDA build and the model (31.8 GB, resumable)
# into %USERPROFILE%\qwen4-be, writes start.ps1 with the measured setting for your card, adds a desktop shortcut and starts it.
# Options (set before running): $env:QWEN_MODE = "long" (longest measured context), $env:QWEN_DIR, $env:QWEN_MODEL (a GGUF you
# already have), $env:QWEN_PORT (default 8080), $env:QWEN_NO_START = "1".
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$LlamaTag = if ($env:LLAMA_TAG) { $env:LLAMA_TAG } else { "b13099" }   # the llama.cpp build these settings were tested with
$Repo = "BlackwellBoy/Qwen4-35B-A3B-BE-GGUF"
$File = "Qwen4-35B-A3B-BE-IQ4_XS.gguf"
$FileSize = 31783244032
$Dir  = if ($env:QWEN_DIR)  { $env:QWEN_DIR }  else { Join-Path $HOME "qwen4-be" }
$Mode = if ($env:QWEN_MODE) { $env:QWEN_MODE } else { "fast" }
$Port = if ($env:QWEN_PORT) { $env:QWEN_PORT } else { "8080" }

function Say($m) { Write-Host "==> $m" -ForegroundColor Magenta }
function Die($m) { Write-Host "Error: $m" -ForegroundColor Red; throw $m }

if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) { Die "nvidia-smi not found. Install the NVIDIA driver first (nvidia.com/drivers)." }
if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) { Die "curl.exe not found (it ships with Windows 10 1803 and newer)." }

# ---- detect hardware ----
$Vram = if ($env:QWEN_VRAM_MIB) { [int]$env:QWEN_VRAM_MIB } else { [int]((nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | Select-Object -First 1).Trim()) }
$Gpu  = (nvidia-smi --query-gpu=name --format=csv,noheader | Select-Object -First 1).Trim()
$Ram  = if ($env:QWEN_RAM_MIB) { [int]$env:QWEN_RAM_MIB } else { [int]((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1MB) }
$Cores = (Get-CimInstance Win32_Processor | Measure-Object -Property NumberOfCores -Sum).Sum
$Threads = [Math]::Max([Math]::Min(4, $Cores), [int]($Cores * 3 / 4))
Say "Found $Gpu with $Vram MiB, $Ram MiB of RAM, $Cores CPU cores"

if     ($Vram -ge 15000) { $Card = 16 }
elseif ($Vram -ge 11000) { $Card = 12 }
elseif ($Vram -ge 7500)  { $Card = 8 }
else { Die "this build needs a card with at least 8 GB." }
if ($Vram -ge 20000) { Say "Your card has more than 16 GB; using the measured 16 GB setting (safe, not tuned for your card)." }
if ($Ram -lt 14000) { Die "this build needs at least 16 GB of PC RAM." }
$BigRam = [int]($Ram -ge 28000)

# ---- pick the measured setting (see the tables on the model card) ----
switch ("${Mode}:${Card}:${BigRam}") {
  "fast:16:1" { $Ctx = 131072; $Off = "-cmoe --moe-cache-mib 7900"; $Note = "16 GB card, 32 GB RAM: ~73-76 tok/s, 128K context" }
  "fast:16:0" { $Ctx = 131072; $Off = "-ncmoe 21";                  $Note = "16 GB card, 16 GB RAM: ~54 tok/s, 128K context" }
  "fast:12:1" { $Ctx = 65536;  $Off = "-cmoe --moe-cache-mib 5700"; $Note = "12 GB card, 32 GB RAM: ~67 tok/s, 64K context" }
  "fast:12:0" { $Ctx = 65536;  $Off = "-ncmoe 26";                  $Note = "12 GB card, 16 GB RAM: ~50 tok/s, 64K context" }
  "fast:8:1"  { $Ctx = 32768;  $Off = "-cmoe --moe-cache-mib 2800"; $Note = "8 GB card, 32 GB RAM: ~47 tok/s, 32K context" }
  "long:16:1" { $Ctx = 262144; $Off = "-cmoe --moe-cache-mib 3900"; $Note = "16 GB card, 32 GB RAM: 256K context, ~53 tok/s" }
  "long:12:1" { $Ctx = 131072; $Off = "-cmoe --moe-cache-mib 3500"; $Note = "12 GB card, 32 GB RAM: 128K context, ~55 tok/s" }
  "long:8:1"  { $Ctx = 65536;  $Off = "-cmoe --moe-cache-mib 1500"; $Note = "8 GB card, 32 GB RAM: 64K context, ~35 tok/s" }
  default {
    if ($Card -eq 8) { Die "an 8 GB card needs 32 GB of PC RAM for this model." }
    if ($Mode -eq "long") { Die "the long-context settings need 32 GB of PC RAM. Run without QWEN_MODE=long." }
    Die "QWEN_MODE must be fast or long."
  }
}
Say "Setting: $Note"
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

# ---- llama.cpp (prebuilt CUDA build) ----
$LDir = Join-Path $Dir "llama-$LlamaTag"
if (-not (Test-Path (Join-Path $LDir "llama-server.exe"))) {
  Say "Downloading llama.cpp $LlamaTag (CUDA 12.4 build with its CUDA runtime, about 0.6 GB)"
  $U = "https://github.com/ggml-org/llama.cpp/releases/download/$LlamaTag"
  $z1 = Join-Path $Dir "llama.zip"; $z2 = Join-Path $Dir "cudart.zip"
  curl.exe -fL --retry 3 -o $z1 "$U/llama-$LlamaTag-bin-win-cuda-12.4-x64.zip"; if ($LASTEXITCODE) { Die "llama.cpp download failed" }
  curl.exe -fL --retry 3 -o $z2 "$U/cudart-llama-bin-win-cuda-12.4-x64.zip";   if ($LASTEXITCODE) { Die "CUDA runtime download failed" }
  if (Test-Path $LDir) { Remove-Item -Recurse -Force $LDir }
  Expand-Archive -Force $z1 $LDir; Expand-Archive -Force $z2 $LDir
  $srv = Get-ChildItem -Recurse -Path $LDir -Filter llama-server.exe | Select-Object -First 1
  if ($srv.DirectoryName -ne $LDir) { Get-ChildItem -Recurse -File $LDir | Move-Item -Force -Destination $LDir }
  Remove-Item $z1, $z2
}

# ---- model ----
$Model = if ($env:QWEN_MODEL) { $env:QWEN_MODEL } else { Join-Path $Dir $File }
if (-not (Test-Path $Model) -or (Test-Path "$Model.part")) {
  Say "Downloading the model (31.8 GB; if it stops, run the installer again and it resumes)"
  curl.exe -fL --retry 5 -C - -o "$Model.part" "https://huggingface.co/$Repo/resolve/main/$File"
  if (-not (Test-Path "$Model.part") -or (Get-Item "$Model.part").Length -ne $FileSize) { Die "download incomplete; run the installer again to resume." }
  Move-Item -Force "$Model.part" $Model
}

# ---- launcher + desktop shortcut ----
$Start = Join-Path $Dir "start.ps1"
@"
# $Note
`$url = "http://127.0.0.1:$Port"
Start-Process powershell -WindowStyle Hidden -ArgumentList '-NoProfile','-Command','while(1){try{if((Invoke-WebRequest -UseBasicParsing http://127.0.0.1:$Port/health).StatusCode -eq 200){break}}catch{}; Start-Sleep 2}; Start-Process http://127.0.0.1:$Port'
Write-Host "Loading the model; your browser opens at `$url when it's ready. Close this window to stop it." -ForegroundColor Magenta
& "$LDir\llama-server.exe" -m "$Model" --jinja -ngl 99 $Off -c $Ctx -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 2048 -t $Threads --host 127.0.0.1 --port $Port @args
"@ | Set-Content -Encoding UTF8 $Start
try {
  $lnk = Join-Path ([Environment]::GetFolderPath("Desktop")) "Qwen4 BE.lnk"
  $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
  $sc.TargetPath = "powershell.exe"
  $sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$Start`""
  $sc.WorkingDirectory = $Dir
  $sc.Save()
  Say "Desktop shortcut added: Qwen4 BE"
} catch { Say "Could not add a desktop shortcut; start it with: powershell -ExecutionPolicy Bypass -File `"$Start`"" }
Say "Installed. Chat in your browser at http://127.0.0.1:$Port  (OpenAI-compatible API at http://127.0.0.1:$Port/v1)"
Say "If your card also drives your monitors and it runs out of memory, lower --moe-cache-mib by 500-1000 (or raise -ncmoe by 1-2) in $Start."
if ($env:QWEN_NO_START -ne "1") { & powershell -NoProfile -ExecutionPolicy Bypass -File $Start }
