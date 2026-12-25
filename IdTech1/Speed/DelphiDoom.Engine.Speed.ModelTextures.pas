{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the OpenGL textures of a 3D model of Speed Haste       }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of TI3DModelLoader.CreateTexture (OPENGL/i3d_model.pas of the fork)    }
{  and of gld_RegisterI3DTexture (OPENGL/i3d_textures.pas)                     }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.ModelTextures;

{$I Doom32.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  dglOpenGL,
  DelphiDoom.Models.I3d.Intf, DelphiDoom.Speed.Types, DelphiDoom.Speed.Intf;

type
  /// <summary>
  ///   The textures of the GPU of one I3D model: the ones of the file, made the first time one is asked (the
  ///   context of OpenGL exists only when the scene is drawn) with the calls of the old CreateTexture, and the
  ///   textures of the livery of a car (PNG files of the data) that take the place of one of them for one draw.
  ///   It deletes every texture it made when it is freed.
  /// </summary>
  TEngineSpeedModelTextures = class
  strict private
    FModel: II3dModel;
    FFiles: ISpeedTextureSource;
    FTextureFormat: TFunc<GLint>;
    FNames: TArray<GLuint>;
    FOverrides: TArray<GLuint>;
    FFileTextures: TDictionary<string, GLuint>;
    FCreated: Boolean;
    procedure CreateModelTextures;
    function Upload(const AWidth, AHeight: Integer; const APixels: Pointer): GLuint;
    function FileTexture(const AFileName: string): GLuint;
  public
    /// <summary>
    ///   Keeps the model (nil: a model that could not be read, with no textures), the PNG files of the data
    ///   (nil when there are none) and the internal format of the textures (gl_tex_format, asked when a texture
    ///   is made). EArgumentNilException when ATextureFormat is nil.
    /// </summary>
    constructor Create(const AModel: II3dModel; const AFiles: ISpeedTextureSource;
      const ATextureFormat: TFunc<GLint>);
    /// <summary>Deletes the textures of the GPU that this object made</summary>
    destructor Destroy; override;
    /// <summary>Makes the textures of the model the first time (before the first draw); nothing after</summary>
    procedure Prepare;
    /// <summary>
    ///   The texture of the GPU for a texture of the model (its TextureIndex): the one of the livery when one
    ///   is set, otherwise the one of the file; 0 for an index outside the model
    /// </summary>
    function Name(const AIndex: Integer): GLuint;
    /// <summary>
    ///   Puts the textures of a livery in the place of the textures of the model whose name is
    ///   AAppearance.OriginalTextures[n] (the first material with that name, the case counts). A file that
    ///   cannot be read leaves the texture of the model.
    /// </summary>
    procedure ApplyOverrides(const AAppearance: TSpeedModelAppearance);
    /// <summary>Gives back the textures of the model after the draw of a car</summary>
    procedure ClearOverrides;
  end;

implementation

uses
  DelphiDoom.Models.I3d.Types;

resourcestring
  SSpeedModelTexturesNilFormat = 'ATextureFormat';

{ TEngineSpeedModelTextures }

constructor TEngineSpeedModelTextures.Create(const AModel: II3dModel; const AFiles: ISpeedTextureSource;
  const ATextureFormat: TFunc<GLint>);
begin
  inherited Create;
  if not Assigned(ATextureFormat) then
    raise EArgumentNilException.Create(SSpeedModelTexturesNilFormat);
  FModel := AModel;
  FFiles := AFiles;
  FTextureFormat := ATextureFormat;
  FFileTextures := TDictionary<string, GLuint>.Create;
end;

destructor TEngineSpeedModelTextures.Destroy;
var
  LIndex: Integer;
  LName: GLuint;
begin
  for LIndex := 0 to High(FNames) do
    if FNames[LIndex] <> 0 then
      glDeleteTextures(1, @FNames[LIndex]);
  for LName in FFileTextures.Values do
    if LName <> 0 then
      glDeleteTextures(1, @LName);
  FFileTextures.Free;
  inherited Destroy;
end;

function TEngineSpeedModelTextures.Upload(const AWidth, AHeight: Integer; const APixels: Pointer): GLuint;
begin
  Result := 0;
  glGenTextures(1, @Result);
  glBindTexture(GL_TEXTURE_2D, Result);
  glTexImage2D(GL_TEXTURE_2D, 0, FTextureFormat(), AWidth, AHeight, 0, GL_RGBA, GL_UNSIGNED_BYTE, APixels);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
end;

procedure TEngineSpeedModelTextures.CreateModelTextures;
var
  LIndex: Integer;
  LTexture: TI3dTexture;
  LPixels: TArray<Cardinal>;
begin
  FCreated := True;
  if not Assigned(FModel) then
    Exit;
  SetLength(FNames, FModel.TextureCount);
  SetLength(FOverrides, FModel.TextureCount);
  // in the order of the textures, as the old loader made them one material after the other
  for LIndex := 0 to FModel.TextureCount - 1 do
  begin
    LTexture := FModel.Textures[LIndex];
    LPixels := FModel.TextureToRgba(LIndex);
    if Length(LPixels) = 0 then
      Continue;
    FNames[LIndex] := Upload(LTexture.Width, LTexture.Height, @LPixels[0]);
  end;
end;

function TEngineSpeedModelTextures.FileTexture(const AFileName: string): GLuint;
var
  LWidth, LHeight: Integer;
  LRgba: TBytes;
begin
  if FFileTextures.TryGetValue(AFileName, Result) then
    Exit;
  Result := 0;
  if Assigned(FFiles) and FFiles.TryLoad(AFileName, LWidth, LHeight, LRgba) and
    (Length(LRgba) >= LWidth * LHeight * 4) and (LWidth > 0) and (LHeight > 0) then
    Result := Upload(LWidth, LHeight, @LRgba[0]);
  // a file that is not there is asked once
  FFileTextures.Add(AFileName, Result);
end;

procedure TEngineSpeedModelTextures.Prepare;
begin
  if not FCreated then
    CreateModelTextures;
end;

function TEngineSpeedModelTextures.Name(const AIndex: Integer): GLuint;
begin
  Prepare;
  if (AIndex < 0) or (AIndex > High(FNames)) then
    Exit(0);
  if FOverrides[AIndex] <> 0 then
    Result := FOverrides[AIndex]
  else
    Result := FNames[AIndex];
end;

procedure TEngineSpeedModelTextures.ApplyOverrides(const AAppearance: TSpeedModelAppearance);
var
  LSlot, LMaterial, LTexture: Integer;
  LName: GLuint;
begin
  Prepare;
  if not Assigned(FModel) then
    Exit;
  for LSlot := 0 to High(AAppearance.Textures) do
  begin
    if AAppearance.Textures[LSlot] = '' then
      Continue;
    LMaterial := FModel.FindMaterialByTextureName(AAppearance.OriginalTextures[LSlot]);
    if LMaterial < 0 then
      Continue;
    LTexture := FModel.Materials[LMaterial].TextureIndex;
    if (LTexture < 0) or (LTexture > High(FOverrides)) then
      Continue;
    LName := FileTexture(AAppearance.Textures[LSlot]);
    if LName <> 0 then
      FOverrides[LTexture] := LName;
  end;
end;

procedure TEngineSpeedModelTextures.ClearOverrides;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FOverrides) do
    FOverrides[LIndex] := 0;
end;

end.
