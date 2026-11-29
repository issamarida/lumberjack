@echo off
rem Lumber Journey: double-click to play (Windows 10 and 11).
rem
rem The first time, it downloads the Godot engine the game is made with
rem (Godot 4.7.2, about 86 MB, checked against Godot's published checksum)
rem and gets the game ready, which takes a minute or two. After that it
rem starts in seconds, and fetches the newest version of the game first.
rem See tools\windows\play.ps1 for what it does, step by step.
title Lumber Journey
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\windows\play.ps1" %*
if errorlevel 1 pause
