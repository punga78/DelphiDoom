{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the glide of the globe when it is       }
{  centered on a place: a jump of the center becomes a short turn (issue 208)  }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeGlide;

interface

type
  /// <summary>
  ///   The globe of the geoscape centers on a place with a jump of its center, and the center is kept in the saved
  ///   game. This remembers the jumps it is told and says, for the time of each frame, how far the picture is still
  ///   drawn from the real center (in radians of longitude and latitude): the distance shrinks to nothing in a short
  ///   time, slower at the end, so the globe turns to the new place. It only reads what it is told: the center of the
  ///   saved game and every decision of the game are not changed. A jump while another is under way adds to what is
  ///   left
  /// </summary>
  TXcomGlobeGlide = class
  public
    const
      /// <summary>Time of a turn (milliseconds)</summary>
      DURATION = 300;
    /// <summary>Nothing to turn</summary>
    constructor Create;
    /// <summary>Gives the time of the frame: all the questions of one frame get the same answer</summary>
    procedure BeginFrame(AMilliseconds: Cardinal);
    /// <summary>
    ///   The center jumped: ADeltaLongitude and ADeltaLatitude are the center where the picture was drawn minus the
    ///   new center. The longitude is taken the short way round. It is taken into account at the next BeginFrame
    /// </summary>
    procedure Jump(ADeltaLongitude, ADeltaLatitude: Double);
    /// <summary>The distance still to turn at the time of the frame (add it to the real center)</summary>
    procedure Remaining(out ADeltaLongitude, ADeltaLatitude: Double);
    /// <summary>True while there is something left to turn</summary>
    function Active: Boolean;
    /// <summary>Forgets everything: the picture is where the center is</summary>
    procedure Reset;
    /// <summary>The same turn in (-pi, pi]: the short way round from one longitude to another</summary>
    class function ShortestTurn(AAngle: Double): Double; static;
  strict private
    FNow: Cardinal;
    FStartedAt: Cardinal;
    FStartLongitude: Double;
    FStartLatitude: Double;
    FPendingLongitude: Double;
    FPendingLatitude: Double;
    FPending: Boolean;
    procedure Start;
  end;

implementation

uses
  System.Math;

constructor TXcomGlobeGlide.Create;
begin
  inherited Create;
end;

procedure TXcomGlobeGlide.Reset;
begin
  FStartLongitude := 0;
  FStartLatitude := 0;
  FPendingLongitude := 0;
  FPendingLatitude := 0;
  FPending := False;
end;

class function TXcomGlobeGlide.ShortestTurn(AAngle: Double): Double;
begin
  Result := AAngle - 2 * PI * Floor(AAngle / (2 * PI));
  if Result > PI then
    Result := Result - 2 * PI;
end;

procedure TXcomGlobeGlide.Jump(ADeltaLongitude, ADeltaLatitude: Double);
begin
  FPendingLongitude := FPendingLongitude + ShortestTurn(ADeltaLongitude);
  FPendingLatitude := FPendingLatitude + ADeltaLatitude;
  FPending := True;
end;

{$Q-}
{$R-}
// the milliseconds wrap around as the ones of SDL: the difference is right also across the wrap
procedure TXcomGlobeGlide.BeginFrame(AMilliseconds: Cardinal);
begin
  FNow := AMilliseconds;
  if FPending then
    Start;
end;

procedure TXcomGlobeGlide.Start;
var
  LLeftLongitude: Double;
  LLeftLatitude: Double;
begin
  Remaining(LLeftLongitude, LLeftLatitude);
  FStartLongitude := ShortestTurn(LLeftLongitude + FPendingLongitude);
  FStartLatitude := LLeftLatitude + FPendingLatitude;
  FStartedAt := FNow;
  FPendingLongitude := 0;
  FPendingLatitude := 0;
  FPending := False;
end;

procedure TXcomGlobeGlide.Remaining(out ADeltaLongitude, ADeltaLatitude: Double);
var
  LElapsed: Cardinal;
  LLeft: Double;
begin
  ADeltaLongitude := 0;
  ADeltaLatitude := 0;
  if (FStartLongitude = 0) and (FStartLatitude = 0) then
    Exit;
  LElapsed := FNow - FStartedAt;
  if LElapsed >= DURATION then
    Exit;
  // slower at the end: the part left is the square of the part of the time left
  LLeft := (DURATION - LElapsed) / DURATION;
  LLeft := LLeft * LLeft;
  ADeltaLongitude := FStartLongitude * LLeft;
  ADeltaLatitude := FStartLatitude * LLeft;
end;

function TXcomGlobeGlide.Active: Boolean;
var
  LDeltaLongitude: Double;
  LDeltaLatitude: Double;
begin
  Remaining(LDeltaLongitude, LDeltaLatitude);
  Result := (LDeltaLongitude <> 0) or (LDeltaLatitude <> 0);
end;

end.
