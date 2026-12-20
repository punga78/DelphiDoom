{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the shader passes and the fog     }
{                                                                              }
{  The cvars that RB_STD_DrawShaderPasses, RB_STD_T_RenderShaderPasses,        }
{  RB_STD_FogAllLights, RB_BlendLight and RB_STD_LightScale read (slice 6 of   }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderPassSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The cvars of the passes after the light loop, read at every call as the idCVar of the original
  /// </summary>
  ID3ShaderPassSettings = interface
    ['{5B9E0D27-3C41-4A86-9F17-D8A2E6C40B53}']
    /// <summary>r_skipAmbient (default false): a 3D view draws no shader pass (and no post process pass)</summary>
    function SkipAmbient: Boolean;
    /// <summary>r_skipPostProcess (default false): the surfaces from SS_POST_PROCESS on are not drawn</summary>
    function SkipPostProcess: Boolean;
    /// <summary>r_skipNewAmbient (default false): the stages with a vertex and fragment program are skipped</summary>
    function SkipNewAmbient: Boolean;
    /// <summary>r_skipFogLights (default false)</summary>
    function SkipFogLights: Boolean;
    /// <summary>r_skipBlendLights (default false)</summary>
    function SkipBlendLights: Boolean;
    /// <summary>r_skipLightScale (default false)</summary>
    function SkipLightScale: Boolean;
  end;

implementation

end.
