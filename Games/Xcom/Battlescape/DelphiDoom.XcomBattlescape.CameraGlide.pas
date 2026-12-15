{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the glide of the camera when }
{  it is centered on a position: a jump becomes a short scroll (issue 208)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.CameraGlide;

interface

type
  /// <summary>
  ///   The camera of the battle centers on a unit with a jump of its offset. This remembers the jumps it is told
  ///   and says, for the time of each frame, how far the picture is still drawn from the real offset of the camera:
  ///   the distance shrinks to nothing in a short time, so the picture scrolls to the new place. It only reads what
  ///   it is told: the camera (and so the picking of the tiles and every decision of the battle) is not changed.
  ///   A second jump while the first is under way adds to what is left; jumps that follow each other (a unit that
  ///   walks, the camera following it) get the time between them, so that the scroll does not stop in between
  /// </summary>
  TXcomCameraGlide = class
  public
    const
      /// <summary>Time of a scroll that does not follow another one (milliseconds)</summary>
      DEFAULT_DURATION = 150;
      /// <summary>The shortest scroll</summary>
      MIN_DURATION = 60;
      /// <summary>The longest scroll, and the time between two jumps after which they are not a sequence</summary>
      MAX_DURATION = 250;
      /// <summary>A jump farther than this (pixels, on either axis) is not scrolled: it stays a jump</summary>
      MAX_DISTANCE = 640;
    /// <summary>Nothing to scroll</summary>
    constructor Create;
    /// <summary>Gives the time of the frame: all the questions of one frame get the same answer</summary>
    procedure BeginFrame(AMilliseconds: Cardinal);
    /// <summary>
    ///   The camera jumped: ADeltaX and ADeltaY are the old offset minus the new one (where the picture was
    ///   drawn, seen from where it is now). It is taken into account at the next BeginFrame
    /// </summary>
    procedure Jump(ADeltaX, ADeltaY: Integer);
    /// <summary>The distance still to scroll at the time of the frame (add it to the offset of the camera)</summary>
    procedure Remaining(out ADeltaX, ADeltaY: Integer);
    /// <summary>True while there is something left to scroll</summary>
    function Active: Boolean;
    /// <summary>Forgets everything: the picture is where the camera is</summary>
    procedure Reset;
  strict private
    FNow: Cardinal;
    FStartedAt: Cardinal;
    FDuration: Cardinal;
    FStartX: Integer;
    FStartY: Integer;
    FHasStarted: Boolean;
    FPendingX: Integer;
    FPendingY: Integer;
    FPending: Boolean;
    FSnap: Boolean;
    procedure Start;
  end;

implementation

uses
  System.Math;

constructor TXcomCameraGlide.Create;
begin
  inherited Create;
end;

procedure TXcomCameraGlide.Reset;
begin
  FStartX := 0;
  FStartY := 0;
  FPendingX := 0;
  FPendingY := 0;
  FPending := False;
  FSnap := False;
  FHasStarted := False;
end;

procedure TXcomCameraGlide.Jump(ADeltaX, ADeltaY: Integer);
begin
  FPendingX := FPendingX + ADeltaX;
  FPendingY := FPendingY + ADeltaY;
  FPending := True;
  if (Abs(FPendingX) > MAX_DISTANCE) or (Abs(FPendingY) > MAX_DISTANCE) then
    FSnap := True;
end;

{$Q-}
{$R-}
// the milliseconds wrap around as the ones of SDL: the difference is right also across the wrap
procedure TXcomCameraGlide.BeginFrame(AMilliseconds: Cardinal);
begin
  FNow := AMilliseconds;
  if FPending then
    Start;
end;

procedure TXcomCameraGlide.Start;
var
  LLeftX: Integer;
  LLeftY: Integer;
  LSince: Cardinal;
begin
  Remaining(LLeftX, LLeftY);
  if FSnap then
  begin
    FStartX := 0;
    FStartY := 0;
    FHasStarted := False;
  end
  else
  begin
    LSince := FNow - FStartedAt;
    if FHasStarted and (LSince <= MAX_DURATION) then
      FDuration := Cardinal(EnsureRange(Integer(LSince), MIN_DURATION, MAX_DURATION))
    else
      FDuration := DEFAULT_DURATION;
    FStartX := LLeftX + FPendingX;
    FStartY := LLeftY + FPendingY;
    FStartedAt := FNow;
    FHasStarted := True;
  end;
  FPendingX := 0;
  FPendingY := 0;
  FPending := False;
  FSnap := False;
end;

procedure TXcomCameraGlide.Remaining(out ADeltaX, ADeltaY: Integer);
var
  LElapsed: Cardinal;
begin
  ADeltaX := 0;
  ADeltaY := 0;
  if ((FStartX = 0) and (FStartY = 0)) or (FDuration = 0) then
    Exit;
  LElapsed := FNow - FStartedAt;
  if LElapsed >= FDuration then
    Exit;
  ADeltaX := Integer(Int64(FStartX) * Int64(FDuration - LElapsed) div Int64(FDuration));
  ADeltaY := Integer(Int64(FStartY) * Int64(FDuration - LElapsed) div Int64(FDuration));
end;

function TXcomCameraGlide.Active: Boolean;
var
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  Remaining(LDeltaX, LDeltaY);
  Result := (LDeltaX <> 0) or (LDeltaY <> 0);
end;

end.
