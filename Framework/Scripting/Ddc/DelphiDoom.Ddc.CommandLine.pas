{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - what the command line compiler does with its arguments    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.CommandLine;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

uses
  DelphiDoom.Ddc.Console.Intf,
  DelphiDoom.Ddc.ScriptCompiler.Intf;

type
  /// <summary>Reads the arguments of ddc.exe, compiles the script and writes the compiled code.</summary>
  TDdcCommandLine = class
  strict private
    FArguments: TArray<string>;
    FConsole: IDdcConsole;
    FCompiler: IDdcScriptCompiler;
    FForceWait: Boolean;
    function ArgumentCount: Integer;
    function Argument(const APosition: Integer): string;
    function CheckParam(const AParameter: string): Integer;
    function FindInputName: string;
    function FindGame: string;
    function LoadCode(const AInputName: string; out ACode: string): Boolean;
    procedure SaveCode(const AInputName: string; const APCode: string);
    procedure ShowHelp;
    procedure CompileScript;
  public
    /// <summary>Takes the arguments of the program (without its name), the console and the compiler.</summary>
    constructor Create(const AArguments: TArray<string>; const AConsole: IDdcConsole;
      const ACompiler: IDdcScriptCompiler);
    /// <summary>Compiles and then waits for a key if asked or if the help was shown.</summary>
    procedure Run;
  end;

implementation

uses
  SysUtils,
  Classes,
  ddc_base;

const
  APPNAME = 'ddc';
  SUnknownGame = 'WARNING: Unknown game "%s"';
  SCannotLoad = 'ERROR: Can not load "%s".';
  SCannotSave = 'ERROR: Can not save "%s".';
  SSameFile = 'ERROR: Input and output files can not be the same.';

{ TDdcCommandLine }

constructor TDdcCommandLine.Create(const AArguments: TArray<string>; const AConsole: IDdcConsole;
  const ACompiler: IDdcScriptCompiler);
begin
  inherited Create;
  FArguments := AArguments;
  FConsole := AConsole;
  FCompiler := ACompiler;
end;

function TDdcCommandLine.ArgumentCount: Integer;
begin
  Result := Length(FArguments);
end;

// positions start from 1, as in ParamStr
function TDdcCommandLine.Argument(const APosition: Integer): string;
begin
  Result := FArguments[APosition - 1];
end;

function TDdcCommandLine.CheckParam(const AParameter: string): Integer;
var
  LPosition: Integer;
  LUpper: string;
begin
  Result := 0;
  LUpper := UpperCase(AParameter);
  for LPosition := 1 to ArgumentCount do
    if UpperCase(Argument(LPosition)) = LUpper then
      Exit(LPosition);
end;

function TDdcCommandLine.FindInputName: string;
var
  LPosition: Integer;
begin
  Result := '';
  LPosition := CheckParam('-input');
  if (LPosition > 0) and (LPosition < ArgumentCount) then
    Result := Argument(LPosition + 1)
  else if ArgumentCount = 1 then
  begin
    if FileExists(Argument(1)) then
      Result := Argument(1);
  end;
end;

function TDdcCommandLine.FindGame: string;
const
  // the last switch of this list that is present wins
  SWITCHES: array[0..6] of string = ('-doom', '-heretic', '-hexen', '-strife', '-radix', '-mars', '-mars3d');
  SWITCH_GAMES: array[0..6] of string = ('doom', 'heretic', 'hexen', 'strife', 'radix', 'mars', 'mars');
  KNOWN_GAMES: array[0..6] of string = ('doom', 'heretic', 'hexen', 'strife', 'radix', 'mars', 'mars3d');
var
  LPosition: Integer;
  LIndex: Integer;
  LKnown: Boolean;
begin
  Result := 'doom';
  LPosition := CheckParam('-game');
  if (LPosition > 0) and (LPosition < ArgumentCount) then
  begin
    Result := LowerCase(Argument(LPosition + 1));
    LKnown := False;
    for LIndex := Low(KNOWN_GAMES) to High(KNOWN_GAMES) do
      if Result = KNOWN_GAMES[LIndex] then
        LKnown := True;
    if not LKnown then
      FConsole.WriteLine(Format(SUnknownGame, [Result]));
  end;

  for LIndex := Low(SWITCHES) to High(SWITCHES) do
    if CheckParam(SWITCHES[LIndex]) > 0 then
      Result := SWITCH_GAMES[LIndex];
end;

function TDdcCommandLine.LoadCode(const AInputName: string; out ACode: string): Boolean;
var
  LSource: TStringList;
begin
  ACode := '';
  try
    LSource := TStringList.Create;
    try
      LSource.LoadFromFile(AInputName);
      ACode := LSource.Text;
    finally
      LSource.Free;
    end;
    Result := True;
  except
    FConsole.WriteLine(Format(SCannotLoad, [AInputName]));
    Result := False;
  end;
end;

procedure TDdcCommandLine.SaveCode(const AInputName: string; const APCode: string);
var
  LOutputName: string;
  LPosition: Integer;
  LOutput: TFileStream;
begin
  LOutputName := ChangeFileExt(AInputName, '.ddout');
  if UpperCase(LOutputName) = UpperCase(AInputName) then
  begin
    FConsole.WriteLine(SSameFile);
    Exit;
  end;

  LPosition := CheckParam('-output');
  if (LPosition > 0) and (LPosition < ArgumentCount) then
    LOutputName := Argument(LPosition + 1);
  if CheckParam('-nooutput') > 0 then
    Exit;

  try
    LOutput := TFileStream.Create(LOutputName, fmCreate or fmShareExclusive);
    try
      // the compiled code is one byte for each character
      for LPosition := 1 to Length(APCode) do
        LOutput.Write(APCode[LPosition], 1);
    finally
      LOutput.Free;
    end;
  except
    FConsole.WriteLine(Format(SCannotSave, [LOutputName]));
  end;
end;

procedure TDdcCommandLine.ShowHelp;
begin
  FConsole.WriteLine('');
  FConsole.WriteLine('Usage:');
  FConsole.WriteLine('  ' + APPNAME + '.exe -input scriptname.ddscript [-output scriptname.ddout]/[-nooutput] ');
  FConsole.WriteLine('Parameters:');
  FConsole.WriteLine('  scriptname.ddscript  : The input script filename');
  FConsole.WriteLine('  scriptname.ddout     : The output compiled code filename');
  FConsole.WriteLine('Additional parameters:');
  FConsole.WriteLine('  [-game]              : [DOOM/HERETIC/HEXEN/STRIFE/RADIX/MARS]');
  FConsole.WriteLine('  [-doom]              : Uses DOOM compiler (default)');
  FConsole.WriteLine('  [-heretic]           : Uses HERETIC compiler');
  FConsole.WriteLine('  [-hexen]             : Uses HEXEN compiler');
  FConsole.WriteLine('  [-strife]            : Uses STRIFE compiler');
  FConsole.WriteLine('  [-radix]             : Uses RADIX compiler');
  FConsole.WriteLine('  [-mars]              : Uses Mars3D compiler');
  FConsole.WriteLine('  [-nooutput]          : do not generate output file');
  FConsole.WriteLine('  [-wait]              : wait for key when done');
  FForceWait := True;
end;

procedure TDdcCommandLine.CompileScript;
var
  LVersion: ShortString;
  LInputName: string;
  LGame: string;
  LCode: string;
  LPCode: string;
  LMessages: string;
  LCompiled: Boolean;
begin
  Str(DDCVERSION / 100:1:2, LVersion);
  FConsole.WriteLine('DelphiDoom command line script Compiler (' + APPNAME + ') - Version ' + string(LVersion));

  if ArgumentCount < 1 then
  begin
    ShowHelp;
    Exit;
  end;

  LInputName := FindInputName;
  if LInputName = '' then
  begin
    ShowHelp;
    Exit;
  end;

  LGame := FindGame;
  if not LoadCode(LInputName, LCode) then
    Exit;

  LPCode := '';
  LMessages := '';
  LCompiled := FCompiler.Compile(LGame, LCode, LPCode, LMessages);
  FConsole.WriteLine(LMessages);

  if LCompiled then
    SaveCode(LInputName, LPCode);
end;

procedure TDdcCommandLine.Run;
begin
  CompileScript;
  if FForceWait or (CheckParam('-wait') > 0) then
    FConsole.WaitForKey;
end;

end.
