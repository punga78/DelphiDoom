{******************************************************************************}
{                                                                              }
{  DelphiDoom: test shim of DelphiDoom.Engine.GlScene.SpritePainter for the per-game OpenGL scene tests}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// Stands in for IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlScene.SpritePainter.pas in DelphiDoom.Tests.OpenGl.<Game> only: the class has only the BeginFrame the frame calls.
unit DelphiDoom.Engine.GlScene.SpritePainter;

interface

uses
  d_delphi;

type
  /// <summary>Only the call the frame makes at its start: a line of EventLog</summary>
  TEngineGlSceneSpritePainter = class(TObject)
  public
    /// <summary>
    /// Writes in EventLog that the frame started the sprite painter, with the bit pattern of the yaw.
    /// </summary>
    procedure BeginFrame(const AInverseYaw: float);
  end;

implementation

uses
  System.SysUtils;

function FloatBits(const AValue: Single): string;
begin
  Result := IntToHex(PCardinal(@AValue)^, 8);
end;

procedure TEngineGlSceneSpritePainter.BeginFrame(const AInverseYaw: float);
begin
  ShimEvent('SpritePainter.BeginFrame ' + FloatBits(AInverseYaw));
end;

end.
