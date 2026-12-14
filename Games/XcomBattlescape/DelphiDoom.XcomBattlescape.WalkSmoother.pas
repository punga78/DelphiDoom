{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - how far behind its step a    }
{  walking unit is drawn, so that it moves a pixel at a time (issue 208)       }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\XcomFormats\README.md for the license of this unit                }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.WalkSmoother;

interface

uses
  System.Generics.Collections;

type
  /// <summary>
  ///   The battle moves a walking unit by one phase at each step of its states; the screen is drawn more often. This
  ///   watches the phases it is told at every frame and says which part of the last phase is still to be walked on
  ///   the screen: the unit is drawn one step behind and reaches the position of the battle when the next step is
  ///   due. It only reads what it is told: nothing of the battle changes. Nothing is guessed about the step to come,
  ///   so a unit that stops or turns is never drawn beyond its position
  /// </summary>
  TXcomWalkSmoother = class
  public
    const
      /// <summary>A whole step: what Remaining gives right when a phase changes</summary>
      WHOLE = 1000;
      /// <summary>Steps further apart than this (in milliseconds) are not one movement</summary>
      MAX_PERIOD = 250;
    /// <summary>No unit is remembered yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Gives the time of the frame: all the questions of one frame get the same answer</summary>
    procedure BeginFrame(AMilliseconds: Cardinal);
    /// <summary>
    ///   The part (0..WHOLE, thousandths) of the last phase still to walk on the screen. AKey is the unit (only its
    ///   identity counts), APhase its walking phase, ADirection where it faces, AWalking false when it does not
    ///   walk (it is then forgotten and the answer is 0). 0 also until two changes of phase say how long a step is
    /// </summary>
    function Remaining(AKey: TObject; APhase, ADirection: Integer; AWalking: Boolean): Integer;
    /// <summary>Forgets every unit</summary>
    procedure Reset;
  strict private
    type
      TWalk = record
        Phase: Integer;
        Direction: Integer;
        ChangedAt: Cardinal;
        Period: Cardinal;
      end;
    var
      FWalks: TDictionary<TObject, TWalk>;
      FNow: Cardinal;
  end;

implementation

constructor TXcomWalkSmoother.Create;
begin
  inherited Create;
  FWalks := TDictionary<TObject, TWalk>.Create;
end;

destructor TXcomWalkSmoother.Destroy;
begin
  FWalks.Free;
  inherited Destroy;
end;

procedure TXcomWalkSmoother.BeginFrame(AMilliseconds: Cardinal);
begin
  FNow := AMilliseconds;
end;

procedure TXcomWalkSmoother.Reset;
begin
  FWalks.Clear;
end;

{$Q-}
{$R-}
// the milliseconds wrap around as the ones of SDL: the difference is right also across the wrap
function TXcomWalkSmoother.Remaining(AKey: TObject; APhase, ADirection: Integer; AWalking: Boolean): Integer;
var
  LWalk: TWalk;
  LElapsed: Cardinal;
begin
  Result := 0;
  if not AWalking then
  begin
    FWalks.Remove(AKey);
    Exit;
  end;
  if not FWalks.TryGetValue(AKey, LWalk) then
  begin
    LWalk.Phase := APhase;
    LWalk.Direction := ADirection;
    LWalk.ChangedAt := FNow;
    LWalk.Period := 0;
    FWalks.Add(AKey, LWalk);
    Exit;
  end;
  if (LWalk.Phase <> APhase) or (LWalk.Direction <> ADirection) then
  begin
    LWalk.Period := FNow - LWalk.ChangedAt;
    if (LWalk.Period > MAX_PERIOD) or (LWalk.Direction <> ADirection) then
      LWalk.Period := 0;
    LWalk.Phase := APhase;
    LWalk.Direction := ADirection;
    LWalk.ChangedAt := FNow;
    FWalks[AKey] := LWalk;
  end;
  LElapsed := FNow - LWalk.ChangedAt;
  if LElapsed < LWalk.Period then
    Result := Integer((LWalk.Period - LElapsed) * WHOLE div LWalk.Period);
end;

end.
