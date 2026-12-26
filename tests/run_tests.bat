@echo off
cd /d "%~dp0"
(for %%f in (good bad err1 err2 err3 err4 err5 err6) do (
    echo ===== %%f.cl
    ..\parser.exe %%f.cl
)) > actual.txt
fc actual.txt expected.txt
