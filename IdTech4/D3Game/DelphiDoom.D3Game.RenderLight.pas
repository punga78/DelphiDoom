{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the parameters of a light                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Light.cpp                                }
{  (idGameEdit::ParseSpawnArgsToRenderLight, the renderLight_t it fills).      }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.RenderLight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types;

type
  /// <summary>
  ///   The part of <c>renderLight_t</c> that the game reads from the spawn arguments. The material is only its name
  ///   and the rotation (<c>light_rotation</c>, <c>rotation</c>, <c>angle</c>) is not read: nothing renders it.
  /// </summary>
  TD3RenderLight = record
    /// <summary><c>light_origin</c>, else <c>origin</c></summary>
    Origin: TIdVec3;
    /// <summary>No <c>light_target</c>, <c>light_up</c> and <c>light_right</c></summary>
    PointLight: Boolean;
    /// <summary>The projection of a projected light: target, up, right, start and end</summary>
    Target, Up, Right, StartPoint, EndPoint: TIdVec3;
    /// <summary>The centre and the radius of a point light</summary>
    Center, Radius: TIdVec3;
    /// <summary>The parameters of the shader: colour, time scale, time offset, mode...</summary>
    ShaderParms: array[0..D3_MAX_SHADER_PARMS - 1] of Single;
    /// <summary><c>noshadows</c>, <c>nospecular</c>, <c>parallel</c></summary>
    NoShadows, NoSpecular, Parallel: Boolean;
    /// <summary>The name of the material of <c>texture</c></summary>
    Shader: AnsiString;
    /// <summary>
    ///   <c>ATime</c> is the game time that starts the shader of a light with no <c>shaderParm4</c>.
    ///   <c>ABadTargetInfo</c> is True for a light with only some of target, up and right: the rest is then left zero
    ///   (the colour too), as in the original.
    /// </summary>
    class function Parse(const AArgs: TIdDict; const ATime: Integer;
      out ABadTargetInfo: Boolean): TD3RenderLight; static;
  end;

implementation

class function TD3RenderLight.Parse(const AArgs: TIdDict; const ATime: Integer;
  out ABadTargetInfo: Boolean): TD3RenderLight;
var
  LGotTarget, LGotUp, LGotRight: Boolean;
  LRadius, LSeconds: Single;
  LColor: TIdVec3;
begin
  Result := Default(TD3RenderLight);

  if not AArgs.GetVector('light_origin', '', Result.Origin) then
    AArgs.GetVector('origin', '', Result.Origin);

  LGotTarget := AArgs.GetVector('light_target', '', Result.Target);
  LGotUp := AArgs.GetVector('light_up', '', Result.Up);
  LGotRight := AArgs.GetVector('light_right', '', Result.Right);
  AArgs.GetVector('light_start', '0 0 0', Result.StartPoint);
  if not AArgs.GetVector('light_end', '', Result.EndPoint) then
    Result.EndPoint := Result.Target;

  // we should have all of the target/right/up or none of them
  ABadTargetInfo := (LGotTarget or LGotUp or LGotRight) <> (LGotTarget and LGotUp and LGotRight);
  if ABadTargetInfo then
    Exit;

  if not LGotTarget then
  begin
    Result.PointLight := True;
    // allow an optional relative center of light and shadow offset
    AArgs.GetVector('light_center', '0 0 0', Result.Center);
    if not AArgs.GetVector('light_radius', '300 300 300', Result.Radius) then
    begin
      AArgs.GetFloat('light', '300', LRadius);
      Result.Radius := TIdVec3.Create(LRadius, LRadius, LRadius);
    end;
  end;

  AArgs.GetVector('_color', '1 1 1', LColor);
  Result.ShaderParms[D3_SHADERPARM_RED] := LColor.X;
  Result.ShaderParms[D3_SHADERPARM_GREEN] := LColor.Y;
  Result.ShaderParms[D3_SHADERPARM_BLUE] := LColor.Z;
  // parameter 3 is the time scale of the shader
  AArgs.GetFloat('shaderParm3', '1', Result.ShaderParms[D3_SHADERPARM_ALPHA]);
  if not AArgs.GetFloat('shaderParm4', '0', Result.ShaderParms[D3_SHADERPARM_TIMEOFFSET]) then
  begin
    // offset the start time of the shader to sync it to the game time
    LSeconds := ATime * D3_MS2SEC;
    Result.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := -LSeconds;
  end;

  AArgs.GetFloat('shaderParm5', '0', Result.ShaderParms[5]);
  AArgs.GetFloat('shaderParm6', '0', Result.ShaderParms[6]);
  AArgs.GetFloat('shaderParm7', '0', Result.ShaderParms[D3_SHADERPARM_MODE]);
  Result.NoShadows := AArgs.GetBool('noshadows', '0');
  Result.NoSpecular := AArgs.GetBool('nospecular', '0');
  Result.Parallel := AArgs.GetBool('parallel', '0');
  Result.Shader := AArgs.GetString('texture', 'lights/squarelight1');
end;

end.
