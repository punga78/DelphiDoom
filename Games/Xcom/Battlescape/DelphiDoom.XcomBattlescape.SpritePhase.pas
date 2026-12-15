{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the walking phase that the   }
{  picture of a unit shows when it is drawn behind its step (issue 208)        }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.SpritePhase;

interface

uses
  System.Generics.Collections;

type
  /// <summary>
  ///   With the smooth movement (TXcomWalkSmoother) a walking unit is drawn up to a phase behind its step, while its
  ///   picture is made with the phase of the battle: the legs would run a phase ahead of the body. This is the one
  ///   place that says which walking phase the picture shows: the previous one while more than half of the last
  ///   phase is still to be walked on the screen, the phase of the battle otherwise. It also remembers the phase each
  ///   cached picture was made with, so that the map remakes it when the phase to show changes. It only reads what
  ///   it is told: nothing of the battle changes
  /// </summary>
  TXcomSpritePhase = class
  public
    const
      /// <summary>The walking phases of a picture (BattleUnit::getWalkingPhase is 0..7)</summary>
      PHASES = 8;
    /// <summary>
    ///   The rule: the phase before AWalkingPhase (7 before 0) when ARemaining (0..TXcomWalkSmoother.WHOLE, the part
    ///   of the last phase still to walk on the screen) is more than half a phase, AWalkingPhase otherwise
    /// </summary>
    class function PhaseShown(AWalkingPhase, ARemaining: Integer): Integer; static;
    /// <summary>No unit is remembered yet: every unit shows the phase of the battle</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   The part of the last phase AKey (the unit: only its identity counts) still has to walk on the screen
    /// </summary>
    procedure SetRemaining(AKey: TObject; ARemaining: Integer);
    /// <summary>The phase the picture of AKey shows, AWalkingPhase being the phase of the battle</summary>
    function WalkingPhase(AKey: TObject; AWalkingPhase: Integer): Integer;
    /// <summary>The picture of AKey has just been made with WalkingPhase(AKey, AWalkingPhase)</summary>
    procedure SetDrawn(AKey: TObject; AWalkingPhase: Integer);
    /// <summary>
    ///   Whether the picture of AKey shows another phase than WalkingPhase(AKey, AWalkingPhase). A picture made
    ///   without this class shows the phase of the battle
    /// </summary>
    function IsStale(AKey: TObject; AWalkingPhase: Integer): Boolean;
    /// <summary>Forgets every unit</summary>
    procedure Reset;
  strict private
    var
      FRemaining: TDictionary<TObject, Integer>;
      FDrawn: TDictionary<TObject, Integer>;
  end;

implementation

uses
  DelphiDoom.XcomBattlescape.WalkSmoother;

class function TXcomSpritePhase.PhaseShown(AWalkingPhase, ARemaining: Integer): Integer;
begin
  if ARemaining > TXcomWalkSmoother.WHOLE div 2 then
    Result := (AWalkingPhase + PHASES - 1) mod PHASES
  else
    Result := AWalkingPhase;
end;

constructor TXcomSpritePhase.Create;
begin
  inherited Create;
  FRemaining := TDictionary<TObject, Integer>.Create;
  FDrawn := TDictionary<TObject, Integer>.Create;
end;

destructor TXcomSpritePhase.Destroy;
begin
  FDrawn.Free;
  FRemaining.Free;
  inherited Destroy;
end;

procedure TXcomSpritePhase.SetRemaining(AKey: TObject; ARemaining: Integer);
begin
  // a unit that does not lag is not kept: the dictionary holds only the units walking right now
  if ARemaining > 0 then
    FRemaining.AddOrSetValue(AKey, ARemaining)
  else
    FRemaining.Remove(AKey);
end;

function TXcomSpritePhase.WalkingPhase(AKey: TObject; AWalkingPhase: Integer): Integer;
var
  LRemaining: Integer;
begin
  if not FRemaining.TryGetValue(AKey, LRemaining) then
    LRemaining := 0;
  Result := PhaseShown(AWalkingPhase, LRemaining);
end;

procedure TXcomSpritePhase.SetDrawn(AKey: TObject; AWalkingPhase: Integer);
begin
  FDrawn.AddOrSetValue(AKey, WalkingPhase(AKey, AWalkingPhase));
end;

function TXcomSpritePhase.IsStale(AKey: TObject; AWalkingPhase: Integer): Boolean;
var
  LDrawn: Integer;
begin
  if not FDrawn.TryGetValue(AKey, LDrawn) then
    LDrawn := AWalkingPhase;
  Result := LDrawn <> WalkingPhase(AKey, AWalkingPhase);
end;

procedure TXcomSpritePhase.Reset;
begin
  FRemaining.Clear;
  FDrawn.Clear;
end;

end.
