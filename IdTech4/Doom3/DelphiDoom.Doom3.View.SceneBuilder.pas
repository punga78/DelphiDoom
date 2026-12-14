{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - from the .proc file to the scene            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.SceneBuilder;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.MapFile.Proc.Surface,
  DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.MapEntities,
  DelphiDoom.Doom3.View.MaterialPicker, DelphiDoom.Doom3.View.Placement;

type
  /// <summary>Gathers the surfaces of the models of a .proc file by material, each model where its entity is</summary>
  TD3ViewSceneBuilder = class
  strict private
    FPicker: TD3ViewMaterialPicker;
    FMaterials: TDictionary<string, TD3ViewMaterial>;
    function MaterialOf(const AName: AnsiString): TD3ViewMaterial;
  public
    /// <summary>Over the picker, which is not owned; EArgumentNilException when nil</summary>
    constructor Create(const APicker: TD3ViewMaterialPicker);
    destructor Destroy; override;
    /// <summary>The scene of the file; the caller owns it</summary>
    function Build(const AProc: TProcFile; const AEntities: TD3ViewMapEntities): TD3ViewScene;
    /// <summary>Adds a surface to the batch of the material, which may not be the one of the surface (a skin)</summary>
    procedure AddSurface(const AScene: TD3ViewScene; const ASurface: TProcSurface;
      const APlacement: TD3ViewPlacement; const AMaterial: AnsiString);
  end;

implementation

uses
  DelphiDoom.MapFile.Proc.Model, DelphiDoom.Doom3.View.Batch, DelphiDoom.Doom3.View.FlatColor;

constructor TD3ViewSceneBuilder.Create(const APicker: TD3ViewMaterialPicker);
begin
  inherited Create;
  if not Assigned(APicker) then
    raise EArgumentNilException.Create('APicker');
  FPicker := APicker;
  FMaterials := TDictionary<string, TD3ViewMaterial>.Create;
end;

destructor TD3ViewSceneBuilder.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3ViewSceneBuilder.MaterialOf(const AName: AnsiString): TD3ViewMaterial;
var
  LKey: string;
begin
  LKey := string(AName).ToLower;
  if not FMaterials.TryGetValue(LKey, Result) then
  begin
    Result := FPicker.Pick(AName);
    FMaterials.Add(LKey, Result);
  end;
end;

procedure TD3ViewSceneBuilder.AddSurface(const AScene: TD3ViewScene; const ASurface: TProcSurface;
  const APlacement: TD3ViewPlacement; const AMaterial: AnsiString);
var
  LMaterial: TD3ViewMaterial;
  LName: string;
  LBatch: TD3ViewBatch;
  LFirst: Integer;
begin
  LMaterial := MaterialOf(AMaterial);
  if not LMaterial.Visible then
    Exit;
  LName := string(AMaterial);
  LBatch := AScene.Find(LName);
  if not Assigned(LBatch) then
  begin
    LBatch := TD3ViewBatch.Create(LName, LMaterial, TD3ViewFlatColor.ForName(LName));
    AScene.Add(LBatch);
  end;
  LFirst := LBatch.VertexCount;
  LBatch.Append(ASurface, APlacement);
  AScene.Extend(LBatch, LFirst);
end;

function TD3ViewSceneBuilder.Build(const AProc: TProcFile; const AEntities: TD3ViewMapEntities): TD3ViewScene;
var
  LModel: TProcModel;
  LSurface: TProcSurface;
  LPlacement: TD3ViewPlacement;
begin
  Result := TD3ViewScene.Create;
  try
    for LModel in AProc.Models do
      for LPlacement in AEntities.PlacementsFor(string(LModel.Name)) do
        for LSurface in LModel.Surfaces do
          AddSurface(Result, LSurface, LPlacement, LSurface.Material);
  except
    Result.Free;
    raise;
  end;
end;

end.
