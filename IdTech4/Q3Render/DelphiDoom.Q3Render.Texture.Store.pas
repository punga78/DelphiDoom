{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the textures of a context                  }
{                                                                              }
{  R_FindImageFile and R_CreateImage of renderer\tr_image.c on the calls of    }
{  IQ3GlApi. Based on the Quake III Arena GPL Source Code (id Software).       }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Texture.Store;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Intf, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Q3Render.Texture.Intf;

type
  /// <summary>
  ///   The textures of a context, made when the backend first binds them (the C makes them when a shader is
  ///   registered): the image is read again through the loader, so no pixel is kept in memory. A name that does not
  ///   load gets the default image (GL_Bind of a NULL image). The names "$whiteimage", "*white", "*default",
  ///   "*dlight", "*fog" and "$lightmap" are the images of the renderer and ignore the parameters given
  /// </summary>
  TQ3GlTextureStore = class(TInterfacedObject, IQ3TextureStore, IQ3RawTextureUpload)
  strict private
    const
      LIGHTMAP_SIDE = 128;
    var
      FApi: IQ3GlApi;
      FLoader: IQ3ImageLoader;
      FLog: ILog;
      FSettings: TQ3TextureSettings;
      FLightmaps: TArray<TBytes>;
      // the numbers that have a texture
      FNumbers: TArray<Integer>;
    function ImageOf(const AName: AnsiString; ALightmapIndex: Integer; var AParams: TQ3TextureParams;
      out AIsLightmap: Boolean): TQ3RenderImage;
    function Lightmap(AIndex: Integer; out AImage: TQ3RenderImage): Boolean;
    function Load(const AName: AnsiString; out AImage: TQ3RenderImage): Boolean;
    procedure Upload(ATextureNumber: Integer; const AData: TQ3TextureData);
  public
    /// <summary>
    ///   The context of AApi must be current; its largest texture size is read here. AGamma and AIntensity are
    ///   r_gamma and r_intensity, applied to the texels of every texture made from now on; APicMip is r_picmip
    /// </summary>
    constructor Create(const AApi: IQ3GlApi; const ALoader: IQ3ImageLoader; const ALog: ILog = nil;
      AGamma: Single = 1; AIntensity: Single = 1; APicMip: Integer = 1);
    /// <inheritdoc/>
    procedure Define(ATextureNumber: Integer; const AName: AnsiString; ALightmapIndex: Integer;
      const AParams: TQ3TextureParams);
    /// <inheritdoc/>
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    /// <inheritdoc/>
    procedure DeleteAll;
    /// <inheritdoc/>
    procedure UploadRaw(ATextureNumber, ACols, ARows: Integer; const APixels: TArray<Cardinal>);
  end;

implementation

uses
  DelphiDoom.Q3Render.Backend.Gl, DelphiDoom.Q3Render.Texture.Processor, DelphiDoom.Q3Render.Texture.Builtins;

resourcestring
  SNoImage = 'WARNING: no image for the texture ''%s'', the default one is used';

constructor TQ3GlTextureStore.Create(const AApi: IQ3GlApi; const ALoader: IQ3ImageLoader; const ALog: ILog;
  AGamma, AIntensity: Single; APicMip: Integer);
begin
  inherited Create;
  if not Assigned(AApi) then
    raise EArgumentNilException.Create('AApi');
  if not Assigned(ALoader) then
    raise EArgumentNilException.Create('ALoader');
  FApi := AApi;
  FLoader := ALoader;
  FLog := ALog;
  FSettings := TQ3TextureSettings.Defaults(AApi.MaxTextureSize);
  FSettings.Gamma := AGamma;
  FSettings.Intensity := AIntensity;
  FSettings.PicMip := APicMip;
end;

procedure TQ3GlTextureStore.DeleteAll;
var
  LNumber: Integer;
begin
  for LNumber in FNumbers do
    FApi.DeleteTexture(LNumber);
  FNumbers := nil;
end;

procedure TQ3GlTextureStore.SetWorld(const AWorld: IQ3RenderWorld);
begin
  if Assigned(AWorld) then
    FLightmaps := AWorld.GetLightmaps
  else
    FLightmaps := nil;
end;

function TQ3GlTextureStore.Lightmap(AIndex: Integer; out AImage: TQ3RenderImage): Boolean;
begin
  AImage := Default(TQ3RenderImage);
  Result := (AIndex >= 0) and (AIndex < Length(FLightmaps)) and
    (Length(FLightmaps[AIndex]) = LIGHTMAP_SIDE * LIGHTMAP_SIDE * 4);
  if not Result then
    Exit;
  AImage.Width := LIGHTMAP_SIDE;
  AImage.Height := LIGHTMAP_SIDE;
  AImage.Pixels := FLightmaps[AIndex];
end;

function TQ3GlTextureStore.Load(const AName: AnsiString; out AImage: TQ3RenderImage): Boolean;
begin
  AImage := Default(TQ3RenderImage);
  if AName = '' then
    Exit(False);
  try
    Result := FLoader.Load(AName, AImage);
  except
    on EQ3RenderException do
      Result := False;
  end;
end;

function TQ3GlTextureStore.ImageOf(const AName: AnsiString; ALightmapIndex: Integer; var AParams: TQ3TextureParams;
  out AIsLightmap: Boolean): TQ3RenderImage;
var
  LName: string;
begin
  AIsLightmap := False;
  LName := LowerCase(string(AName));
  if (LName = '$whiteimage') or (LName = '*white') then
  begin
    AParams := TQ3TextureParams.Make(False, False, False);
    Exit(TQ3BuiltinImages.White);
  end;
  if LName = '*dlight' then
  begin
    AParams := TQ3TextureParams.Make(False, False, True);
    Exit(TQ3BuiltinImages.Dlight);
  end;
  if LName = '*fog' then
  begin
    AParams := TQ3TextureParams.Make(False, False, True);
    Exit(TQ3BuiltinImages.Fog);
  end;
  if LName = '$lightmap' then
  begin
    AParams := TQ3TextureParams.Make(False, False, True);
    AIsLightmap := Lightmap(ALightmapIndex, Result);
    if AIsLightmap then
      Exit;
  end
  else if (LName <> '*default') and Load(AName, Result) then
    Exit;
  if (LName <> '*default') and Assigned(FLog) then
    FLog.Warning(Format(SNoImage, [string(AName)]));
  AParams := TQ3TextureParams.Make(True, False, False);
  Result := TQ3BuiltinImages.DefaultImage;
end;

procedure TQ3GlTextureStore.Upload(ATextureNumber: Integer; const AData: TQ3TextureData);
var
  LLevel: Integer;
begin
  FApi.BindTexture(GL_TEXTURE_2D, ATextureNumber);
  for LLevel := 0 to High(AData.Levels) do
    FApi.TexImage2D(LLevel, AData.Components, AData.Levels[LLevel].Width, AData.Levels[LLevel].Height,
      @AData.Levels[LLevel].Pixels[0]);
  FApi.TexParameter(GL_TEXTURE_MIN_FILTER, AData.MinFilter);
  FApi.TexParameter(GL_TEXTURE_MAG_FILTER, AData.MagFilter);
  FApi.TexParameter(GL_TEXTURE_WRAP_S, AData.Wrap);
  FApi.TexParameter(GL_TEXTURE_WRAP_T, AData.Wrap);
end;

// RE_StretchRaw: qglTexImage2D( GL_RGB8, cols, rows, GL_RGBA ), linear and clamped; every call makes the image again
// (the C uses qglTexSubImage2D when the size has not changed, which the API here does not have)
procedure TQ3GlTextureStore.UploadRaw(ATextureNumber, ACols, ARows: Integer; const APixels: TArray<Cardinal>);
const
  RGB_COMPONENTS = 3;
var
  LNumber: Integer;
  LKnown: Boolean;
begin
  FApi.BindTexture(GL_TEXTURE_2D, ATextureNumber);
  FApi.TexImage2D(0, RGB_COMPONENTS, ACols, ARows, @APixels[0]);
  FApi.TexParameter(GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  FApi.TexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
  FApi.TexParameter(GL_TEXTURE_WRAP_S, GL_CLAMP);
  FApi.TexParameter(GL_TEXTURE_WRAP_T, GL_CLAMP);
  LKnown := False;
  for LNumber in FNumbers do
    if LNumber = ATextureNumber then
      LKnown := True;
  if not LKnown then
    FNumbers := FNumbers + [ATextureNumber];
end;

procedure TQ3GlTextureStore.Define(ATextureNumber: Integer; const AName: AnsiString; ALightmapIndex: Integer;
  const AParams: TQ3TextureParams);
var
  LParams: TQ3TextureParams;
  LImage: TQ3RenderImage;
  LData: TQ3TextureData;
  LIsLightmap: Boolean;
begin
  LParams := AParams;
  LImage := ImageOf(AName, ALightmapIndex, LParams, LIsLightmap);
  try
    LData := TQ3TextureProcessor.Build(LImage, LParams, LIsLightmap, FSettings);
  except
    // an image too wide to resample (the C drops the frame): the default one
    on E: EQ3RenderException do
    begin
      if Assigned(FLog) then
        FLog.Warning(E.Message);
      LData := TQ3TextureProcessor.Build(TQ3BuiltinImages.DefaultImage, TQ3TextureParams.Make(True, False, False),
        False, FSettings);
    end;
  end;
  Upload(ATextureNumber, LData);
  FNumbers := FNumbers + [ATextureNumber];
  // the fog image clamps to a white border
  if SameText(string(AName), '*fog') then
    FApi.TexBorderColor(1, 1, 1, 1);
end;

end.
