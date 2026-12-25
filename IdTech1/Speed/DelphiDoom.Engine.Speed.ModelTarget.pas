{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the OpenGL calls of a 3D model of Speed Haste          }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.ModelTarget;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.I3dRenderTarget.Intf,
  DelphiDoom.Engine.Models.Renderer,
  DelphiDoom.Engine.Speed.ModelTextures;

type
  /// <summary>
  ///   Where TI3dModelRenderer draws an I3D model in the engine: the calls of IModelRenderer are the OpenGL
  ///   calls of TEngineModelRenderer, the textures of the model are the textures of the GPU of a
  ///   TEngineSpeedModelTextures (the old RenderGL called glEnable, glDisable and glBindTexture itself)
  /// </summary>
  TEngineSpeedModelTarget = class(TEngineModelRenderer, II3dRenderTarget)
  strict private
    FTextures: TEngineSpeedModelTextures;
    FResetTextureCache: TProc;
  public
    /// <summary>
    ///   Keeps the textures (not owned: the model frees them after this target) and what makes the engine
    ///   forget the texture it bound last (gld_ResetLastTexture). EArgumentNilException when one is nil.
    /// </summary>
    constructor Create(const ATextures: TEngineSpeedModelTextures; const AResetTextureCache: TProc);
    /// <summary>glEnable or glDisable of GL_TEXTURE_2D</summary>
    procedure SetTexturing(const AEnabled: Boolean);
    /// <summary>glBindTexture of the texture of the GPU of the texture AIndex of the model</summary>
    procedure BindTexture(const ATextureIndex: Integer);
    /// <summary>The engine forgets its last texture (the end of the old RenderGL)</summary>
    procedure ResetTextureCache;
  end;

implementation

uses
  dglOpenGL;

resourcestring
  SSpeedModelTargetNilTextures = 'ATextures';
  SSpeedModelTargetNilReset = 'AResetTextureCache';

{ TEngineSpeedModelTarget }

constructor TEngineSpeedModelTarget.Create(const ATextures: TEngineSpeedModelTextures;
  const AResetTextureCache: TProc);
begin
  inherited Create;
  if not Assigned(ATextures) then
    raise EArgumentNilException.Create(SSpeedModelTargetNilTextures);
  if not Assigned(AResetTextureCache) then
    raise EArgumentNilException.Create(SSpeedModelTargetNilReset);
  FTextures := ATextures;
  FResetTextureCache := AResetTextureCache;
end;

procedure TEngineSpeedModelTarget.SetTexturing(const AEnabled: Boolean);
begin
  if AEnabled then
    glEnable(GL_TEXTURE_2D)
  else
    glDisable(GL_TEXTURE_2D);
end;

procedure TEngineSpeedModelTarget.BindTexture(const ATextureIndex: Integer);
begin
  glBindTexture(GL_TEXTURE_2D, FTextures.Name(ATextureIndex));
end;

procedure TEngineSpeedModelTarget.ResetTextureCache;
begin
  FResetTextureCache();
end;

end.
