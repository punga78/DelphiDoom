{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of d_delphi for the per-game OpenGL scene tests        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\Common\d_delphi.pas in DelphiDoom.Tests.OpenGl.<Game> only: the scene units take
// from it the type float, the allocation helpers of the light buffer, the list of pairs, the string list
// of the extensions and printf (which here writes a line in EventLog, the list the test reads, if it is
// assigned).
unit d_delphi;

interface

uses
  System.Classes;

type
  float = Single;
  Pfloat = ^float;

  twointeger_t = record
    num1, num2: integer;
  end;

  /// <summary>The list of pairs of d_delphi (only what the scene units use: Add, Count, Numbers)</summary>
  T2DNumberList = class
  strict private
    FItems: array of twointeger_t;
    function Get(AIndex: Integer): twointeger_t;
  public
    /// <summary>Appends the pair of values and returns its index.</summary>
    function Add(const AValue1, AValue2: integer): integer;
    /// <summary>Number of pairs in the list.</summary>
    function Count: integer;
    /// <summary>The pair at the given index.</summary>
    property Numbers[AIndex: Integer]: twointeger_t read Get; default;
  end;

  /// <summary>The string list of d_delphi (a plain TStringList here: Text, IndexOf, count, strings)</summary>
  TDStringList = class(TStringList);

  /// <summary>The routines of d_delphi that the scene units call qualified (StringVal, realloc, strupper)</summary>
  TDelphiRoutines = class sealed
  public
    /// <summary>The text of a C string (empty for nil)</summary>
    class function StringVal(const AText: PAnsiChar): string; static;
    /// <summary>The realloc of d_delphi (issue #273: no free delegate any more in the real unit)</summary>
    class procedure realloc(var APointer: Pointer; const AOldSize, ANewSize: Integer); static;
    /// <summary>The strupper of d_delphi (issue #273: no free delegate any more in the real unit)</summary>
    class function strupper(const AText: string): string; static;
  end;

  /// <summary>The printf of the engine (TConsolePrinter, issue #275: the real unit shows it as an alias); writes in EventLog</summary>
  TConsolePrinter = class sealed
  public
    /// <summary>Writes a line in EventLog (the line breaks of the text shown as "|")</summary>
    class procedure Printf(const AText: string); overload; static;
    /// <summary>Writes the formatted text in EventLog</summary>
    class procedure Printf(const AFormat: string; const AArguments: array of const); overload; static;
  end;

var
  /// <summary>Where printf writes (one line per call, the line breaks of the text shown as "|"); nil = nowhere</summary>
  EventLog: TStringList = nil;

/// <summary>The realloc of d_delphi</summary>
procedure realloc(var APointer: Pointer; const AOldSize, ANewSize: Integer);

/// <summary>Writes a line in EventLog (the shims of the units that the scene calls use it to be seen)</summary>
procedure ShimEvent(const AText: string);

function strupper(const AText: string): string;
function tan(const AValue: extended): extended;
function StringVal(const AText: PAnsiChar): string;

implementation

uses
  System.Math,
  System.SysUtils;

function T2DNumberList.Get(AIndex: Integer): twointeger_t;
begin
  Result := FItems[AIndex];
end;

function T2DNumberList.Add(const AValue1, AValue2: integer): integer;
begin
  Result := Length(FItems);
  SetLength(FItems, Result + 1);
  FItems[Result].num1 := AValue1;
  FItems[Result].num2 := AValue2;
end;

function T2DNumberList.Count: integer;
begin
  Result := Length(FItems);
end;

procedure realloc(var APointer: Pointer; const AOldSize, ANewSize: Integer);
begin
  if ANewSize = 0 then
  begin
    FreeMem(APointer, AOldSize);
    APointer := nil;
  end
  else if ANewSize <> AOldSize then
    ReallocMem(APointer, ANewSize);
end;

procedure ShimEvent(const AText: string);
begin
  if Assigned(EventLog) then
    EventLog.Add(AText);
end;

class procedure TConsolePrinter.Printf(const AText: string);
begin
  if Assigned(EventLog) then
    EventLog.Add('printf ' + StringReplace(AText, #13#10, '|', [rfReplaceAll]));
end;

class procedure TConsolePrinter.Printf(const AFormat: string; const AArguments: array of const);
begin
  TConsolePrinter.Printf(Format(AFormat, AArguments));
end;

function tan(const AValue: extended): extended;
begin
  Result := System.Math.Tan(AValue);
end;

function strupper(const AText: string): string;
begin
  Result := UpperCase(AText);
end;

function StringVal(const AText: PAnsiChar): string;
begin
  Result := string(AnsiString(AText));
end;

class function TDelphiRoutines.StringVal(const AText: PAnsiChar): string;
begin
  if not Assigned(AText) then
    Result := ''
  else
    Result := string(AnsiString(AText));
end;

class procedure TDelphiRoutines.realloc(var APointer: Pointer; const AOldSize, ANewSize: Integer);
begin
  d_delphi.realloc(APointer, AOldSize, ANewSize);
end;

class function TDelphiRoutines.strupper(const AText: string): string;
begin
  Result := d_delphi.strupper(AText);
end;

end.
