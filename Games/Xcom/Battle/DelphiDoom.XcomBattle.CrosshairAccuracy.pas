{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battle library - the accuracy shown on the crosshair       }
{  (the part of Map::draw for Options::battleUFOExtenderAccuracy, issue 209)   }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.CrosshairAccuracy;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, System.Math, DelphiDoom.XcomMod.RuleItem;

type
  /// <summary>The color of the value: in range, adjusted for the distance, no chance</summary>
  TXcomAccuracyTone = (atInRange, atAdjusted, atNone);

  /// <summary>What the crosshair says: the percentage and its color</summary>
  TXcomAccuracyReading = record
    Value: Integer;
    Tone: TXcomAccuracyTone;
  end;

  /// <summary>The numbers of a weapon that change the accuracy with the distance</summary>
  // stile-ok: S05 record di ingresso e di uscita usati solo da TXcomCrosshairAccuracy
  TXcomShotRanges = record
    MinRange: Integer;
    AimRange: Integer;
    SnapRange: Integer;
    AutoRange: Integer;
    MaxRange: Integer;
    Dropoff: Integer;
    /// <summary>The ranges of the rules of an item</summary>
    class function From(const ARules: TXcomRuleItem): TXcomShotRanges; static;
  end;

  /// <summary>
  ///   The accuracy of a shot against the tile under the cursor: the firing accuracy of the unit less the dropoff of
  ///   the weapon for every tile out of its range, nothing beyond the maximum range. It does not know about cover or
  ///   the size of the target: it is the number that OpenXcom draws, not a probability of hitting
  /// </summary>
  TXcomCrosshairAccuracy = class
  public
    /// <summary>The percentage and the color for a shot against a tile at this distance</summary>
    /// <param name="ABaseAccuracy">BattleUnit::getFiringAccuracy</param>
    /// <param name="ADistanceSquared">TileEngine::distanceUnitToPositionSq without the levels</param>
    /// <param name="AActionType">BA_AIMEDSHOT, BA_SNAPSHOT or BA_AUTOSHOT</param>
    /// <param name="AExtender">
    ///   Options::battleUFOExtenderAccuracy: every kind of shot has its own range. Without it the shot itself uses
    ///   the aimed range for all (Projectile::applyAccuracy), and so does the value
    /// </param>
    class function Evaluate(ABaseAccuracy, ADistanceSquared, AActionType: Integer; const ARanges: TXcomShotRanges;
      AExtender: Boolean): TXcomAccuracyReading; static;
  end;

implementation

uses
  DelphiDoom.XcomBattle.Types;

const
  SNoRules = 'ARules';

class function TXcomShotRanges.From(const ARules: TXcomRuleItem): TXcomShotRanges;
begin
  if not Assigned(ARules) then
    raise EArgumentNilException.Create(SNoRules);
  Result.MinRange := ARules.MinRange;
  Result.AimRange := ARules.AimRange;
  Result.SnapRange := ARules.SnapRange;
  Result.AutoRange := ARules.AutoRange;
  Result.MaxRange := ARules.MaxRange;
  Result.Dropoff := ARules.Dropoff;
end;

class function TXcomCrosshairAccuracy.Evaluate(ABaseAccuracy, ADistanceSquared, AActionType: Integer;
  const ARanges: TXcomShotRanges; AExtender: Boolean): TXcomAccuracyReading;
var
  LDistance: Integer;
  LUpperLimit: Integer;
  LOutOfRange: Boolean;
begin
  LDistance := Ceil(Sqrt(Single(ADistanceSquared)));
  LUpperLimit := 200;
  if AActionType = BA_AIMEDSHOT then
    LUpperLimit := ARanges.AimRange
  else if (AActionType = BA_SNAPSHOT) and AExtender then
    LUpperLimit := ARanges.SnapRange
  else if (AActionType = BA_AUTOSHOT) and AExtender then
    LUpperLimit := ARanges.AutoRange
  else if (AActionType = BA_SNAPSHOT) or (AActionType = BA_AUTOSHOT) then
    LUpperLimit := ARanges.AimRange;
  Result.Value := ABaseAccuracy;
  Result.Tone := atAdjusted;
  if LDistance > LUpperLimit then
    Dec(Result.Value, (LDistance - LUpperLimit) * ARanges.Dropoff)
  else if LDistance < ARanges.MinRange then
    Dec(Result.Value, (ARanges.MinRange - LDistance) * ARanges.Dropoff)
  else
    Result.Tone := atInRange;
  LOutOfRange := ADistanceSquared > Integer(Int64(ARanges.MaxRange) * ARanges.MaxRange);
  // a weapon of range 1 or 2 reaches the diagonal tiles next to it
  if LOutOfRange and (((ARanges.MaxRange = 1) and (ADistanceSquared <= 3)) or
    ((ARanges.MaxRange = 2) and (ADistanceSquared <= 6))) then
    LOutOfRange := False;
  if (Result.Value <= 0) or LOutOfRange then
  begin
    Result.Value := 0;
    Result.Tone := atNone;
  end;
end;

end.
