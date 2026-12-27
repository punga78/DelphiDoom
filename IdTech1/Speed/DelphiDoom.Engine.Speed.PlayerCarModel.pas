{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the car of the player in the OpenGL renderer           }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of gld_DrawPlayerModel (OPENGL/gl_render.pas of the fork): the player  }
{  seen from outside is the 3D model of the car chosen in the menu             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.PlayerCarModel;

{$I Doom32.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  d_delphi,
  mdl_base,
  DelphiDoom.Speed.Types, DelphiDoom.Speed.ModelAppearances.Intf;

type
  /// <summary>
  ///   The model of the states of the player (S_PLAY...) in the MODELDEF of Speed Haste. MODELDEF binds one model
  ///   to a state, but the car of the player is the one chosen in the menu: this model asks the appearances which
  ///   car the thing drives and draws the model of that car (Model3d of RACING_CAR_DATA) with its tires, livery
  ///   and drift. A thing that drives no car of the race (no race, a voodoo doll) draws nothing: the fork drew the
  ///   sprite of the player there, and Speed Haste has no sprite of the player
  /// </summary>
  TEngineSpeedPlayerCarModel = class(TBaseModel)
  strict private
    FAppearances: ISpeedModelAppearances;
    FCarModels: TFunc<string, TBaseModel>;
    FModels: TObjectDictionary<string, TBaseModel>;
    function ModelOf(const AName: string): TBaseModel;
  public
    /// <summary>
    ///   Keeps the appearances of the cars and what makes the model of a car from its file name (nil: the car has
    ///   no model). The models made are owned and freed with this one. EArgumentNilException when a service is nil.
    /// </summary>
    constructor CreateModel(const AAppearances: ISpeedModelAppearances; const ACarModels: TFunc<string, TBaseModel>);
    /// <summary>Frees the models of the cars</summary>
    destructor Destroy; override;
    /// <summary>Draws nothing: without the thing the car is not known</summary>
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); override;
    /// <summary>Draws nothing: without the thing the car is not known</summary>
    procedure DrawSimple(const AFrm: integer); override;
    /// <summary>Draws the model of the car that the thing AThing (the mobj_t of the player) drives</summary>
    procedure DrawThing(const AThing: Pointer; const AFrm: integer); override;
  end;

implementation

uses
  DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData;

resourcestring
  SSpeedPlayerCarNilAppearances = 'AAppearances';
  SSpeedPlayerCarNilModels = 'ACarModels';

{ TEngineSpeedPlayerCarModel }

constructor TEngineSpeedPlayerCarModel.CreateModel(const AAppearances: ISpeedModelAppearances;
  const ACarModels: TFunc<string, TBaseModel>);
begin
  inherited Create('', 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil);
  if not Assigned(AAppearances) then
    raise EArgumentNilException.Create(SSpeedPlayerCarNilAppearances);
  if not Assigned(ACarModels) then
    raise EArgumentNilException.Create(SSpeedPlayerCarNilModels);
  FAppearances := AAppearances;
  FCarModels := ACarModels;
  FModels := TObjectDictionary<string, TBaseModel>.Create([doOwnsValues]);
end;

destructor TEngineSpeedPlayerCarModel.Destroy;
begin
  FModels.Free;
  inherited Destroy;
end;

function TEngineSpeedPlayerCarModel.ModelOf(const AName: string): TBaseModel;
var
  LKey: string;
begin
  LKey := UpperCase(AName);
  if FModels.TryGetValue(LKey, Result) then
    Exit;
  // made once, also when it is nil (a car without model is not asked again)
  Result := FCarModels(LKey);
  FModels.Add(LKey, Result);
end;

procedure TEngineSpeedPlayerCarModel.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
begin
end;

procedure TEngineSpeedPlayerCarModel.DrawSimple(const AFrm: integer);
begin
end;

procedure TEngineSpeedPlayerCarModel.DrawThing(const AThing: Pointer; const AFrm: integer);
var
  LAppearance: TSpeedModelAppearance;
  LModel: TBaseModel;
begin
  if not FAppearances.TryGet(AThing, LAppearance) then
    Exit;
  if (LAppearance.Car < 0) or (LAppearance.Car >= RACING_CAR_COUNT) then
    Exit;
  LModel := ModelOf(RACING_CAR_DATA[LAppearance.Car].Model3d);
  if Assigned(LModel) then
    LModel.DrawThing(AThing, AFrm);
end;

end.
