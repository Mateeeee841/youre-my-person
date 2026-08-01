@echo off
chcp 65001 >nul
title Publicar - You're my person
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publicar.ps1"
