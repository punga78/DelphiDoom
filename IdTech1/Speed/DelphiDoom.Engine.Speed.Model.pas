{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a 3D model of Speed Haste in the OpenGL renderer       }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of TI3DModel (OPENGL/mdl_i3d.pas of the fork) and of RenderGL and      }
{  RenderGLEx of TI3DModelLoader (OPENGL/i3d_model.pas)                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.Model;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi,
  mdl_base,
  dglOpenGL,
  DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.I3d.Intf,
  DelphiDoom.Models.I3dModelRenderer.Intf, DelphiDoom.Models.I3dRenderTarget.Intf,
  DelphiDoom.Speed.Types, DelphiDoom.Speed.Intf, DelphiDoom.Speed.ModelAppearances.Intf,
  DelphiDoom.Engine.Speed.ModelTextures;

type
  /// <summary>
  ///   An I3D model of a MODELDEF entry as gl_models wants it (a TBaseModel): drawn with TI3dModelRenderer on
  ///   the OpenGL calls of TEngineSpeedModelTarget. A car of the race (DrawThing of a thing that the
  ///   appearances know) has its tires turned and its livery; the scenery and the other things are drawn as
  ///   the model is. The model has one frame: the frames of MODELDEF are ignored, as in the fork.
  /// </summary>
  TEngineSpeedModel = class(TBaseModel)
  strict private
    FModel: II3dModel;
    FRenderer: II3dModelRenderer;
    FPlacement: TModelPlacement;
    FMapCoefficient: Double;
    FAppearances: ISpeedModelAppearances;
    FTextures: TEngineSpeedModelTextures;
    FTarget: II3dRenderTarget;
    procedure Render(const ATires: TI3dTireState);
  public
    /// <summary>
    ///   Keeps the model (nil for a model that could not be read: it draws nothing), the renderer, the
    ///   placement in the units of OpenGL (the MODELDEF numbers divided by AMapCoefficient, the MAP_COEFF of
    ///   gl_defs), the appearances of the cars (nil: every thing is drawn as the model is), the PNG textures of
    ///   the data (nil: none), the internal format of the textures and what makes the engine forget its last
    ///   texture. EArgumentNilException when ARenderer, ATextureFormat or AResetTextureCache is nil.
    /// </summary>
    constructor CreateModel(const AModel: II3dModel; const ARenderer: II3dModelRenderer;
      const APlacement: TModelPlacement; const AMapCoefficient: Double;
      const AAppearances: ISpeedModelAppearances; const ATextureFiles: ISpeedTextureSource;
      const ATextureFormat: TFunc<GLint>; const AResetTextureCache: TProc);
    /// <summary>Frees the target, then the textures of the GPU</summary>
    destructor Destroy; override;
    /// <summary>Draws the model as it is (the frames are ignored: an I3D model has one)</summary>
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); override;
    /// <summary>Draws the model as it is</summary>
    procedure DrawSimple(const AFrm: integer); override;
    /// <summary>
    ///   Draws the model of the thing AThing (its mobj_t): a car of the race with the tires of its state and
    ///   the textures of its livery (the old RenderGLEx), turned by its drift, any other thing as DrawSimple
    /// </summary>
    procedure DrawThing(const AThing: Pointer; const AFrm: integer); override;
    /// <summary>The model that is drawn (nil when the file could not be read)</summary>
    property Model: II3dModel read FModel;
  end;

implementation

uses
  DelphiDoom.Models.I3d.TireAnimator,
  DelphiDoom.Engine.Speed.ModelTarget;

resourcestring
  SSpeedModelNilRenderer = 'ARenderer';

const
  /// <summary>No face is skipped (the old fselected was the face of the editor of the corrections)</summary>
  NO_SELECTED_FACE = -1;

{ TEngineSpeedModel }

constructor TEngineSpeedModel.CreateModel(const AModel: II3dModel; const ARenderer: II3dModelRenderer;
  const APlacement: TModelPlacement; const AMapCoefficient: Double;
  const AAppearances: ISpeedModelAppearances; const ATextureFiles: ISpeedTextureSource;
  const ATextureFormat: TFunc<GLint>; const AResetTextureCache: TProc);
begin
  inherited Create('', 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil);
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create(SSpeedModelNilRenderer);
  FModel := AModel;
  FRenderer := ARenderer;
  FPlacement := APlacement;
  FMapCoefficient := AMapCoefficient;
  FAppearances := AAppearances;
  FTextures := TEngineSpeedModelTextures.Create(AModel, ATextureFiles, ATextureFormat);
  FTarget := TEngineSpeedModelTarget.Create(FTextures, AResetTextureCache);
end;

destructor TEngineSpeedModel.Destroy;
begin
  // the target uses the textures: it goes first
  FTarget := nil;
  FTextures.Free;
  inherited Destroy;
end;

procedure TEngineSpeedModel.Render(const ATires: TI3dTireState);
begin
  if not Assigned(FModel) then
    Exit;
  FTextures.Prepare;
  FRenderer.Render(FModel, FTarget, FPlacement, NO_SELECTED_FACE, ATires);
end;

procedure TEngineSpeedModel.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
begin
  Render(Default(TI3dTireState));
end;

procedure TEngineSpeedModel.DrawSimple(const AFrm: integer);
begin
  Render(Default(TI3dTireState));
end;

procedure TEngineSpeedModel.DrawThing(const AThing: Pointer; const AFrm: integer);
var
  LAppearance: TSpeedModelAppearance;
begin
  if not Assigned(FModel) or not Assigned(FAppearances) or not FAppearances.TryGet(AThing, LAppearance) then
  begin
    DrawSimple(AFrm);
    Exit;
  end;
  // the fork turned the model by the angle of the thing plus the drift of the car (gld_DrawModels and
  // gld_DrawPlayerModel); the painter has already turned it by the angle, the drift is added here
  if LAppearance.DriftDegrees <> 0 then
  begin
    glPushMatrix;
    glRotatef(LAppearance.DriftDegrees, 0.0, 1.0, 0.0);
  end;
  FTextures.ApplyOverrides(LAppearance);
  try
    Render(TI3dTireAnimator.State(FModel, LAppearance.TireDistances, LAppearance.TireAngle, FPlacement.ScaleX,
      FMapCoefficient));
  finally
    FTextures.ClearOverrides;
    if LAppearance.DriftDegrees <> 0 then
      glPopMatrix;
  end;
end;

end.
