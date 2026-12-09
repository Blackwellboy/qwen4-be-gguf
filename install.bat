@echo off
rem Qwen4-35B-A3B-BE GGUF: double-click to install and start (Windows 10/11, NVIDIA card with 8 GB or more).
rem It downloads install.ps1 from the model page and runs it. To get the long-context setting, run: set QWEN_MODE=long ^&^& install.bat
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-GGUF/resolve/main/install.ps1 | iex"
pause
