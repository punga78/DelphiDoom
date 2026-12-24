{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a mega texture                                 }
{                                                                              }
{  Port of idMegaTexture (the levels of InitFromMegaFile, SetMappingForSurface,}
{  BindForViewOrigin, Unbind, SetViewOrigin) and of R_EmptyLevelImage of       }
{  renderer\MegaTexture.cpp of the Doom 3 GPL Source Code. Copyright (C)       }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTexture;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.GeneratedImage.Intf,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTexture.Intf,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureGl.Intf,
  DelphiDoom.D3Backend.MegaTextureImages.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings.Intf,
  DelphiDoom.D3Backend.MegaTextureLevel;

type
  /// <summary>
  ///   idMegaTexture after a successful InitFromMegaFile: the levels of the file (it keeps the file open, as the
  ///   original), the mapping of the surface, the origin of the last update. The float arithmetic follows the C++
  ///   statement by statement: a value stored in a float is a Single, the rest of an expression is a Double (the x87
  ///   of the original keeps it in a register)
  /// </summary>
  TD3MegaTexture = class(TInterfacedObject, ID3MegaTexture)
  strict private
    FImages: ID3MegaTextureImages;
    FGl: ID3MegaTextureGl;
    FSettings: ID3MegaTextureSettings;
    FFile: ID3MegaTextureFile;
    FLevels: TObjectList<TD3MegaTextureLevel>;
    FMapping: TD3MegaTextureMapping;
    FCurrentViewOrigin: TGeoVec3;
    procedure SetViewOrigin(const AOrigin: TGeoVec3);
  public
    /// <summary>
    ///   The levels of a file whose header InitFromMegaFile accepted: level 0 of tilesWide x tilesHigh tiles from the
    ///   slot 1 (just past the header), each next one half of it rounded up, until one fits in TILE_PER_LEVEL x
    ///   TILE_PER_LEVEL; the image of level n is MEGA_AFileBase_n. EArgumentNilException if a dependency is nil,
    ///   ED3BackendException over MAX_LEVELS levels (the original writes past its array)
    /// </summary>
    constructor Create(const AFile: ID3MegaTextureFile; const AHeader: TD3MegaTextureHeader;
      const AFileBase: AnsiString; const AImages: ID3MegaTextureImages; const AGl: ID3MegaTextureGl;
      const ASettings: ID3MegaTextureSettings);
    destructor Destroy; override;
    /// <summary>
    ///   R_EmptyLevelImage with the fill colour of the level: MAX_LEVEL_WIDTH x MAX_LEVEL_WIDTH pixels of AColor,
    ///   TF_DEFAULT, TR_REPEAT, TD_HIGH_QUALITY
    /// </summary>
    class function EmptyLevelImage(const AColor: TD3MegaTextureColor): TD3ImageGenerator; static;
    /// <summary>
    ///   The fill colour of level ALevel: colors[ALevel + 1] of the original; from level 7 on the original reads past
    ///   its table of 8 colours, here the table wraps
    /// </summary>
    class function LevelColor(const ALevel: Integer): TD3MegaTextureColor; static;
    /// <summary>idMegaTexture::SetMappingForSurface</summary>
    procedure SetMappingForSurface(const AVertices: PD3DrawVert; const ANumVerts: Integer);
    /// <summary>idMegaTexture::BindForViewOrigin</summary>
    procedure BindForViewOrigin(const AOrigin: TGeoVec3);
    /// <summary>idMegaTexture::Unbind</summary>
    procedure Unbind;
    /// <summary>numLevels</summary>
    function NumLevels: Integer;
    /// <summary>The members of a level</summary>
    function LevelInfo(const AIndex: Integer): TD3MegaTextureLevelInfo;
    /// <summary>localViewToTextureCenter</summary>
    function Mapping: TD3MegaTextureMapping;
    /// <summary>currentViewOrigin</summary>
    function ViewOrigin: TGeoVec3;
  end;

implementation

uses
  System.SysUtils,
  System.AnsiStrings,
  DelphiDoom.IdLib.Math.Math,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types;

const
  // the units of the levels: 0 is the mask, 1 to 7 the levels, blurriest first
  LEVEL_UNITS = 7;
  // "force first bind to load everything"
  FIRST_VIEW_ORIGIN = -99999999.0;
  // the literal 0.1 of SetViewOrigin is a double (a plain literal of Delphi would be an Extended at Win32)
  FORCE_CHANGE: Double = 0.1;
  // colors[8][4] of MegaTexture.cpp
  LEVEL_COLORS: array[0..7] of TD3MegaTextureColor = (
    (0, 0, 0, 255),
    (255, 0, 0, 255),
    (0, 255, 0, 255),
    (255, 255, 0, 255),
    (0, 0, 255, 255),
    (255, 0, 255, 255),
    (0, 255, 255, 255),
    (255, 255, 255, 255));
  // the parameters of an unused unit: no contribution
  NO_CONTRIBUTION: TD3MegaTextureParms = (-2, -2, 0, 1);

resourcestring
  SMegaFileNil = 'A mega texture needs its file';
  SMegaImagesNil = 'A mega texture needs the images';
  SMegaGlNil = 'A mega texture needs the GL calls';
  SMegaSettingsNil = 'A mega texture needs the cvars';
  SMegaTooManyLevels = 'idMegaTexture: %s has more than %d levels (%d x %d tiles)';

{ TD3MegaTexture }

constructor TD3MegaTexture.Create(const AFile: ID3MegaTextureFile; const AHeader: TD3MegaTextureHeader;
  const AFileBase: AnsiString; const AImages: ID3MegaTextureImages; const AGl: ID3MegaTextureGl;
  const ASettings: ID3MegaTextureSettings);
var
  LWidth, LHeight: Integer;
  LTileOffset: Integer;
  LLevel: TD3MegaTextureLevel;
  LName: AnsiString;
begin
  inherited Create;
  if not Assigned(AFile) then
    raise EArgumentNilException.Create(SMegaFileNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SMegaImagesNil);
  if not Assigned(AGl) then
    raise EArgumentNilException.Create(SMegaGlNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SMegaSettingsNil);
  FFile := AFile;
  FImages := AImages;
  FGl := AGl;
  FSettings := ASettings;
  FLevels := TObjectList<TD3MegaTextureLevel>.Create(True);

  LWidth := AHeader.TilesWide;
  LHeight := AHeader.TilesHigh;

  // just past the header
  LTileOffset := 1;

  while True do
  begin
    if FLevels.Count = D3_MEGA_MAX_LEVELS then
      raise ED3BackendException.CreateFmt(SMegaTooManyLevels, [string(AFileBase), D3_MEGA_MAX_LEVELS,
        AHeader.TilesWide, AHeader.TilesHigh]);
    LLevel := TD3MegaTextureLevel.Create(FFile, FGl, FSettings, LTileOffset, LWidth, LHeight);
    FLevels.Add(LLevel);

    LTileOffset := LTileOffset + LWidth * LHeight;

    LName := System.AnsiStrings.Format('MEGA_%s_%d', [AFileBase, FLevels.Count - 1]);

    // give each level a default fill color
    LLevel.Image := FImages.LevelImage(LName, EmptyLevelImage(LevelColor(FLevels.Count - 1)));

    if (LWidth <= D3_MEGA_TILE_PER_LEVEL) and (LHeight <= D3_MEGA_TILE_PER_LEVEL) then
      Break;
    LWidth := (LWidth + 1) shr 1;
    LHeight := (LHeight + 1) shr 1;
  end;

  // force first bind to load everything
  FCurrentViewOrigin := TGeoVec3.Make(FIRST_VIEW_ORIGIN, FIRST_VIEW_ORIGIN, FIRST_VIEW_ORIGIN);
end;

destructor TD3MegaTexture.Destroy;
begin
  FLevels.Free;
  inherited Destroy;
end;

class function TD3MegaTexture.LevelColor(const ALevel: Integer): TD3MegaTextureColor;
begin
  Result := LEVEL_COLORS[(ALevel + 1) and High(LEVEL_COLORS)];
end;

class function TD3MegaTexture.EmptyLevelImage(const AColor: TD3MegaTextureColor): TD3ImageGenerator;
var
  LColor: TD3MegaTextureColor;
begin
  // the original reads a static colour when the generator runs (at once with image_preload 1, its default); the
  // images of the Delphi table are made when first bound, so every generator keeps the colour of its own level
  LColor := AColor;
  Result :=
    procedure(const AImage: ID3GeneratedImage)
    var
      LPixels: TBytes;
      LIndex: Integer;
    begin
      SetLength(LPixels, D3_MEGA_MAX_LEVEL_WIDTH * D3_MEGA_MAX_LEVEL_WIDTH * 4);
      for LIndex := 0 to D3_MEGA_MAX_LEVEL_WIDTH * D3_MEGA_MAX_LEVEL_WIDTH - 1 do
        Move(LColor, LPixels[LIndex * 4], SizeOf(LColor));

      // FIXME: this won't live past vid mode changes
      AImage.GenerateImage(LPixels, D3_MEGA_MAX_LEVEL_WIDTH, D3_MEGA_MAX_LEVEL_WIDTH, TMaterialTextureFilter.Default,
        False, TMaterialTextureRepeat.Repeated, TMaterialTextureDepth.HighQuality);
    end;
end;

procedure TD3MegaTexture.SetMappingForSurface(const AVertices: PD3DrawVert; const ANumVerts: Integer);
var
  LOrigin: TD3DrawVert;
  LAxis: array[0..1] of TD3DrawVert;
  LVertex: PD3DrawVert;
  LIndex, LComponent: Integer;
  LDir: array[0..2] of Single;
  LTexLen, LSpaceLen, LScale, LConstant: Single;
begin
  // the original keeps the last surface and does nothing for the same one; the mapping is a function of the vertices
  // alone, so it is made again at every call
  if not Assigned(AVertices) then
    Exit;

  // the xyz of the original are not initialized: they are zeros here (they stay so only when no vertex qualifies)
  LOrigin := Default(TD3DrawVert);
  LAxis[0] := Default(TD3DrawVert);
  LAxis[1] := Default(TD3DrawVert);

  LOrigin.St[0] := 1.0;
  LOrigin.St[1] := 1.0;

  LAxis[0].St[0] := 0;
  LAxis[0].St[1] := 1;

  LAxis[1].St[0] := 1;
  LAxis[1].St[1] := 0;

  LVertex := AVertices;
  for LIndex := 0 to ANumVerts - 1 do
  begin
    if (LVertex.St[0] <= LOrigin.St[0]) and (LVertex.St[1] <= LOrigin.St[1]) then
      LOrigin := LVertex^;
    if (LVertex.St[0] >= LAxis[0].St[0]) and (LVertex.St[1] <= LAxis[0].St[1]) then
      LAxis[0] := LVertex^;
    if (LVertex.St[0] <= LAxis[1].St[0]) and (LVertex.St[1] >= LAxis[1].St[1]) then
      LAxis[1] := LVertex^;
    Inc(LVertex);
  end;

  for LIndex := 0 to 1 do
  begin
    for LComponent := 0 to 2 do
      LDir[LComponent] := LAxis[LIndex].Xyz[LComponent] - LOrigin.Xyz[LComponent];
    LTexLen := LAxis[LIndex].St[LIndex] - LOrigin.St[LIndex];
    // idVec3::Length is idMath::Sqrt (x * InvSqrt( x ), not the sqrt of the library) of a float
    LSpaceLen := TIdMath.Sqrt(Double(LDir[0]) * LDir[0] + Double(LDir[1]) * LDir[1] + Double(LDir[2]) * LDir[2]);

    LScale := Double(LTexLen) / (Double(LSpaceLen) * LSpaceLen);
    for LComponent := 0 to 2 do
      LDir[LComponent] := Double(LDir[LComponent]) * LScale;

    LConstant := Double(LOrigin.Xyz[0]) * LDir[0] + Double(LOrigin.Xyz[1]) * LDir[1] +
      Double(LOrigin.Xyz[2]) * LDir[2] - LOrigin.St[LIndex];

    FMapping[LIndex, 0] := LDir[0];
    FMapping[LIndex, 1] := LDir[1];
    FMapping[LIndex, 2] := LDir[2];
    FMapping[LIndex, 3] := -LConstant;
  end;
end;

procedure TD3MegaTexture.SetViewOrigin(const AOrigin: TGeoVec3);
var
  LCenter: array[0..1] of Single;
  LIndex: Integer;
begin
  if FSettings.ShowMegaTextureLabelsModified then
  begin
    FSettings.ClearShowMegaTextureLabelsModified;
    // force a change
    FCurrentViewOrigin.X := Double(AOrigin.X) + FORCE_CHANGE;
    for LIndex := 0 to FLevels.Count - 1 do
      FLevels[LIndex].Invalidate;
  end;

  if (AOrigin.X = FCurrentViewOrigin.X) and (AOrigin.Y = FCurrentViewOrigin.Y) and
    (AOrigin.Z = FCurrentViewOrigin.Z) then
    Exit;
  if FSettings.SkipMegaTexture then
    Exit;

  FCurrentViewOrigin := AOrigin;

  // convert the viewOrigin to a texture center, which will
  // be a different conversion for each megaTexture
  for LIndex := 0 to 1 do
    LCenter[LIndex] := Double(AOrigin.X) * FMapping[LIndex, 0] + Double(AOrigin.Y) * FMapping[LIndex, 1] +
      Double(AOrigin.Z) * FMapping[LIndex, 2] + FMapping[LIndex, 3];

  for LIndex := 0 to FLevels.Count - 1 do
    FLevels[LIndex].UpdateForCenter(LCenter[0], LCenter[1]);
end;

procedure TD3MegaTexture.BindForViewOrigin(const AOrigin: TGeoVec3);
var
  LIndex: Integer;
  LLevel: TD3MegaTextureLevel;
  LParameters: TD3MegaTextureParms;
begin
  SetViewOrigin(AOrigin);

  // borderClamp image goes in texture 0
  FGl.SelectTexture(0);
  FImages.BorderClampImage.Bind;

  // level images in higher textures, blurriest first
  for LIndex := 0 to LEVEL_UNITS - 1 do
  begin
    FGl.SelectTexture(1 + LIndex);

    if LIndex >= FLevels.Count then
    begin
      FImages.WhiteImage.Bind;

      // no contribution
      FGl.VertexProgramLocalParameter(LIndex, NO_CONTRIBUTION);
    end
    else
    begin
      LLevel := FLevels[FLevels.Count - 1 - LIndex];

      if FSettings.ShowMegaTexture then
      begin
        if Odd(LIndex) then
          FImages.BlackImage.Bind
        else
          FImages.WhiteImage.Bind;
      end
      else
        LLevel.Image.Bind;
      FGl.VertexProgramLocalParameter(LIndex, LLevel.Parms);
    end;
  end;

  LParameters[0] := 0;
  LParameters[1] := 0;
  LParameters[2] := 0;
  LParameters[3] := 1;
  FGl.VertexProgramLocalParameter(LEVEL_UNITS, LParameters);

  LParameters[0] := 1;
  LParameters[1] := 1;
  LParameters[2] := FSettings.TerrainScale;
  LParameters[3] := 1;
  FGl.VertexProgramLocalParameter(LEVEL_UNITS + 1, LParameters);
end;

procedure TD3MegaTexture.Unbind;
var
  LIndex: Integer;
begin
  // This can go away once everything uses fragment programs so the enable states don't need tracking
  for LIndex := 0 to FLevels.Count - 1 do
  begin
    FGl.SelectTexture(1 + LIndex);
    FGl.BindNull;
  end;
end;

function TD3MegaTexture.NumLevels: Integer;
begin
  Result := FLevels.Count;
end;

function TD3MegaTexture.LevelInfo(const AIndex: Integer): TD3MegaTextureLevelInfo;
begin
  Result := FLevels[AIndex].Info;
end;

function TD3MegaTexture.Mapping: TD3MegaTextureMapping;
begin
  Result := FMapping;
end;

function TD3MegaTexture.ViewOrigin: TGeoVec3;
begin
  Result := FCurrentViewOrigin;
end;

end.
