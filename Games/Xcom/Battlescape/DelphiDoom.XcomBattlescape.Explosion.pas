{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - an explosion sprite          }
{  (Explosion) Derived from OpenXcom (the OpenXcom Developers), available      }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version; see Games\Xcom\Formats\README.md for the license of this     }
{  unit                                                                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattlescape.Explosion;

{$I DelphiDoom.XcomBattlescape.inc}

interface

uses
  DelphiDoom.XcomMod.MapBlock;

type
  /// <summary>
  ///   An animated sprite of an explosion, of a bullet hit or of a melee or psi hit, at a voxel (Explosion): the
  ///   map draws its current frame, the step that owns it advances it
  /// </summary>
  TXcomExplosion = class
  strict private
    FPosition: TXcomPosition;
    FCurrentFrame: Integer;
    FStartFrame: Integer;
    FFrameDelay: Integer;
    FBig: Boolean;
    FHit: Boolean;
  public
    const HIT_FRAMES = 4;
    const EXPLODE_FRAMES = 8;
    const BULLET_FRAMES = 10;
    /// <param name="APosition">The center in voxels</param>
    /// <param name="AStartFrame">The first frame: different explosions can start at different frames</param>
    /// <param name="AFrameDelay">The frames to wait before the first one is shown</param>
    /// <param name="ABig">A real explosion (true) or a bullet hit (false)</param>
    /// <param name="AHit">A melee or psi hit</param>
    /// <summary>Creates an explosion animation at the position with its first frame and frame delay.</summary>
    constructor Create(const APosition: TXcomPosition; AStartFrame, AFrameDelay: Integer; ABig, AHit: Boolean);
    /// <summary>animate: false when the animation is over</summary>
    function Animate: Boolean;
    /// <summary>getCurrentFrame: -1 while it waits</summary>
    function CurrentFrame: Integer;
    /// <summary>Position of the explosion.</summary>
    property Position: TXcomPosition read FPosition;
    /// <summary>True for a big explosion.</summary>
    property IsBig: Boolean read FBig;
    /// <summary>True when the explosion is drawn as a hit.</summary>
    property IsHit: Boolean read FHit;
  end;

implementation

{ TXcomExplosion }

constructor TXcomExplosion.Create(const APosition: TXcomPosition; AStartFrame, AFrameDelay: Integer; ABig,
  AHit: Boolean);
begin
  inherited Create;
  FPosition := APosition;
  FCurrentFrame := AStartFrame;
  FStartFrame := AStartFrame;
  FFrameDelay := AFrameDelay;
  FBig := ABig;
  FHit := AHit;
end;

function TXcomExplosion.Animate: Boolean;
begin
  if FFrameDelay > 0 then
  begin
    Dec(FFrameDelay);
    Exit(True);
  end;
  Inc(FCurrentFrame);
  Result := not ((FHit and (FCurrentFrame = FStartFrame + HIT_FRAMES)) or
    (FBig and (FCurrentFrame = FStartFrame + EXPLODE_FRAMES)) or
    ((not FBig) and (not FHit) and (FCurrentFrame = FStartFrame + BULLET_FRAMES)));
end;

function TXcomExplosion.CurrentFrame: Integer;
begin
  if FFrameDelay > 0 then
    Result := -1
  else
    Result := FCurrentFrame;
end;

end.
