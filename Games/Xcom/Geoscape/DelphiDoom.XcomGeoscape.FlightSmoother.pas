{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the crafts and the UFOs of the globe    }
{  drawn between two steps of the time (issue 208)                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.FlightSmoother;

interface

uses
  System.Generics.Collections;

type
  /// <summary>
  ///   The crafts and the UFOs move on the globe once for every step of the time of the geoscape (80 ms), so their
  ///   markers jump. This is told, at every frame, where each of them is, and says where to draw it: one step late,
  ///   going from where it was drawn to where it is in the time between the last two steps. It never guesses the next
  ///   step: a craft that stops is never drawn past its place. A jump longer than MAX_ANGLE (a new target, a craft
  ///   that is put back at its base) is not followed. The keys are only compared, never read: a target that left the
  ///   game is forgotten at the end of the first frame that did not tell it
  /// </summary>
  TXcomFlightSmoother = class
  strict private
    type
      /// <summary>What is known of one target</summary>
      TFlight = record
        FromLongitude: Double;
        FromLatitude: Double;
        ToLongitude: Double;
        ToLatitude: Double;
        StartedAt: Cardinal;
        Duration: Cardinal;
        Frame: Cardinal;
      end;
  public
    const
      /// <summary>The time of a step when there is no step before to measure it (GEO_CLOCK_SPEED)</summary>
      DEFAULT_STEP = 80;
      /// <summary>The shortest time a move is drawn in</summary>
      MIN_STEP = 16;
      /// <summary>The longest time a move is drawn in, and the time after which two moves are not a sequence</summary>
      MAX_STEP = 250;
      /// <summary>A move longer than this (radians, on either axis) is a jump: it is not drawn in between</summary>
      MAX_ANGLE = 0.5;
    /// <summary>Knows nothing</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Gives the time of the frame: all the questions of one frame get the same answer</summary>
    procedure BeginFrame(AMilliseconds: Cardinal);
    /// <summary>Where the target AKey is now (it is never read, only compared)</summary>
    procedure Observe(AKey: Pointer; ALongitude, ALatitude: Double);
    /// <summary>Forgets the targets that were not told since BeginFrame</summary>
    procedure EndFrame;
    /// <summary>
    ///   Where to draw the target: ALongitude and ALatitude are where it is, and they become where it is drawn. A
    ///   target that was never told stays where it is
    /// </summary>
    procedure Position(AKey: Pointer; var ALongitude, ALatitude: Double);
    /// <summary>True while a target is drawn between two places</summary>
    function Moving: Boolean;
    /// <summary>
    ///   True when a target known before was told in another place since BeginFrame, a jump too: what was drawn for
    ///   it before this frame is out of date
    /// </summary>
    function Moved: Boolean;
    /// <summary>How many targets are known</summary>
    function Count: Integer;
  strict private
    FFlights: TDictionary<Pointer, TFlight>;
    FNow: Cardinal;
    FFrame: Cardinal;
    FMoved: Boolean;
    function Fraction(const AFlight: TFlight): Double;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeGlide;

constructor TXcomFlightSmoother.Create;
begin
  inherited Create;
  FFlights := TDictionary<Pointer, TFlight>.Create;
end;

destructor TXcomFlightSmoother.Destroy;
begin
  FFlights.Free;
  inherited Destroy;
end;

{$Q-}
{$R-}
// the milliseconds wrap around as the ones of SDL: the difference is right also across the wrap; the number of the
// frame wraps too, and is only compared for equality
procedure TXcomFlightSmoother.BeginFrame(AMilliseconds: Cardinal);
begin
  FNow := AMilliseconds;
  Inc(FFrame);
  FMoved := False;
end;

function TXcomFlightSmoother.Fraction(const AFlight: TFlight): Double;
var
  LElapsed: Cardinal;
begin
  LElapsed := FNow - AFlight.StartedAt;
  if (AFlight.Duration = 0) or (LElapsed >= AFlight.Duration) then
    Result := 1
  else
    Result := LElapsed / AFlight.Duration;
end;

procedure TXcomFlightSmoother.Observe(AKey: Pointer; ALongitude, ALatitude: Double);
var
  LFlight: TFlight;
  LSince: Cardinal;
  LLongitude: Double;
  LLatitude: Double;
begin
  if not FFlights.TryGetValue(AKey, LFlight) then
  begin
    LFlight.FromLongitude := ALongitude;
    LFlight.FromLatitude := ALatitude;
    LFlight.ToLongitude := ALongitude;
    LFlight.ToLatitude := ALatitude;
    LFlight.StartedAt := FNow;
    LFlight.Duration := 0;
  end
  else if (LFlight.ToLongitude <> ALongitude) or (LFlight.ToLatitude <> ALatitude) then
  begin
    FMoved := True;
    // the new move starts where the target is drawn now
    LLongitude := LFlight.ToLongitude;
    LLatitude := LFlight.ToLatitude;
    Position(AKey, LLongitude, LLatitude);
    LSince := FNow - LFlight.StartedAt;
    if (Abs(TXcomGlobeGlide.ShortestTurn(ALongitude - LLongitude)) > MAX_ANGLE)
      or (Abs(ALatitude - LLatitude) > MAX_ANGLE) then
    begin
      LLongitude := ALongitude;
      LLatitude := ALatitude;
      LFlight.Duration := 0;
    end
    else if (LFlight.Duration = 0) or (LSince > MAX_STEP) then
      LFlight.Duration := DEFAULT_STEP
    else
      LFlight.Duration := Cardinal(EnsureRange(Integer(LSince), MIN_STEP, MAX_STEP));
    LFlight.FromLongitude := LLongitude;
    LFlight.FromLatitude := LLatitude;
    LFlight.ToLongitude := ALongitude;
    LFlight.ToLatitude := ALatitude;
    LFlight.StartedAt := FNow;
  end;
  LFlight.Frame := FFrame;
  FFlights.AddOrSetValue(AKey, LFlight);
end;

procedure TXcomFlightSmoother.EndFrame;
var
  LGone: TList<Pointer>;
  LPair: TPair<Pointer, TFlight>;
  LKey: Pointer;
begin
  LGone := TList<Pointer>.Create;
  try
    for LPair in FFlights do
      if LPair.Value.Frame <> FFrame then
        LGone.Add(LPair.Key);
    for LKey in LGone do
      FFlights.Remove(LKey);
  finally
    LGone.Free;
  end;
end;

procedure TXcomFlightSmoother.Position(AKey: Pointer; var ALongitude, ALatitude: Double);
var
  LFlight: TFlight;
  LFraction: Double;
begin
  if not FFlights.TryGetValue(AKey, LFlight) then
    Exit;
  LFraction := Fraction(LFlight);
  if LFraction >= 1 then
  begin
    ALongitude := LFlight.ToLongitude;
    ALatitude := LFlight.ToLatitude;
    Exit;
  end;
  ALongitude := LFlight.FromLongitude + TXcomGlobeGlide.ShortestTurn(LFlight.ToLongitude - LFlight.FromLongitude) *
    LFraction;
  ALatitude := LFlight.FromLatitude + (LFlight.ToLatitude - LFlight.FromLatitude) * LFraction;
end;

function TXcomFlightSmoother.Moving: Boolean;
var
  LFlight: TFlight;
begin
  Result := False;
  for LFlight in FFlights.Values do
    if (Fraction(LFlight) < 1) and ((LFlight.FromLongitude <> LFlight.ToLongitude)
      or (LFlight.FromLatitude <> LFlight.ToLatitude)) then
      Exit(True);
end;

function TXcomFlightSmoother.Moved: Boolean;
begin
  Result := FMoved;
end;

function TXcomFlightSmoother.Count: Integer;
begin
  Result := FFlights.Count;
end;

end.
