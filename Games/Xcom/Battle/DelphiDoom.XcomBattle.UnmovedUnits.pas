{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the next unit that has not acted yet }
{  in this turn (issue 210)                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.UnmovedUnits;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomBattle.Model;

type
  /// <summary>
  ///   Which units of the player still have all the time units of the turn. Nothing is remembered: the time units of
  ///   a fresh turn are calculated, so it works on a game just loaded too
  /// </summary>
  TXcomUnmovedUnits = class
  public
    /// <summary>Selectable for the side, not put aside by the player and with all its time units</summary>
    class function IsUnmoved(const AUnit: TXcomBattleUnit; ASide: Integer): Boolean; static;
    /// <summary>
    ///   The first index after ACurrent, going round, that AIsCandidate accepts; ACurrent itself is not asked. -1 when
    ///   there is none. An ACurrent outside the list starts from the beginning
    /// </summary>
    class function NextIndex(ACount, ACurrent: Integer; const AIsCandidate: TFunc<Integer, Boolean>): Integer;
      static;
  end;

implementation

const
  SNoCandidate = 'AIsCandidate';

class function TXcomUnmovedUnits.IsUnmoved(const AUnit: TXcomBattleUnit; ASide: Integer): Boolean;
begin
  Result := Assigned(AUnit) and AUnit.IsSelectable(ASide, True, False) and (AUnit.TimeUnits >= AUnit.FreshTimeUnits);
end;

class function TXcomUnmovedUnits.NextIndex(ACount, ACurrent: Integer;
  const AIsCandidate: TFunc<Integer, Boolean>): Integer;
var
  LStep: Integer;
  LStart: Integer;
  LIndex: Integer;
begin
  if not Assigned(AIsCandidate) then
    raise EArgumentNilException.Create(SNoCandidate);
  LStart := ACurrent;
  if (LStart < 0) or (LStart >= ACount) then
    LStart := -1;
  for LStep := 1 to ACount do
  begin
    LIndex := (LStart + LStep) mod ACount;
    if (LIndex <> ACurrent) and AIsCandidate(LIndex) then
      Exit(LIndex);
  end;
  Result := -1;
end;

end.
