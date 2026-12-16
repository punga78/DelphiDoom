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

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface
  /// </summary>
  TDdcCommandLineRoutines = class sealed
  strict private
    class var FForceWait: Boolean;
    class function CheckParam(const AParameter: string): Integer; static;
    class procedure ShowHelp; static;
    class procedure PressAnyKeyToContinue; static;
    class procedure CmdLineCompilerMain; static;
  public
    /// <summary>Runs the command line compiler: reads the arguments, compiles and waits if asked.</summary>
    class procedure CmdLineCompiler; static;
  end;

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
class function TDdcCommandLineRoutines.CheckParam(const AParameter: string): Integer;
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

//==============================================================================
//
// ShowHelp
//
//==============================================================================
class procedure TDdcCommandLineRoutines.ShowHelp;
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
  FForceWait := True;
end;

//==============================================================================
//
// PressAnyKeyToContinue
//
//==============================================================================
class procedure TDdcCommandLineRoutines.PressAnyKeyToContinue;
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
class procedure TDdcCommandLineRoutines.CmdLineCompilerMain;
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
  LCompiled := TDdcLibraryRoutines.dll_compile(LGame, LCode, LPCode, LMessages);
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
class procedure TDdcCommandLineRoutines.CmdLineCompiler;
begin
  TDdcCommandLineRoutines.CmdLineCompilerMain;
  if FForceWait or (TDdcCommandLineRoutines.CheckParam('-wait') > 0) then
    TDdcCommandLineRoutines.PressAnyKeyToContinue;
end;

end.

