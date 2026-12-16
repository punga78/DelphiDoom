{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the model files                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.ModelLibrary;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Models.Md5.Intf,
  DelphiDoom.Models.Static.Intf, DelphiDoom.Doom3.View.Model;

type
  /// <summary>
  ///   Reads the .md5mesh (reference pose), .ase and .lwo files of the game, each once. The readers are the ones of
  ///   <c>Framework\Formati\Models</c>
  /// </summary>
  TD3ViewModelLibrary = class
  strict private
    FFileSystem: IGameFileSystem;
    FModels: TObjectDictionary<string, TD3ViewModel>;
    function LoadFile(const APath: string; const AData: TBytes): TD3ViewModel;
    function LoadMd5(const APath: string; const AData: TBytes): TD3ViewModel;
    function FromStatic(const AModel: IStaticModel): TD3ViewModel;
  public
    /// <summary>Over a started file system; EArgumentNilException when nil</summary>
    constructor Create(const AFileSystem: IGameFileSystem);
    destructor Destroy; override;
    /// <summary>
    ///   The model of the file, owned by the library; nil when the file is not there or has another format. A damaged
    ///   file raises the first time it is asked and is nil afterwards
    /// </summary>
    function Find(const APath: string): TD3ViewModel;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.MapFile.Proc.Surface, DelphiDoom.MapFile.Proc.Types,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Md5.Factory, DelphiDoom.Models.Md5.JointMat,
  DelphiDoom.Models.Static.Factory, DelphiDoom.Models.Static.Types, DelphiDoom.Models.Static.Ase.Types,
  DelphiDoom.Models.Static.Triangles,
  DelphiDoom.D3Game.ModelPathResolver;

constructor TD3ViewModelLibrary.Create(const AFileSystem: IGameFileSystem);
begin
  inherited Create;
  if not Assigned(AFileSystem) then
    raise EArgumentNilException.Create('AFileSystem');
  FFileSystem := AFileSystem;
  FModels := TObjectDictionary<string, TD3ViewModel>.Create([doOwnsValues]);
end;

destructor TD3ViewModelLibrary.Destroy;
begin
  FModels.Free;
  inherited Destroy;
end;

function TD3ViewModelLibrary.Find(const APath: string): TD3ViewModel;
var
  LKey: string;
  LData: TBytes;
begin
  LKey := APath.Replace('\', '/').ToLower;
  if FModels.TryGetValue(LKey, Result) then
    Exit;
  // known as missing before it is read, so that a damaged file is reported once
  FModels.Add(LKey, nil);
  if FFileSystem.ReadFile(LKey, LData) then
  begin
    Result := LoadFile(LKey, LData);
    FModels.AddOrSetValue(LKey, Result);
  end;
end;

function TD3ViewModelLibrary.LoadFile(const APath: string; const AData: TBytes): TD3ViewModel;
var
  LExtension: string;
  LResolver: TStaticPathResolver;
begin
  Result := nil;
  LExtension := ExtractFileExt(APath);
  if LExtension = '.md5mesh' then
    Result := LoadMd5(APath, AData)
  else if LExtension = '.lwo' then
    Result := FromStatic(TStaticModelFactory.CreateLwoLoader.Load(AData, APath))
  else if LExtension = '.ase' then
  begin
    LResolver :=
      function(const ASource: AnsiString): AnsiString
      begin
        Result := TD3ModelPaths.RelativePath(ASource, nil);
      end;
    Result := FromStatic(TStaticModelFactory.CreateAseLoader(TStaticLoadOptions.Default, LResolver).Load(AData,
      APath));
  end;
end;

function TD3ViewModelLibrary.LoadMd5(const APath: string; const AData: TBytes): TD3ViewModel;
var
  LText: AnsiString;
  LModel: IMd5Model;
  LMesh: IMd5Mesh;
  LMatrices: TArray<TMd5JointMat>;
  LPositions: TArray<TIdVec3>;
  LVertices: TArray<TProcVertex>;
  LSurface: TProcSurface;
  LJoint: TIdVec3;
  LMeshIndex: Integer;
  LIndex: Integer;
begin
  LText := '';
  if Length(AData) > 0 then
    SetString(LText, PAnsiChar(@AData[0]), Length(AData));
  LModel := TMd5Factory.CreateModelParser.Parse(LText, AnsiString(APath));
  LMatrices := LModel.ReferenceMatrices;
  Result := TD3ViewModel.Create;
  try
    for LIndex := 0 to LModel.NumJoints - 1 do
    begin
      LJoint := LMatrices[LIndex].ToVec3;
      Result.AddJoint(string(LModel.Joints[LIndex].Name), TGeoVec3.Make(LJoint.X, LJoint.Y, LJoint.Z));
    end;
    for LMeshIndex := 0 to LModel.NumMeshes - 1 do
    begin
      LMesh := LModel.Meshes[LMeshIndex];
      LPositions := LMesh.TransformVerts(LMatrices);
      // the normals are derived by the renderer, which is not here: a flat colored mesh has one tone
      SetLength(LVertices, LMesh.NumVerts);
      for LIndex := 0 to LMesh.NumVerts - 1 do
      begin
        LVertices[LIndex] := Default(TProcVertex);
        LVertices[LIndex].Position := TGeoVec3.Make(LPositions[LIndex].X, LPositions[LIndex].Y, LPositions[LIndex].Z);
        LVertices[LIndex].S := LMesh.TexCoords[LIndex].X;
        LVertices[LIndex].T := LMesh.TexCoords[LIndex].Y;
      end;
      LSurface := TProcSurface.Create;
      LSurface.Material := LMesh.ShaderName;
      LSurface.Vertices := Copy(LVertices);
      LSurface.Indexes := LMesh.Triangles;
      Result.Surfaces.Add(LSurface);
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TD3ViewModelLibrary.FromStatic(const AModel: IStaticModel): TD3ViewModel;
var
  LSource: TStaticSurface;
  LVertex: TStaticDrawVert;
  LVertices: TArray<TProcVertex>;
  LSurface: TProcSurface;
  LSurfaceIndex: Integer;
  LIndex: Integer;
begin
  Result := TD3ViewModel.Create;
  try
    for LSurfaceIndex := 0 to AModel.NumSurfaces - 1 do
    begin
      LSource := AModel.Surfaces[LSurfaceIndex];
      if not LSource.HasGeometry then
        Continue;
      SetLength(LVertices, LSource.Triangles.NumVerts);
      for LIndex := 0 to LSource.Triangles.NumVerts - 1 do
      begin
        LVertex := LSource.Triangles.Verts[LIndex];
        LVertices[LIndex].Position := TGeoVec3.Make(LVertex.Xyz.X, LVertex.Xyz.Y, LVertex.Xyz.Z);
        LVertices[LIndex].S := LVertex.St.X;
        LVertices[LIndex].T := LVertex.St.Y;
        LVertices[LIndex].Normal := TGeoVec3.Make(LVertex.Normal.X, LVertex.Normal.Y, LVertex.Normal.Z);
      end;
      LSurface := TProcSurface.Create;
      LSurface.Material := LSource.MaterialName;
      LSurface.Vertices := Copy(LVertices);
      LSurface.Indexes := LSource.Triangles.Indexes;
      Result.Surfaces.Add(LSurface);
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
