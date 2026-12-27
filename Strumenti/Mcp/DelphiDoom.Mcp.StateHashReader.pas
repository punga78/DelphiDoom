{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the last tic of the file of -statehash             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.StateHashReader;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>
  ///   Reads the file of -statehash (docs\PARITA_MOTORE.md): a line "T tic hash name=value..." for
  ///   each tic; the last one gives where the first player is and his health (px, py, hp, lt)
  /// </summary>
  TMcpStateHashReader = class
  strict private
    class function FieldOf(const AParts: TArray<string>; const AName: string; ADefault: Integer): Integer; static;
    class function TicLines(const AText: string): TArray<string>; static;
  public
    /// <summary>The last tic of the text; Found false when there is none</summary>
    class function LastState(const AText: string): TMcpGameState; static;
    /// <summary>The number of lines of tics</summary>
    class function TicCount(const AText: string): Integer; static;
    /// <summary>
    ///   The index (from 0) of the first tic whose line differs between the two texts, -1 when every
    ///   tic is the same; texts of different length differ at the first tic one of them has not
    /// </summary>
    class function FirstDifference(const AExpected, AActual: string): Integer; static;
  end;

implementation

const
  TIC_PREFIX = 'T';

{ TMcpStateHashReader }

class function TMcpStateHashReader.FieldOf(const AParts: TArray<string>; const AName: string;
  ADefault: Integer): Integer;
var
  LPart: string;
begin
  for LPart in AParts do
    if LPart.StartsWith(AName + '=') then
      Exit(StrToIntDef(Copy(LPart, Length(AName) + 2, MaxInt), ADefault));
  Result := ADefault;
end;

class function TMcpStateHashReader.LastState(const AText: string): TMcpGameState;
var
  LLine: string;
  LParts: TArray<string>;
  LLast: TArray<string>;
  LTic: Integer;
begin
  Result := Default(TMcpGameState);
  LLast := nil;
  for LLine in AText.Replace(#13, '').Split([#10]) do
  begin
    LParts := Trim(LLine).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if (Length(LParts) >= 2) and (LParts[0] = TIC_PREFIX) and TryStrToInt(LParts[1], LTic) then
    begin
      Inc(Result.TicCount);
      LLast := LParts;
    end;
  end;
  if not Assigned(LLast) then
    Exit;
  Result.Found := True;
  Result.Tic := StrToInt(LLast[1]);
  Result.X := FieldOf(LLast, 'px', 0);
  Result.Y := FieldOf(LLast, 'py', 0);
  Result.Health := FieldOf(LLast, 'hp', 0);
  Result.LevelTime := FieldOf(LLast, 'lt', 0);
  if Length(LLast) > 2 then
    Result.Hash := LLast[2];
end;

class function TMcpStateHashReader.TicLines(const AText: string): TArray<string>;
var
  LLine: string;
  LCount: Integer;
begin
  Result := AText.Replace(#13, '').Split([#10]);
  LCount := 0;
  for LLine in Result do
    if LLine.StartsWith(TIC_PREFIX + ' ') then
    begin
      Result[LCount] := LLine;
      Inc(LCount);
    end;
  SetLength(Result, LCount);
end;

class function TMcpStateHashReader.TicCount(const AText: string): Integer;
begin
  Result := Length(TicLines(AText));
end;

class function TMcpStateHashReader.FirstDifference(const AExpected, AActual: string): Integer;
var
  LExpected: TArray<string>;
  LActual: TArray<string>;
  LIndex: Integer;
begin
  LExpected := TicLines(AExpected);
  LActual := TicLines(AActual);
  LIndex := 0;
  while (LIndex < Length(LExpected)) and (LIndex < Length(LActual)) do
  begin
    if LExpected[LIndex] <> LActual[LIndex] then
      Exit(LIndex);
    Inc(LIndex);
  end;
  if Length(LExpected) = Length(LActual) then
    Result := -1
  else
    Result := LIndex;
end;

end.
