{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the flag bits of a DDTABLES  }
{  that the compile guard of info.pas does not check (issue #272)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.FlagCoverage;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Dehacked.GameData,
  DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.Types;

type
  /// <summary>
  ///   Compares the flag bits that the things and the states of a game use with the terms
  ///   "(NAME &lt;&gt; $value)" of the flag guard of info.pas, that is written by hand
  /// </summary>
  TFlagCoverage = class
  strict private
    class function GuardTerms(const AGuardSource: string): TDictionary<string, Cardinal>; static;
    class procedure CheckColumn(const AColumn: string; ABits: Cardinal; const ANames: TArray<string>;
      const ATerms: TDictionary<string, Cardinal>; const AUncovered: TList<string>); static;
  public
    /// <summary>
    ///   One line for every bit that is set in at least one thing or state and that the guard does not check
    ///   with the value of its DEHACKED name; empty if the guard covers them all
    /// </summary>
    /// <param name="AData">The DEHACKED names of the bits of the game</param>
    /// <param name="AGuardSource">The text of info.pas of the game</param>
    /// <exception cref="EArgumentException">The text has no flag guard</exception>
    class function Uncovered(const AData: TDehackedGameData; const AThings: IExportThingSource;
      const AStates: IExportStateSource; const AGuardSource: string): TArray<string>; static;
  end;

implementation

uses
  System.RegularExpressions;

const
  SNoGuard = 'the source has no flag guard';
  SGuardStart = '{$IF ';
  SGuardMessage = '{$MESSAGE FATAL ''a flag that the data of ';
  GUARD_TERM = '\((\w+) <> \$([0-9A-Fa-f]+)\)';
  SNoName = '%s bit %d has no name';
  SNotChecked = '%s bit %d: the guard does not check (%s <> $%x)';

{ TFlagCoverage }

class function TFlagCoverage.GuardTerms(const AGuardSource: string): TDictionary<string, Cardinal>;
var
  LEnd: Integer;
  LStart: Integer;
  LMatch: TMatch;
begin
  LEnd := AGuardSource.IndexOf(SGuardMessage);
  LStart := -1;
  if LEnd >= 0 then
    LStart := AGuardSource.Substring(0, LEnd).LastIndexOf(SGuardStart);
  if LStart < 0 then
    raise EArgumentException.Create(SNoGuard);

  Result := TDictionary<string, Cardinal>.Create;
  for LMatch in TRegEx.Matches(AGuardSource.Substring(LStart, LEnd - LStart), GUARD_TERM) do
    Result.AddOrSetValue(LMatch.Groups[1].Value, Cardinal(StrToInt64('$' + LMatch.Groups[2].Value)));
end;

class procedure TFlagCoverage.CheckColumn(const AColumn: string; ABits: Cardinal; const ANames: TArray<string>;
  const ATerms: TDictionary<string, Cardinal>; const AUncovered: TList<string>);
var
  LBit: Integer;
  LMask: Cardinal;
  LValue: Cardinal;
begin
  for LBit := 0 to 31 do
  begin
    LMask := Cardinal(1) shl LBit;
    if ABits and LMask = 0 then
      Continue;
    if LBit >= Length(ANames) then
      AUncovered.Add(Format(SNoName, [AColumn, LBit]))
    else if not ATerms.TryGetValue(ANames[LBit], LValue) or (LValue <> LMask) then
      AUncovered.Add(Format(SNotChecked, [AColumn, LBit, ANames[LBit], LMask]));
  end;
end;

class function TFlagCoverage.Uncovered(const AData: TDehackedGameData; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const AGuardSource: string): TArray<string>;
const
  THING_COLUMNS: array[0..8] of TExportThingField = (tfFlags, tfFlags2, tfFlagsEx, tfFlags2Ex, tfFlags3Ex,
    tfFlags4Ex, tfFlags5Ex, tfFlags6Ex, tfMbf21Bits);
  THING_NAMES: array[0..8] of string = ('Flags', 'Flags2', 'FlagsEx', 'Flags2Ex', 'Flags3Ex', 'Flags4Ex',
    'Flags5Ex', 'Flags6Ex', 'Mbf21Bits');
var
  LTerms: TDictionary<string, Cardinal>;
  LUncovered: TList<string>;
  LThingBits: array[0..8] of Cardinal;
  LStateFlagsEx: Cardinal;
  LStateMbf21: Cardinal;
  LThing: TExportThing;
  LState: TExportState;
  LNames: array[0..8] of TArray<string>;
  LIndex: Integer;
  LColumn: Integer;
begin
  FillChar(LThingBits, SizeOf(LThingBits), 0);
  for LIndex := 0 to AThings.Count - 1 do
  begin
    LThing := AThings.Get(LIndex);
    for LColumn := 0 to High(THING_COLUMNS) do
      LThingBits[LColumn] := LThingBits[LColumn] or Cardinal(LThing.Numbers[THING_COLUMNS[LColumn]]);
  end;

  LStateFlagsEx := 0;
  LStateMbf21 := 0;
  for LIndex := 0 to AStates.Count - 1 do
  begin
    LState := AStates.Get(LIndex);
    LStateFlagsEx := LStateFlagsEx or Cardinal(LState.Numbers[sfFlagsEx]);
    LStateMbf21 := LStateMbf21 or Cardinal(LState.Numbers[sfMbf21Bits]);
  end;

  LNames[0] := AData.MobjFlags;
  LNames[1] := AData.MobjFlags2;
  LNames[2] := AData.MobjFlagsEx;
  LNames[3] := AData.MobjFlags2Ex;
  LNames[4] := AData.MobjFlags3Ex;
  LNames[5] := AData.MobjFlags4Ex;
  LNames[6] := AData.MobjFlags5Ex;
  LNames[7] := AData.MobjFlags6Ex;
  LNames[8] := AData.MobjFlagsMbf21;

  LUncovered := nil;
  LTerms := GuardTerms(AGuardSource);
  try
    LUncovered := TList<string>.Create;
    for LColumn := 0 to High(THING_COLUMNS) do
      CheckColumn(THING_NAMES[LColumn], LThingBits[LColumn], LNames[LColumn], LTerms, LUncovered);
    CheckColumn('state FlagsEx', LStateFlagsEx, AData.StateFlagsEx, LTerms, LUncovered);
    CheckColumn('state Mbf21Bits', LStateMbf21, AData.StateFlagsMbf21, LTerms, LUncovered);
    Result := LUncovered.ToArray;
  finally
    LUncovered.Free;
    LTerms.Free;
  end;
end;

end.
