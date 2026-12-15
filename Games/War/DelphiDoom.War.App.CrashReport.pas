{******************************************************************************}
{                                                                              }
{  DelphiDoom: war program - the text of crash.txt                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.CrashReport;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.App.MapSymbols;

type
  /// <summary>
  ///   The report that Warcraft32 writes in crash.txt next to the program when an exception reaches the program
  ///   (issue #253): the class and the message of the exception and the return addresses found on the stack, each
  ///   with its place in the .map file (segment 0001, offset from the start of the code) and, if the .map was read,
  ///   the routine that contains it
  /// </summary>
  TWarCrashReport = class
  public
    /// <summary>
    ///   The lines of the report. ACodeStart is where the code segment starts in memory; an address before it is
    ///   written without a place. ASymbols can be nil (no .map next to the program)
    /// </summary>
    class function Build(const AClassName, AMessage: string; const AAddresses: TArray<NativeUInt>;
      ACodeStart: NativeUInt; const ASymbols: TWarMapSymbols): TArray<string>; static;
    /// <summary>
    ///   Writes crash.txt next to AProgramPath for AException (the addresses kept by TWarStackCapture, the .map with
    ///   the same name as the program if there is one) and gives the path of the file
    /// </summary>
    class function WriteFor(const AException: Exception; const AProgramPath: string): string; static;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.War.App.StackCapture;

const
  CRASH_FILE_NAME = 'crash.txt';
  MAP_EXTENSION = '.map';

resourcestring
  SWarCrashTitle = 'Warcraft32 crash report';
  SWarCrashException = 'Exception: %s';
  SWarCrashMessage = 'Message: %s';
  SWarCrashAddresses = 'Return addresses on the stack (a scan, not a walk: the nearest first, some can be old):';
  SWarCrashNoAddresses = '  (none kept: the stack was not captured)';
  SWarCrashNoMap = 'No .map file next to the program: the places are offsets of segment 0001 of the .map';

{ TWarCrashReport }

class function TWarCrashReport.Build(const AClassName, AMessage: string; const AAddresses: TArray<NativeUInt>;
  ACodeStart: NativeUInt; const ASymbols: TWarMapSymbols): TArray<string>;
var
  LLines: TArray<string>;
  LAddress: NativeUInt;
  LOffset: NativeUInt;
  LName: string;
  LDisplacement: NativeUInt;
  LLine: string;

  procedure Add(const AText: string);
  begin
    LLines := LLines + [AText];
  end;

begin
  LLines := nil;
  Add(SWarCrashTitle);
  Add(Format(SWarCrashException, [AClassName]));
  Add(Format(SWarCrashMessage, [AMessage]));
  if not Assigned(ASymbols) or (ASymbols.Count = 0) then
    Add(SWarCrashNoMap);
  Add(SWarCrashAddresses);
  if Length(AAddresses) = 0 then
    Add(SWarCrashNoAddresses);
  for LAddress in AAddresses do
  begin
    LLine := '  ' + IntToHex(LAddress, SizeOf(NativeUInt) * 2);
    if LAddress >= ACodeStart then
    begin
      LOffset := LAddress - ACodeStart;
      LLine := LLine + '  0001:' + IntToHex(LOffset, 8);
      if Assigned(ASymbols) and ASymbols.TryResolve(LOffset, LName, LDisplacement) then
        LLine := LLine + '  ' + LName + ' + $' + IntToHex(LDisplacement, 1);
    end;
    Add(LLine);
  end;
  Result := LLines;
end;

class function TWarCrashReport.WriteFor(const AException: Exception; const AProgramPath: string): string;
var
  LSymbols: TWarMapSymbols;
  LMapPath: string;
begin
  Result := TPath.Combine(ExtractFilePath(AProgramPath), CRASH_FILE_NAME);
  LSymbols := TWarMapSymbols.Create;
  try
    LMapPath := ChangeFileExt(AProgramPath, MAP_EXTENSION);
    if TFile.Exists(LMapPath) then
      LSymbols.Load(TFile.ReadAllLines(LMapPath));
    TFile.WriteAllLines(Result, Build(AException.ClassName, AException.Message,
      TWarStackCapture.AddressesOf(AException), TWarStackCapture.CodeStart, LSymbols));
  finally
    LSymbols.Free;
  end;
end;

end.
