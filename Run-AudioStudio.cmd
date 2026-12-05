@echo off
setlocal
cd /d "%~dp0backend"
where node >nul 2>&1 || (echo Install Node.js first. & exit /b 1)
where ffmpeg >nul 2>&1 || (echo Install FFmpeg and add it to PATH. & exit /b 1)
where ffprobe >nul 2>&1 || (echo Install FFprobe and add it to PATH. & exit /b 1)
where yt-dlp >nul 2>&1 || echo Optional: install yt-dlp for authorized YouTube imports.
node tools/audio_studio.mjs %*
exit /b %errorlevel%
