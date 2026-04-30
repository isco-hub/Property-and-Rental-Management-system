@echo off
echo Converting NyumbaHub Software Design Document to Word format...

REM Check if pandoc is installed
pandoc --version >nul 2>&1
if %errorlevel% neq 0 (
    echo Pandoc is not installed. Please install Pandoc first:
    echo https://pandoc.org/installing.html
    pause
    exit /b 1
)

REM Convert Markdown to Word
pandoc "Software_Design_Document.md" -o "NyumbaHub_Software_Design_Document.docx" --reference-doc=template.docx

if %errorlevel% equ 0 (
    echo Conversion successful! 
    echo Output file: NyumbaHub_Software_Design_Document.docx
) else (
    echo Conversion failed. Please check the input file.
)

pause