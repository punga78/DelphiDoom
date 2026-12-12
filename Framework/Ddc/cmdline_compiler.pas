{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - command line of the script compiler                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit cmdline_compiler;

interface

//==============================================================================
//
// CmdLineCompiler
//
//==============================================================================
procedure CmdLineCompiler;

implementation

uses
  Windows,
  SysUtils,
  Classes,
  ddc_base;

const
  APPNAME = 'ddc';

//==============================================================================
//
// CheckParam
//
//==============================================================================
function CheckParam(const AParameter: string): Integer;
var
  LIndex: integer;
  LUpper: string;
begin
  Result := 0;
  LUpper := UpperCase(AParameter);
  for LIndex := 1 to ParamCount do
    if UpperCase(ParamStr(LIndex)) = LUpper then
    begin
      Result := LIndex;
      Exit;
    end;
end;

var
  forcewait: boolean = False;

//==============================================================================
//
// ShowHelp
//
//==============================================================================
procedure ShowHelp;
begin
  Writeln;
  Writeln('Usage:');
  Writeln('  ' + APPNAME + '.exe -input scriptname.ddscript [-output scriptname.ddout]/[-nooutput] ');
  Writeln('Parameters:');
  Writeln('  scriptname.ddscript  : The input script filename');
  Writeln('  scriptname.ddout     : The output compiled code filename');
  Writeln('Additional parameters:');
  Writeln('  [-game]              : [DOOM/HERETIC/HEXEN/STRIFE/RADIX/MARS]');
  Writeln('  [-doom]              : Uses DOOM compiler (default)');
  Writeln('  [-heretic]           : Uses HERETIC compiler');
  Writeln('  [-hexen]             : Uses HEXEN compiler');
  Writeln('  [-strife]            : Uses STRIFE compiler');
  Writeln('  [-radix]             : Uses RADIX compiler');
  Writeln('  [-mars]              : Uses Mars3D compiler');
  Writeln('  [-nooutput]          : do not generate output file');
  Writeln('  [-wait]              : wait for key when done');
  forcewait := True;
end;

//==============================================================================
//
// PressAnyKeyToContinue
//
//==============================================================================
procedure PressAnyKeyToContinue;
var
  LKey: byte;
begin
  while True do
    for LKey := 0 to 255 do
    begin
      GetAsyncKeyState(LKey);
      if GetAsyncKeyState(LKey) <> 0 then
        Exit;
    end;
end;

//==============================================================================
//
// CmdLineCompilerMain
//
//==============================================================================
procedure CmdLineCompilerMain;
var
  LVersion: string;
  LInputName: string;
  LOutputName: string;
  LPosition: integer;
  LGame: string;
  LCode: string;
  LPCode: string;
  LMessages: string;
  LSource: TStringList;
  LCompiled: boolean;
  LOutput: TFileStream;
begin
  Str(DDCVERSION / 100:1:2, LVersion);
  Writeln('DelphiDoom command line script Compiler (' + APPNAME + ') - Version ' + LVersion);

  if ParamCount < 1 then
  begin
    ShowHelp;
    Exit;
  end;

  LInputName := '';
  LPosition := CheckParam('-input');
  if (LPosition > 0) and (LPosition < ParamCount) then
    LInputName := ParamStr(LPosition + 1)
  else if ParamCount = 1 then
  begin
    if FileExists(ParamStr(1)) then
      LInputName := ParamStr(1);
  end;

  if LInputName = '' then
  begin
    ShowHelp;
    Exit;
  end;

  LGame := 'doom';
  LPosition := CheckParam('-game');
  if (LPosition > 0) and (LPosition < ParamCount) then
  begin
    LGame := LowerCase(ParamStr(LPosition + 1));
    if (LGame <> 'doom') then
      if (LGame <> 'heretic') then
        if (LGame <> 'hexen') then
          if (LGame <> 'strife') then
            if (LGame <> 'radix') then
              if (LGame <> 'mars') then
                if (LGame <> 'mars3d') then
                  Writeln('WARNING: Unknown game "' + LGame + '"');
  end;

  LPosition := CheckParam('-doom');
  if LPosition > 0 then
    LGame := 'doom';

  LPosition := CheckParam('-heretic');
  if LPosition > 0 then
    LGame := 'heretic';

  LPosition := CheckParam('-hexen');
  if LPosition > 0 then
    LGame := 'hexen';

  LPosition := CheckParam('-strife');
  if LPosition > 0 then
    LGame := 'strife';

  LPosition := CheckParam('-radix');
  if LPosition > 0 then
    LGame := 'radix';

  LPosition := CheckParam('-mars');
  if LPosition > 0 then
    LGame := 'mars';

  LPosition := CheckParam('-mars3d');
  if LPosition > 0 then
    LGame := 'mars';

  LCode := '';
  try
    LSource := TStringList.Create;
    try
      LSource.LoadFromFile(LInputName);
      LCode := LSource.Text;
    finally
      LSource.Free;
    end;
  except
    Writeln('ERROR: Can not load "' + LInputName + '".');
    Exit;
  end;

  LPCode := '';
  LMessages := '';
  LCompiled := dll_compile(LGame, LCode, LPCode, LMessages);
  Writeln(LMessages);

  if LCompiled then
  begin
    LOutputName := ChangeFileExt(LInputName, '.ddout');
    if UpperCase(LOutputName) = UpperCase(LInputName) then
    begin
      Writeln('ERROR: Input and output files can not be the same.');
      Exit;
    end;

    LPosition := CheckParam('-output');
    if (LPosition > 0) and (LPosition < ParamCount) then
      LOutputName := ParamStr(LPosition + 1);
    LPosition := CheckParam('-nooutput');
    if LPosition = 0 then
    try
      LOutput := TFileStream.Create(LOutputName, fmCreate or fmShareExclusive);
      try
        for LPosition := 1 to Length(LPCode) do // Ouch :P
          LOutput.Write(LPCode[LPosition], 1);
      finally
        LOutput.Free;
      end;
    except
      Writeln('ERROR: Can not save "' + LOutputName + '".');
      Exit;
    end;
  end;
end;

//==============================================================================
//
// CmdLineCompiler
//
//==============================================================================
procedure CmdLineCompiler;
begin
  CmdLineCompilerMain;
  if forcewait or (CheckParam('-wait') > 0) then
    PressAnyKeyToContinue;
end;

end.

