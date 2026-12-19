{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the light scale of a view                      }
{                                                                              }
{  Port of RB_DetermineLightScale (tr_render.cpp) of the Doom 3 GPL Source     }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightScale;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.View.Types;

const
  /// <summary>tr.backEndRendererMaxLight of the ARB2 path (RenderSystem.cpp)</summary>
  D3_ARB2_MAX_LIGHT = 999;

type
  /// <summary>RB_DetermineLightScale: how much overbrighting the backend does in a view</summary>
  TD3LightScale = class sealed
  public
    type
      /// <summary>The scales of a view</summary>
      TScales = record
        /// <summary>backEnd.lightScale</summary>
        LightScale: Single;
        /// <summary>backEnd.overBright</summary>
        OverBright: Single;
        /// <summary>backEnd.pc.maxLightValue: the largest light color times r_lightScale, at least 1</summary>
        MaxLightValue: Single;
      end;
  public
    /// <summary>
    ///   The scales from the largest color component (r_lightScale times the register) of the stages of every light
    ///   with interactions, against AMaxLight (tr.backEndRendererMaxLight)
    /// </summary>
    class function Determine(const AView: TD3BackendView; const ALightScale, AMaxLight: Single): TScales; static;
  end;

implementation

{ TD3LightScale }

class function TD3LightScale.Determine(const AView: TD3BackendView; const ALightScale,
  AMaxLight: Single): TScales;
var
  LMax: Single;
  LValue: Single;
  LLight: TD3BackendLight;
  LStage, LComponent: Integer;
begin
  // if there are no lights, this will remain at 1.0, so GUI-only
  // rendering will not lose any bits of precision
  LMax := 1.0;

  for LLight in AView.Lights do
  begin
    // lights with no surfaces or shaderparms may still be present for debug display
    if not LLight.HasInteractions then
      Continue;
    for LStage := 0 to LLight.Material.NumStages - 1 do
      for LComponent := 0 to 2 do
      begin
        LValue := ALightScale * LLight.ShaderRegisters[LLight.Material.Stage(LStage).ColorRegisters[LComponent]];
        if LValue > LMax then
          LMax := LValue;
      end;
  end;

  Result.MaxLightValue := LMax;
  if LMax <= AMaxLight then
  begin
    Result.LightScale := ALightScale;
    Result.OverBright := 1.0;
  end
  else
  begin
    Result.LightScale := ALightScale * AMaxLight / LMax;
    Result.OverBright := LMax / AMaxLight;
  end;
end;

end.
