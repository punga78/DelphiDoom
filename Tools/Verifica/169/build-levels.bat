@echo off
rem Builds RadixDiffLevels.dpr (Win32) into out%1\ ; usage: build-diff.bat [suffix]   then: out%1\RadixDiff.exe RADIX.DAT golden.txt [-v]
cd /d "%~dp0"
if not exist out%1 mkdir out%1
if not exist dcu%1 mkdir dcu%1
set R=..\..\..
set L=%R%\IdTech1\Radix;%R%\IdTech1\GameData;%R%\Framework\Formati\Wad;%R%\Framework\Formati\Wad\Dll;%R%\Framework\Formati\Wad\Fs;%R%\Framework\Formati\Wad\Pak;%R%\Framework\Formati\Wad\Source;%R%\Framework\Formati\Palette;%R%\Framework\Sistema\Video;%R%\Framework\Base\CommandLine;%R%\Framework\Base\Scanner;%R%\Framework\Base\Scanner\IdParser;%R%\Framework\Base\Scanner\Q3;%R%\Framework\Base\Logging;%R%\Framework\Matematica\MathCore;%R%\Framework\Matematica\MathCore\Float\Curve;%R%\Framework\Matematica\MathCore\Float\Lcp;%R%\Framework\Matematica\MathCore\Float\MatX;%R%\Framework\Matematica\MathCore\Float\Ode;%R%\Framework\Matematica\MathCore\Patch;%R%\Framework\Matematica\GameMath
"C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\dcc32.exe" -B -Q -Eout%1 -NUdcu%1 -U"%L%" -I"%L%" -NSSystem;Winapi RadixDiffLevels.dpr
