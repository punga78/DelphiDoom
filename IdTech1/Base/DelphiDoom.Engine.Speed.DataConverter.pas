{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - SPEEDH.JCL as a WAD in memory                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.DataConverter;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf, DelphiDoom.Speed.Types, DelphiDoom.Speed.Intf, DelphiDoom.Speed.FileSource.Intf,
  DelphiDoom.Speed.GamePalettes.Intf, DelphiDoom.Engine.Wad.Converter.Intf;

type
  /// <summary>
  ///   The converter of Speed Haste: a file with the signature of SPEEDH.JCL is translated by the
  ///   library IdTech1\Speed into the lumps of a WAD (SH_ConvertSpeedDataToWAD of the old fork). It keeps
  ///   the last container it translated: the 3D models of OpenGL are read from it later (ISpeedFileSource), and
  ///   the colors of that translation, in which the car of the menu is drawn (ISpeedGamePalettes)
  /// </summary>
  TEngineSpeedDataConverter = class(TInterfacedObject, IEngineWadConverter, ISpeedFileSource, ISpeedGamePalettes)
  strict private
    FLog: ILog;
    FModels: TArray<TSpeedPakEntry>;
    FContainer: ISpeedContainer;
    FFolder: string;
    FTextures: ISpeedTextureSource;
    FPlayPal: TBytes;
    FColorMap: TBytes;
    function UsableModels(const AContainer: ISpeedContainer): TArray<string>;
  public
    /// <summary>
    ///   Keeps ALog, where the translator reports its progress and problems; raises EArgumentNilException when it is
    ///   nil.
    /// </summary>
    /// <param name="ALog">Where the problems of the file go; EArgumentNilException when nil</param>
    constructor Create(const ALog: ILog);
    /// <summary>
    ///   Opens AFileName as a Speed Haste container and, when it is one, translates it into a WAD in AWad: the lumps
    ///   of the translator, font and picture aliases, car sprites and scenery, an ACTORDEF lump, and a UMAPINFO lump
    ///   with circuit names and skies. Returns False and a nil AWad when the file is not a container. Also stores the
    ///   3D model entries in Models.
    /// </summary>
    function TryConvert(const AFileName: string; out AWad: TBytes): Boolean;
    /// <summary>
    ///   A file of the last container converted (the I3D models), or else of the folder MODELS beside it (the
    ///   corrections name.txt of the fork). False before a conversion or when there is no such file.
    /// </summary>
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
    /// <summary>The PNG textures of the folder TEXTURES beside the last container, nil when it has none</summary>
    function Textures: ISpeedTextureSource;
    /// <summary>The PLAYPAL and COLORMAP of the last container converted; False, with nil bytes, before one</summary>
    function TryGetPalettes(out APlayPal, AColorMap: TBytes): Boolean;
    /// <summary>
    ///   The 3D models (MODELS\name.I3D) of the last container converted: where they lie inside the
    ///   file. The OpenGL adapter reads them through TryRead
    /// </summary>
    property Models: TArray<TSpeedPakEntry> read FModels;
  end;

implementation

uses
  DelphiDoom.GameData.Intf, DelphiDoom.GameData.Factory,
  DelphiDoom.Speed.DoomFontAliases, DelphiDoom.Speed.DoomPictureAliases, DelphiDoom.Speed.ActorDefinitions,
  DelphiDoom.Speed.CarSpriteBuilder, DelphiDoom.Speed.UmapInfoBuilder, DelphiDoom.Speed.WorldActors,
  DelphiDoom.Speed.ModelDefinitions, DelphiDoom.Engine.Speed.TextureFiles, System.IOUtils,
  DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Factory, DelphiDoom.Models.I3dParser.Intf,
  DelphiDoom.Speed.Factory;

const
  ACTOR_DEFINITIONS_LUMP = 'ACTORDEF';
  MODEL_DEFINITIONS_LUMP = 'MODELDEF';
  MODELS_FOLDER = 'MODELS';
  PLAYPAL_LUMP = 'PLAYPAL';
  COLORMAP_LUMP = 'COLORMAP';

{ TEngineSpeedDataConverter }

constructor TEngineSpeedDataConverter.Create(const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FLog := ALog;
end;

function TEngineSpeedDataConverter.TryConvert(const AFileName: string; out AWad: TBytes): Boolean;
var
  LContainer: ISpeedContainer;
  LWad: IGameWadComposer;
  LSprites: TSpeedCarSpriteBuilder;
  LCarSprites: TArray<string>;
  LMapInfo: string;
  LExtras: string;
  LTextures: TEngineSpeedTextureFiles;
  LTexturesReference: ISpeedTextureSource;
  LModelDefinitions: string;
begin
  AWad := nil;
  try
    LContainer := TSpeedFactory.OpenContainer(AFileName);
  except
    on E: ESpeedException do
      Exit(False);
  end;
  LWad := TGameDataFactory.CreateWadComposer;
  FModels := TSpeedFactory.CreateTranslator(FLog).Translate(LContainer, LWad);
  // the messages of the engine are written with the font of the game
  TSpeedDoomFontAliases.Append(LWad);
  TSpeedDoomPictureAliases.Append(LWad);
  // the cars, the start and the cameras of the circuits (the engine reads the lump ACTORDEF)
  // the cars are 3D models: the software renderer shows them as sprites drawn once from five sides
  LSprites := TSpeedFactory.CreateCarSpriteBuilder;
  // the cars of the fork have their own PNG textures: TEXTURES\ beside the container, when it is there
  LTextures := TEngineSpeedTextureFiles.Create(TPath.Combine(ExtractFilePath(ExpandFileName(AFileName)), 'TEXTURES'));
  LTexturesReference := LTextures;
  if LTextures.HasFiles then
    LSprites.TextureSource := LTextures;
  try
    LCarSprites := LSprites.Build(LContainer, LWad);
    LExtras := LSprites.BuildScenery(LContainer, LWad);
  finally
    LSprites.Free;
  end;
  LWad.AddLump(ACTOR_DEFINITIONS_LUMP, TEncoding.ASCII.GetBytes(TSpeedActorDefinitions.Build(LCarSprites,
    LExtras + TSpeedWorldActors.Scenery(LWad) + TSpeedWorldActors.Particles(LWad))));
  // the 3D models of the cars and of the scenery on the states of those actors (only OpenGL reads it)
  LModelDefinitions := TSpeedModelDefinitions.Build(UsableModels(LContainer));
  if LModelDefinitions <> '' then
    LWad.AddLump(MODEL_DEFINITIONS_LUMP, TEncoding.ASCII.GetBytes(LModelDefinitions));
  // the name and the sky of every circuit
  LMapInfo := TSpeedUmapInfoBuilder.Build(LWad, TSpeedFactory.AppendSkyTextures(LWad));
  if LMapInfo <> '' then
    LWad.AddLump(SPEED_UMAPINFO_LUMP, TEncoding.ASCII.GetBytes(LMapInfo));
  AWad := LWad.ToBytes;
  FContainer := LContainer;
  FPlayPal := nil;
  FColorMap := nil;
  if (LWad.IndexOf(PLAYPAL_LUMP) >= 0) and (LWad.IndexOf(COLORMAP_LUMP) >= 0) then
  begin
    FPlayPal := LWad.LumpData[LWad.IndexOf(PLAYPAL_LUMP)];
    FColorMap := LWad.LumpData[LWad.IndexOf(COLORMAP_LUMP)];
  end;
  FFolder := ExtractFilePath(ExpandFileName(AFileName));
  if LTextures.HasFiles then
    FTextures := LTexturesReference
  else
    FTextures := nil;
  FLog.Info(Format('SPEEDH.JCL: %d lumps translated, %d models'#13#10, [LWad.Count, Length(FModels)]));
  Result := True;
end;

function TEngineSpeedDataConverter.UsableModels(const AContainer: ISpeedContainer): TArray<string>;
var
  LParser: II3dParser;
  LIndex: Integer;
  LName: string;
  LBytes: TBytes;
begin
  // the models that the engine can read: MODELDEF names only these, because gl_models loads them all
  Result := nil;
  LParser := TI3dFactory.CreateParser;
  for LIndex := 0 to AContainer.Count - 1 do
  begin
    LName := AContainer.Entries[LIndex].Name;
    if not SameText(ExtractFileExt(LName), '.I3D') or not AContainer.TryRead(LName, LBytes) then
      Continue;
    try
      LParser.Parse(LBytes);
    except
      on EModelsException do
        Continue;
    end;
    Result := Result + [UpperCase(LName)];
  end;
end;

function TEngineSpeedDataConverter.TryRead(const AName: string; out ABytes: TBytes): Boolean;
var
  LPath: string;
begin
  ABytes := nil;
  if not Assigned(FContainer) then
    Exit(False);
  if FContainer.TryRead(AName, ABytes) then
    Exit(True);
  LPath := TPath.Combine(TPath.Combine(FFolder, MODELS_FOLDER), AName);
  Result := TFile.Exists(LPath);
  if Result then
    ABytes := TFile.ReadAllBytes(LPath);
end;

function TEngineSpeedDataConverter.Textures: ISpeedTextureSource;
begin
  Result := FTextures;
end;

function TEngineSpeedDataConverter.TryGetPalettes(out APlayPal, AColorMap: TBytes): Boolean;
begin
  APlayPal := FPlayPal;
  AColorMap := FColorMap;
  Result := Length(FPlayPal) > 0;
end;

end.
