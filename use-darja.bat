@echo off
cd /d "%~dp0local-stt"
echo Request access first: https://huggingface.co/himibraa/darija-stt-whisper-turbo
.venv\Scripts\hf.exe auth login
if errorlevel 1 goto end
set HF_HUB_DISABLE_XET=1
.venv\Scripts\hf.exe download himibraa/darija-stt-whisper-turbo
if errorlevel 1 goto end
echo himibraa/darija-stt-whisper-turbo> model.txt
echo Done. Restart the transcription server.
:end
pause
