{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the models of the entities of the map       }
{                                                                              }
{  Follows the keys that idEntity::Spawn, idActor::SetupHead and               }
{  idGameEdit::ParseSpawnArgsToRenderEntity read (game\Entity.cpp, Actor.cpp,  }
{  Game_local.cpp, id Software). Based on the Doom 3 GPL Source Code (id       }
{  Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media         }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt).                          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.EntityModels;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Intf, DelphiDoom.Scanner.IdDict, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Entity, DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.SceneBuilder,
  DelphiDoom.Doom3.View.MapEntities, DelphiDoom.Doom3.View.Placement, DelphiDoom.Doom3.View.ModelDefs,
  DelphiDoom.Doom3.View.ModelLibrary, DelphiDoom.Doom3.View.Model, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.View.Types;

type
  /// <summary>
  ///   Puts into the scene the model files of the entities of the map, which the .proc file does not have: characters
  ///   (with their head) in the reference pose, and the static .ase and .lwo models. Hidden entities are left out,
  ///   and the inline ones (already part of the .proc). No animation and no attachment but the head
  /// </summary>
  TD3ViewEntityModels = class
  strict private
    FDecls: IDeclFinder;
    FModelDefs: TD3ViewModelDefs;
    FLibrary: TD3ViewModelLibrary;
    FPrint: TD3OutputProc;
    FModelCount: Integer;
    FHeadCount: Integer;
    FFailureCount: Integer;
    function EntityDef(const AEntity: TMapEntity): TIdDict;
    class function ValueOf(const AEntity: TMapEntity; const ADef: TIdDict; const AKey: AnsiString): string; static;
    function Skinned(const AMaterial: AnsiString; const ASkin: string): AnsiString;
    function TryAdd(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder; const AName, ASkin: string;
      const APlacement: TD3ViewPlacement; out AInfo: TD3ViewModelInfo; out AModel: TD3ViewModel): Boolean;
    procedure AddEntity(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder; const AEntity: TMapEntity;
      const APlacement: TD3ViewPlacement);
  public
    /// <summary>Nothing is owned; <c>APrint</c> takes the warnings and may be nil</summary>
    constructor Create(const ADecls: IDeclFinder; const AModelDefs: TD3ViewModelDefs;
      const ALibrary: TD3ViewModelLibrary; const APrint: TD3OutputProc);
    /// <summary>Adds the models of the entities of the map, which may be nil</summary>
    procedure AddTo(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder; const AMap: TMapFile;
      const AEntities: TD3ViewMapEntities);
    /// <summary>The entities that got a model</summary>
    property ModelCount: Integer read FModelCount;
    /// <summary>The heads of the characters</summary>
    property HeadCount: Integer read FHeadCount;
    /// <summary>The models that could not be drawn</summary>
    property FailureCount: Integer read FFailureCount;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.EntityDef, DelphiDoom.Decl.Skin, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MapFile.Proc.Surface;

const
  SModelFailed = 'model %s of %s: %s';
  SNoHeadJoint = 'joint "%s" of the head of %s not found';

constructor TD3ViewEntityModels.Create(const ADecls: IDeclFinder; const AModelDefs: TD3ViewModelDefs;
  const ALibrary: TD3ViewModelLibrary; const APrint: TD3OutputProc);
begin
  inherited Create;
  if not Assigned(ADecls) then
    raise EArgumentNilException.Create('ADecls');
  if not Assigned(AModelDefs) then
    raise EArgumentNilException.Create('AModelDefs');
  if not Assigned(ALibrary) then
    raise EArgumentNilException.Create('ALibrary');
  FDecls := ADecls;
  FModelDefs := AModelDefs;
  FLibrary := ALibrary;
  FPrint := APrint;
end;

function TD3ViewEntityModels.EntityDef(const AEntity: TMapEntity): TIdDict;
var
  LDef: IDeclEntityDef;
begin
  Result := nil;
  if Supports(FDecls.FindType(DECL_ENTITYDEF, AEntity.Epairs.GetString('classname'), False), IDeclEntityDef, LDef) then
    Result := LDef.GetDict;
end;

class function TD3ViewEntityModels.ValueOf(const AEntity: TMapEntity; const ADef: TIdDict;
  const AKey: AnsiString): string;
begin
  Result := string(AEntity.Epairs.GetString(AKey));
  if (Result = '') and Assigned(ADef) then
    Result := string(ADef.GetString(AKey));
end;

function TD3ViewEntityModels.Skinned(const AMaterial: AnsiString; const ASkin: string): AnsiString;
var
  LSkin: IDeclSkin;
  LMaterial: IDecl;
begin
  Result := AMaterial;
  if (ASkin = '') or not Supports(FDecls.FindType(DECL_SKIN, AnsiString(ASkin), False), IDeclSkin, LSkin) then
    Exit;
  LMaterial := LSkin.RemapShaderBySkin(FDecls.FindType(DECL_MATERIAL, AMaterial));
  if Assigned(LMaterial) then
    Result := LMaterial.GetName;
end;

function TD3ViewEntityModels.TryAdd(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder;
  const AName, ASkin: string; const APlacement: TD3ViewPlacement; out AInfo: TD3ViewModelInfo;
  out AModel: TD3ViewModel): Boolean;
var
  LSurface: TProcSurface;
  LPlacement: TD3ViewPlacement;
  LSkin: string;
begin
  AModel := nil;
  if not FModelDefs.TryResolve(AName, AInfo) then
    Exit(False);
  AModel := FLibrary.Find(AInfo.MeshPath);
  if not Assigned(AModel) then
    Exit(False);
  LSkin := ASkin;
  if LSkin = '' then
    LSkin := AInfo.Skin;
  LPlacement := APlacement;
  LPlacement.Origin := APlacement.Apply(AInfo.Offset);
  for LSurface in AModel.Surfaces do
    ABuilder.AddSurface(AScene, LSurface, LPlacement, Skinned(LSurface.Material, LSkin));
  Result := True;
end;

procedure TD3ViewEntityModels.AddEntity(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder;
  const AEntity: TMapEntity; const APlacement: TD3ViewPlacement);
var
  LDef: TIdDict;
  LName: string;
  LHead: string;
  LInfo: TD3ViewModelInfo;
  LHeadInfo: TD3ViewModelInfo;
  LModel: TD3ViewModel;
  LHeadModel: TD3ViewModel;
  LJoint: TIdVec3;
  LPlacement: TD3ViewPlacement;
begin
  LDef := EntityDef(AEntity);
  if (ValueOf(AEntity, LDef, 'hide') = '1') or (ValueOf(AEntity, LDef, 'inline') = '1') then
    Exit;
  LName := ValueOf(AEntity, LDef, 'model');
  if not TryAdd(AScene, ABuilder, LName, ValueOf(AEntity, LDef, 'skin'), APlacement, LInfo, LModel) then
  begin
    // a model file that is not there; the other names are brushes of the .proc file
    if TD3ViewModelDefs.IsModelFile(LName) then
      Inc(FFailureCount);
    Exit;
  end;
  Inc(FModelCount);
  LHead := ValueOf(AEntity, LDef, 'def_head');
  if LHead = '' then
    Exit;
  if not LModel.TryGetJoint(ValueOf(AEntity, LDef, 'head_joint'), LJoint) then
  begin
    if Assigned(FPrint) then
      FPrint(Format(SNoHeadJoint, [ValueOf(AEntity, LDef, 'head_joint'), LName]));
    Exit;
  end;
  // idActor::SetupHead: at the joint, with the axes of the body
  LPlacement := APlacement;
  LPlacement.Origin := APlacement.Apply(LJoint + LInfo.Offset);
  if TryAdd(AScene, ABuilder, LHead, '', LPlacement, LHeadInfo, LHeadModel) then
    Inc(FHeadCount);
end;

procedure TD3ViewEntityModels.AddTo(const AScene: TD3ViewScene; const ABuilder: TD3ViewSceneBuilder;
  const AMap: TMapFile; const AEntities: TD3ViewMapEntities);
var
  LIndex: Integer;
  LEntity: TMapEntity;
begin
  if not Assigned(AMap) then
    Exit;
  // the first entity is the world
  for LIndex := 1 to AMap.GetNumEntities - 1 do
  begin
    LEntity := AMap.GetEntity(LIndex);
    try
      AddEntity(AScene, ABuilder, LEntity, AEntities.PlacementOf(LEntity));
    except
      // one damaged model must not stop the level: it is reported and the others are drawn
      on E: Exception do
      begin
        Inc(FFailureCount);
        if Assigned(FPrint) then
          FPrint(Format(SModelFailed, [string(LEntity.Epairs.GetString('model')),
            string(LEntity.Epairs.GetString('name')), E.Message]));
      end;
    end;
  end;
end;

end.
