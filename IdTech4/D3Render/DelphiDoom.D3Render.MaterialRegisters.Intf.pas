{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the registers of a material (contract)    }
{                                                                              }
{  What the frontend asks of a material with expressions to give every draw    }
{  surface and every light of a view its registers (drawSurf_t and            }
{  viewLight_t shaderRegisters). Written for the repository.                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.MaterialRegisters.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   The registers of a material (idMaterial::EvaluateRegisters with the parameters of an entity or a light, the
  ///   time and the globals of a view; the sound amplitude is 0: the world has no sound emitters). A material that
  ///   implements it is evaluated for every surface: as in the original, no register is ever constant
  ///   (registersAreConstant is never set, IdTech4\Decl)
  /// </summary>
  ID3RenderMaterialRegisters = interface
    ['{8E3C1B57-4A20-4F96-B7D1-6C5A02E9F318}']
    /// <summary>The registers evaluated with the parameters at the time in seconds; empty with no registers</summary>
    function EvaluateRegisters(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single): TArray<Single>;
    /// <summary>
    ///   The parameters a surface gets from this material as its reference shader (R_AddDrawSurf): the parameters
    ///   given, with 0, 1 and 2 replaced by the colour registers of the first stage. A material with no stage or no
    ///   registers gives the parameters back
    /// </summary>
    function ReferenceShaderParms(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single): TD3ShaderParms;
    /// <summary>
    ///   The registers of a light material as R_AddLightSurfaces leaves them in the view light, and whether it adds
    ///   light: for a light that is neither a fog nor a blend light, the stages are tested in order (a failed
    ///   condition is skipped), their colours below 0.001 set to 0, up to the first with a colour above 0; false if
    ///   there is none. A fog or blend light is not tested (true)
    /// </summary>
    function EvaluateLightRegisters(const AShaderParms: TD3ShaderParms; const AGlobalParms: TD3GlobalShaderParms;
      const ATime: Single; out ARegisters: TArray<Single>): Boolean;
  end;

implementation

end.
